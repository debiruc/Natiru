use std::ops::Range;
use unicode_segmentation::UnicodeSegmentation;

#[derive(Clone, Default)]
pub(super) struct Buffer {
    pub text: String,
    pub anchor: usize,
    pub head: usize,
    pub marked: Option<Range<usize>>,
}

impl Buffer {
    pub fn selection(&self) -> Range<usize> {
        self.anchor.min(self.head)..self.anchor.max(self.head)
    }

    pub fn select(&mut self, head: usize, extend: bool) {
        self.head = head;
        if !extend {
            self.anchor = head;
        }
    }

    pub fn adjacent(&self, forward: bool, word: bool) -> usize {
        if word {
            let mut words = self.text.unicode_word_indices();
            if forward {
                words
                    .map(|(i, s)| i + s.len())
                    .find(|&i| i > self.head)
                    .unwrap_or(self.text.len())
            } else {
                words.rfind(|(i, _)| *i < self.head).map_or(0, |(i, _)| i)
            }
        } else if forward {
            self.text
                .grapheme_indices(true)
                .find(|(i, _)| *i > self.head)
                .map_or(self.text.len(), |(i, _)| i)
        } else {
            self.text
                .grapheme_indices(true)
                .rfind(|(i, _)| *i < self.head)
                .map_or(0, |(i, _)| i)
        }
    }

    pub fn select_word(&mut self, index: usize) {
        if let Some((start, word)) = self
            .text
            .split_word_bound_indices()
            .find(|(start, word)| *start + word.len() > index)
        {
            self.anchor = start;
            self.head = start + word.len();
        } else {
            self.select(self.text.len(), false);
        }
    }

    pub fn utf16(&self, bytes: Range<usize>) -> Range<usize> {
        let start = self.text[..bytes.start].encode_utf16().count();
        start..start + self.text[bytes].encode_utf16().count()
    }

    pub fn bytes(&self, range: Range<usize>) -> Range<usize> {
        let start = byte_index(&self.text, range.start);
        start..byte_index(&self.text, range.end).max(start)
    }

    pub fn replace(
        &mut self,
        range: Range<usize>,
        value: &str,
        composing: bool,
        selection: Option<Range<usize>>,
    ) {
        let value = value
            .replace("\r\n", " ")
            .replace(['\n', '\r', '\u{2028}', '\u{2029}'], " ");
        let start = range.start;
        let end = start + value.len();
        self.text.replace_range(range, &value);
        self.marked = (composing && !value.is_empty()).then_some(start..end);
        if let Some(offsets) = selection {
            // IME selection offsets are relative to the new marked segment in UTF-16 units
            self.anchor = start + byte_index(&value, offsets.start);
            self.head = start + byte_index(&value, offsets.end);
        } else {
            self.select(end, false);
        }
    }
}

fn byte_index(text: &str, utf16: usize) -> usize {
    let mut units = 0;
    for (i, c) in text.char_indices() {
        units += c.len_utf16();
        if units > utf16 {
            return i;
        }
    }
    text.len()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn unicode_and_ime_offsets() {
        let mut b = Buffer::default();
        b.replace(0..0, "A🌱中文", false, None);
        assert_eq!(b.bytes(1..3), 1..5);
        assert_eq!(b.bytes(2..999), 1..b.text.len());
        b.replace(b.bytes(3..4), "日🎨本", true, Some(1..3));
        assert_eq!(&b.text[b.selection()], "🎨");
        assert_eq!(b.utf16(b.selection()), 4..6);
        b.replace(b.marked.clone().unwrap(), "漢", false, None);
        assert_eq!(b.text, "A🌱漢文");
        assert!(b.marked.is_none());
    }

    #[test]
    fn navigation_and_delete_keep_graphemes_intact() {
        let mut b = Buffer::default();
        b.replace(0..0, "a\u{301}👩🏽‍💻", false, None);
        b.select(b.adjacent(false, false), true);
        assert_eq!(&b.text[b.selection()], "👩🏽‍💻");
        b.replace(b.selection(), "", false, None);
        assert_eq!(b.adjacent(false, false), 0);
        b.replace(0..b.text.len(), "a\nb\r\nc", false, None);
        assert_eq!(b.text, "a b c");
    }
}
