use super::{ControlText, Icon, centered_length};
use crate::{
    Theme,
    theme::{component as token, mix},
};
use gpui::{App, FontWeight, SharedString, Window, div, prelude::*, px, rgba};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum BadgeVariant {
    #[default]
    Soft,
    Solid,
    Outline,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum BadgeTone {
    #[default]
    Neutral,
    Accent,
    Success,
    Warn,
    Danger,
    Info,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum BadgeSize {
    Sm,
    #[default]
    Md,
}

#[derive(IntoElement)]
pub struct Badge {
    label: SharedString,
    variant: BadgeVariant,
    tone: BadgeTone,
    size: BadgeSize,
    pill: bool,
    mono: bool,
    dot: bool,
    icon: Option<Icon>,
}

impl Badge {
    pub fn new(label: impl Into<SharedString>) -> Self {
        Self {
            label: label.into(),
            variant: BadgeVariant::Soft,
            tone: BadgeTone::Neutral,
            size: BadgeSize::Md,
            pill: true,
            mono: false,
            dot: false,
            icon: None,
        }
    }
    pub fn variant(mut self, variant: BadgeVariant) -> Self {
        self.variant = variant;
        self
    }
    pub fn tone(mut self, tone: BadgeTone) -> Self {
        self.tone = tone;
        self
    }
    pub fn size(mut self, size: BadgeSize) -> Self {
        self.size = size;
        self
    }
    pub fn icon(mut self, icon: impl Into<Icon>) -> Self {
        self.icon = Some(icon.into());
        self
    }
    pub fn pill(mut self, pill: bool) -> Self {
        self.pill = pill;
        self
    }
    pub fn mono(mut self, mono: bool) -> Self {
        self.mono = mono;
        self
    }
    pub fn dot(mut self, dot: bool) -> Self {
        self.dot = dot;
        self
    }
}

impl RenderOnce for Badge {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        use BadgeTone::*;
        use BadgeVariant::*;
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size as usize;
        let h = token::BADGE_HEIGHT[i];
        let radius = if self.pill { h * 0.5 } else { m.radius_small };
        let anchor = match self.tone {
            Neutral => p.text,
            Accent => p.accent,
            Success => p.success,
            Warn => p.warn,
            Danger => p.danger,
            Info => p.info,
        };
        let neutral = self.tone == Neutral;
        let bg = match self.variant {
            Outline => rgba(0),
            Solid => anchor,
            Soft => mix(p.surface, p.text, token::badge_fill_mix(dark)),
        };
        let border = match self.variant {
            Solid if dark && !neutral => p.top_highlight,
            Solid => rgba(0),
            Outline => mix(p.surface, p.text, token::badge_outline_mix(dark)),
            Soft => mix(p.surface, p.text, token::BADGE_BORDER_MIX),
        };
        let color = match self.tone {
            Neutral if self.variant == Solid => p.canvas,
            _ if self.variant == Solid => p.bright_text,
            Neutral => p.muted_text,
            Accent => p.accent_text,
            _ => mix(
                anchor,
                if dark { p.bright_text } else { p.overlay_tint },
                token::badge_text_mix(dark),
            ),
        };
        let dot = if neutral || self.variant == Solid {
            color
        } else {
            anchor
        };
        div()
            .flex_none()
            .flex()
            .items_center()
            .justify_center()
            .h(px(h))
            .min_w(px(h))
            .px(px(token::BADGE_PADDING[i]))
            .gap(px(token::BADGE_GAP[i]))
            .rounded(px(radius))
            .bg(bg)
            .text_color(color)
            .whitespace_nowrap()
            .font_family(if self.mono {
                theme.mono_font_family
            } else {
                theme.font_family
            })
            .font_weight(FontWeight::MEDIUM)
            .text_size(px(if self.size == BadgeSize::Sm {
                m.font_size_micro
            } else {
                m.font_size_small
            }))
            .line_height(px(h))
            .child(
                div()
                    .absolute()
                    .inset_0()
                    .rounded(px(radius))
                    .border(theme.hairline)
                    .border_color(border),
            )
            .when(self.dot, |el| {
                let diameter = centered_length(window, px(h), token::BADGE_DOT_SIZE);
                el.child(div().flex_none().size(diameter).rounded_full().bg(dot))
            })
            .when_some(self.icon, |el, icon| {
                el.child(
                    icon.size(centered_length(window, px(h), token::BADGE_ICON_SIZE[i]).into()),
                )
            })
            .when(!self.label.is_empty(), |el| {
                el.child(ControlText(self.label))
            })
    }
}
