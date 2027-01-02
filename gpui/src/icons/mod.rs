//! Typed Lucide icon font glyphs, available with the icons feature

#[rustfmt::skip]
mod generated;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub struct Lucide(char);

impl Lucide {
    pub const FAMILY: &'static str = "lucide";

    pub const fn glyph(self) -> char {
        self.0
    }
}
