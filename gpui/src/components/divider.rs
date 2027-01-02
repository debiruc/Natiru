//! Divider

use crate::Theme;
use gpui::{App, StyleRefinement, Window, div, prelude::*};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum DividerOrientation {
    #[default]
    Horizontal,
    Vertical,
}

#[derive(IntoElement)]
pub struct Divider {
    orientation: DividerOrientation,
    style: StyleRefinement,
}

impl Default for Divider {
    fn default() -> Self {
        Self::new()
    }
}

impl Divider {
    pub fn new() -> Self {
        Self {
            orientation: DividerOrientation::Horizontal,
            style: StyleRefinement::default(),
        }
    }
    pub fn orientation(mut self, orientation: DividerOrientation) -> Self {
        self.orientation = orientation;
        self
    }
    pub fn horizontal(self) -> Self {
        self.orientation(DividerOrientation::Horizontal)
    }
    pub fn vertical(self) -> Self {
        self.orientation(DividerOrientation::Vertical)
    }
}

impl Styled for Divider {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

impl RenderOnce for Divider {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let mut el = div().flex_none().bg(theme.colors.hairline);
        el = match self.orientation {
            DividerOrientation::Horizontal => el.w_full().h(theme.hairline),
            DividerOrientation::Vertical => el.w(theme.hairline).self_stretch(),
        };
        el.style().refine(&self.style);
        el
    }
}
