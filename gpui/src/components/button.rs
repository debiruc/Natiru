use super::{Click, ControlText, Icon, Size, Spinner, centered_length, interactive};
use crate::{
    Theme,
    theme::{component as token, mix},
};
use gpui::{
    App, ClickEvent, ElementId, FontWeight, Role, SharedString, Toggled, Window, div, prelude::*,
    px, rgb, rgba,
};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum ButtonVariant {
    Primary,
    #[default]
    Secondary,
    Outline,
    Ghost,
    Link,
    Danger,
}

#[derive(IntoElement)]
pub struct Button {
    id: ElementId,
    label: SharedString,
    accessible_label: Option<SharedString>,
    icon: Option<Icon>,
    trailing: Option<Icon>,
    variant: ButtonVariant,
    size: Size,
    pill: bool,
    disabled: bool,
    loading: bool,
    checked: Option<bool>,
    on_click: Option<Click>,
}

impl Button {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            label: SharedString::default(),
            accessible_label: None,
            icon: None,
            trailing: None,
            variant: ButtonVariant::Secondary,
            size: Size::Sm,
            pill: false,
            disabled: false,
            loading: false,
            checked: None,
            on_click: None,
        }
    }
    pub fn label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = label.into();
        self
    }
    pub fn aria_label(mut self, label: impl Into<SharedString>) -> Self {
        self.accessible_label = Some(label.into());
        self
    }
    pub fn variant(mut self, variant: ButtonVariant) -> Self {
        self.variant = variant;
        self
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size;
        self
    }
    pub fn icon(mut self, icon: impl Into<Icon>) -> Self {
        self.icon = Some(icon.into());
        self
    }
    pub fn trailing_icon(mut self, icon: impl Into<Icon>) -> Self {
        self.trailing = Some(icon.into());
        self
    }
    pub fn disabled(mut self, disabled: bool) -> Self {
        self.disabled = disabled;
        self
    }
    pub fn loading(mut self, loading: bool) -> Self {
        self.loading = loading;
        self
    }
    pub fn checked(mut self, checked: bool) -> Self {
        self.checked = Some(checked);
        self
    }
    pub fn pill(mut self, pill: bool) -> Self {
        self.pill = pill;
        self
    }
    pub fn on_click(mut self, f: impl Fn(&ClickEvent, &mut Window, &mut App) + 'static) -> Self {
        self.on_click = Some(Box::new(f));
        self
    }
}

impl RenderOnce for Button {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        use ButtonVariant::*;
        let theme = Theme::current(window, cx);
        let (p, m) = (theme.colors, theme.metrics);
        let i = self.size as usize;
        let height = token::BUTTON_HEIGHT[i];
        let icon_size = centered_length(window, px(height), token::BUTTON_ICON_SIZE[i]).into();
        let filled = matches!(self.variant, Primary | Danger);
        let checked = self.checked.unwrap_or_default();
        let link = self.variant == Link;
        let enabled = !(self.disabled || self.loading);
        let empty = self.label.is_empty();
        let bg = match self.variant {
            Primary => p.accent,
            Danger => p.danger,
            Secondary if checked => p.fill_hover,
            Secondary => p.fill_faint,
            _ => rgba(0),
        };
        let border = match self.variant {
            Primary | Danger if theme.dark => p.top_highlight,
            Secondary => mix(p.surface, p.text, token::button_border_mix(theme.dark)),
            Outline => mix(p.surface, p.text, token::button_outline_mix(theme.dark)),
            _ => rgba(0),
        };
        let fg = match self.variant {
            Primary | Danger => p.bright_text,
            Link => p.accent_text,
            _ if checked => p.accent_text,
            Outline => p.text,
            _ => p.muted_text,
        };
        let opacity = if self.disabled {
            m.disabled_opacity
        } else if self.loading {
            token::BUTTON_LOADING_OPACITY
        } else {
            1.
        };
        let radius = if self.pill {
            height * 0.5
        } else {
            self.size.radius(m)
        };
        let pad = |icon| {
            if link {
                token::BUTTON_LINK_PADDING
            } else if empty {
                0.
            } else if icon {
                (token::BUTTON_PADDING[i] - token::BUTTON_ICON_INSET).max(token::BUTTON_MIN_PADDING)
            } else {
                token::BUTTON_PADDING[i]
            }
        };
        let ring = if self.variant == Danger {
            p.danger.alpha(token::FOCUS_DANGER_ALPHA)
        } else {
            p.accent_border
        };
        let mut el = div()
            .debug_selector(|| format!("natiru-button-{}", self.id))
            .id(self.id)
            .role(Role::Button)
            .aria_label(self.accessible_label.unwrap_or_else(|| self.label.clone()))
            .when_some(self.checked, |el, on| {
                el.aria_toggled(if on { Toggled::True } else { Toggled::False })
            })
            .flex_none()
            .flex()
            .items_center()
            .justify_center()
            .h(px(height))
            .when(!link, |el| el.min_w(px(height)))
            .rounded(px(radius))
            .bg(bg)
            .gap(px(token::BUTTON_GAP[i]))
            .pl(px(pad(self.loading || self.icon.is_some())))
            .pr(px(pad(self.trailing.is_some())))
            .font_family(theme.font_family)
            .font_weight(if filled || checked {
                FontWeight::MEDIUM
            } else {
                FontWeight::NORMAL
            })
            .text_size(px(self.size.font(m)))
            .line_height(px(height))
            .text_color(fg)
            .whitespace_nowrap()
            .opacity(opacity);
        if enabled {
            el = interactive(el, ring)
                .when_some(self.on_click, |el, callback| el.on_click(callback));
            if link {
                el = el
                    .hover(|s| s.text_color(p.accent_hover))
                    .active(|s| s.text_color(p.accent_pressed));
            } else {
                let (hover, pressed) = if filled {
                    (
                        bg.blend(rgb(0xffffff).alpha(token::BUTTON_HOVER_ALPHA)),
                        bg.blend(rgb(0).alpha(token::BUTTON_PRESSED_ALPHA)),
                    )
                } else {
                    let overlay = |c: gpui::Rgba| c.alpha(bg.a + (1. - bg.a) * c.a);
                    (overlay(p.fill_hover), overlay(p.fill_pressed))
                };
                let active_fg = if filled || checked { fg } else { p.text };
                el = el
                    .hover(|s| s.bg(hover).text_color(active_fg))
                    .active(|s| s.bg(pressed).text_color(active_fg));
            }
        }
        el.when(border.a > 0., |el| {
            el.child(
                div()
                    .absolute()
                    .inset_0()
                    .rounded(px(radius))
                    .border(theme.hairline)
                    .border_color(border),
            )
        })
        .when(self.loading, |el| el.child(Spinner::inline(icon_size, fg)))
        .when_some(self.icon.filter(|_| !self.loading), |el, i| {
            el.child(i.size(icon_size))
        })
        .when(!empty, |el| el.child(ControlText(self.label)))
        .when_some(
            self.trailing.filter(|_| !empty || !self.loading),
            |el, i| el.child(i.size(icon_size)),
        )
    }
}
