use super::ControlText;
use crate::{Theme, theme::component as token};
use gpui::{
    App, ElementId, FontWeight, Rgba, Role, SharedString, StyleRefinement, Window, div, prelude::*,
    px,
};
use std::panic::Location;

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum KbdSize {
    Sm,
    #[default]
    Md,
}

impl From<crate::Size> for KbdSize {
    fn from(size: crate::Size) -> Self {
        match size {
            crate::Size::Xs | crate::Size::Sm => Self::Sm,
            crate::Size::Md | crate::Size::Lg => Self::Md,
        }
    }
}

#[derive(IntoElement)]
pub struct Kbd {
    id: ElementId,
    text: Option<SharedString>,
    keys: Vec<SharedString>,
    size: KbdSize,
    mono: bool,
    fill_color: Option<Rgba>,
    text_color: Option<Rgba>,
    disabled: bool,
    style: StyleRefinement,
}

impl Default for Kbd {
    fn default() -> Self {
        Self::new()
    }
}

impl Kbd {
    #[track_caller]
    pub fn new() -> Self {
        Self {
            id: ElementId::CodeLocation(*Location::caller()),
            text: None,
            keys: Vec::new(),
            size: KbdSize::Md,
            mono: true,
            fill_color: None,
            text_color: None,
            disabled: false,
            style: StyleRefinement::default(),
        }
    }
    pub fn id(mut self, id: impl Into<ElementId>) -> Self {
        self.id = id.into();
        self
    }
    pub fn text(mut self, text: impl Into<SharedString>) -> Self {
        self.text = Some(text.into());
        self
    }
    pub fn keys(mut self, keys: impl IntoIterator<Item = impl Into<SharedString>>) -> Self {
        self.keys = keys.into_iter().map(Into::into).collect();
        self
    }
    pub fn size(mut self, size: impl Into<KbdSize>) -> Self {
        self.size = size.into();
        self
    }
    pub fn mono(mut self, mono: bool) -> Self {
        self.mono = mono;
        self
    }
    pub fn fill_color(mut self, color: Rgba) -> Self {
        self.fill_color = Some(color);
        self
    }
    pub fn text_color(mut self, color: Rgba) -> Self {
        self.text_color = Some(color);
        self
    }
    pub fn disabled(mut self, disabled: bool) -> Self {
        self.disabled = disabled;
        self
    }
}

impl Styled for Kbd {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

fn split_combo(text: &str) -> Vec<SharedString> {
    let mut caps: Vec<SharedString> = text
        .split('+')
        .map(str::trim)
        .filter(|part| !part.is_empty())
        .map(SharedString::from)
        .collect();
    if text.trim().ends_with('+') && !caps.is_empty() {
        caps.push("+".into());
    }
    caps
}

fn keycaps(text: Option<&str>, keys: &[SharedString]) -> Vec<SharedString> {
    if !keys.is_empty() {
        return keys.to_vec();
    }
    text.map(split_combo).unwrap_or_default()
}

impl RenderOnce for Kbd {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size as usize;
        let caps = keycaps(self.text.as_deref(), &self.keys);
        let fill = self
            .fill_color
            .unwrap_or_else(|| crate::theme::mix(p.surface, p.text, token::kbd_fill_mix(dark)));
        let color = self.text_color.unwrap_or(p.muted_text);
        let font_size = match self.size {
            KbdSize::Sm => m.font_size_micro - 1.,
            KbdSize::Md => m.font_size_micro,
        };
        let mut el = div()
            .id(self.id)
            .role(Role::Label)
            .aria_label(
                caps.iter()
                    .map(|s| s.to_string())
                    .collect::<Vec<_>>()
                    .join(" + "),
            )
            .flex()
            .items_center()
            .gap(px(token::KBD_GAP[i]))
            .font_family(if self.mono {
                theme.mono_font_family.clone()
            } else {
                theme.font_family.clone()
            })
            .font_weight(FontWeight::MEDIUM)
            .text_size(px(font_size))
            .line_height(px(token::KBD_HEIGHT[i]));
        for cap in caps {
            el = el.child(
                div()
                    .flex_none()
                    .flex()
                    .items_center()
                    .justify_center()
                    .h(px(token::KBD_HEIGHT[i]))
                    .min_w(px(token::KBD_MIN_WIDTH[i]))
                    .px(px(token::KBD_PADDING[i]))
                    .rounded(px(token::KBD_RADIUS[i]))
                    .bg(fill)
                    .text_color(color)
                    .whitespace_nowrap()
                    .child(ControlText(cap)),
            );
        }
        if self.disabled {
            el = el.opacity(m.disabled_opacity);
        }
        el.style().refine(&self.style);
        el
    }
}
