use super::text::baseline_shift;
use crate::theme::component as token;
use gpui::{App, Rgba, SharedString, TextAlign, Window, canvas, prelude::*, px};

/// A single font glyph. Color inherits from the parent unless explicitly supplied
#[derive(Clone, IntoElement)]
pub struct Icon {
    glyph: char,
    family: SharedString,
    size: f32,
    color: Option<Rgba>,
}

impl Icon {
    #[cfg(feature = "icons")]
    pub fn new(icon: crate::Lucide) -> Self {
        Self::glyph(icon.glyph(), crate::Lucide::FAMILY)
    }

    pub fn glyph(glyph: char, family: impl Into<SharedString>) -> Self {
        Self {
            glyph,
            family: family.into(),
            size: token::ICON_SIZE,
            color: None,
        }
    }

    pub fn size(mut self, size: f32) -> Self {
        self.size = size;
        self
    }
    pub fn color(mut self, color: Rgba) -> Self {
        self.color = Some(color);
        self
    }
}

#[cfg(feature = "icons")]
impl From<crate::Lucide> for Icon {
    fn from(icon: crate::Lucide) -> Self {
        Self::new(icon)
    }
}

impl RenderOnce for Icon {
    fn render(self, _: &mut Window, _: &mut App) -> impl IntoElement {
        canvas(
            |_, _, _| (),
            move |bounds, _, window, cx| {
                let size = bounds.size.height;
                if size <= px(0.) {
                    return;
                }
                let style = window.text_style();
                let mut glyph = style.to_run(self.glyph.len_utf8());
                let font = gpui::font(self.family);
                glyph.font = font.clone();
                if let Some(color) = self.color {
                    glyph.color = color.into();
                }
                // DirectWrite derives tab stops from the first font's space. Lucide has no space glyph
                #[cfg(target_os = "windows")]
                let (text, runs) = (
                    format!("\u{200b}{}", self.glyph),
                    [style.to_run('\u{200b}'.len_utf8()), glyph],
                );
                #[cfg(not(target_os = "windows"))]
                let (text, runs) = (self.glyph.to_string(), [glyph]);
                let line = window
                    .text_system()
                    .shape_line(text.into(), size, &runs, None);
                let mut origin = bounds.origin;
                origin.y += baseline_shift(window, &font, &line, size);
                let _ = line.paint(
                    origin,
                    size,
                    TextAlign::Center,
                    Some(bounds.size.width),
                    window,
                    cx,
                );
            },
        )
        .flex_none()
        .size(px(self.size))
    }
}
