use super::{Change, ControlText, Size, Spinner, centered_length, interactive, selection_control};
use crate::{
    Theme,
    theme::{component as token, mix},
};
use gpui::{
    App, ElementId, FocusHandle, FontWeight, PathBuilder, Rgba, Role, SharedString, Toggled,
    Window, canvas, div, point, prelude::*, px,
};
use std::rc::Rc;

#[derive(IntoElement)]
pub struct Checkbox {
    id: ElementId,
    label: SharedString,
    description: Option<SharedString>,
    size: Size,
    checked: bool,
    indeterminate: bool,
    invalid: bool,
    disabled: bool,
    focus_handle: Option<FocusHandle>,
    change: Option<Change>,
}

impl Checkbox {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            label: SharedString::default(),
            description: None,
            size: Size::Md,
            checked: false,
            indeterminate: false,
            invalid: false,
            disabled: false,
            focus_handle: None,
            change: None,
        }
    }
    pub fn label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = label.into();
        self
    }
    pub fn description(mut self, text: impl Into<SharedString>) -> Self {
        self.description = Some(text.into());
        self
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size.max(Size::Sm);
        self
    }
    pub fn checked(mut self, checked: bool) -> Self {
        self.checked = checked;
        self
    }
    pub fn indeterminate(mut self, mixed: bool) -> Self {
        self.indeterminate = mixed;
        self
    }
    pub fn invalid(mut self, invalid: bool) -> Self {
        self.invalid = invalid;
        self
    }
    pub fn disabled(mut self, disabled: bool) -> Self {
        self.disabled = disabled;
        self
    }
    pub fn track_focus(mut self, handle: &FocusHandle) -> Self {
        self.focus_handle = Some(handle.clone().tab_stop(true));
        self
    }
    pub fn on_change(mut self, action: impl Fn(&bool, &mut Window, &mut App) + 'static) -> Self {
        self.change = Some(Rc::new(action));
        self
    }
}

fn check_mark(mixed: bool, color: Rgba, d: f32) -> impl IntoElement {
    canvas(
        |_, _, _| (),
        move |bounds, _, window, _| {
            let at = |x, y| bounds.center() + point(px(x * d), px(y * d));
            let mut path = PathBuilder::stroke(px(d * 0.115));
            if mixed {
                path.move_to(at(-0.25, 0.));
                path.line_to(at(0.25, 0.));
            } else {
                path.move_to(at(-0.25, 0.));
                path.line_to(at(-0.07, 0.18));
                path.line_to(at(0.27, -0.18));
            }
            if let Ok(path) = path.build() {
                window.paint_path(path, color);
            }
        },
    )
    .size(px(d))
    .flex_none()
}

impl RenderOnce for Checkbox {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size.field_index();
        let (box_size, line_height) =
            super::selection_sizes(window, token::CHECKBOX_SIZE[i], self.size.font(m));
        let has_description = self.description.is_some() && !self.label.is_empty();
        let mixed = self.indeterminate && !self.checked;
        let filled = self.checked || mixed;
        let surface = |weight| mix(p.surface, p.text, weight);
        let (bg, hover, press) = if !filled {
            (
                surface(token::checkbox_fill_mix(dark)),
                surface(token::checkbox_hover_mix(dark)),
                surface(token::checkbox_pressed_mix(dark)),
            )
        } else if self.invalid {
            (p.danger, p.danger_hover, p.danger_pressed)
        } else {
            (p.accent, p.accent_hover, p.accent_pressed)
        };
        let border = |weight, active| {
            if filled {
                if dark { p.top_highlight } else { gpui::rgba(0) }
            } else if self.invalid {
                mix(p.surface, p.danger, if active { 0.78 } else { 0.62 })
            } else {
                surface(weight)
            }
        };
        let ring = if self.invalid {
            p.danger.alpha(token::FOCUS_DANGER_ALPHA)
        } else {
            p.accent_border
        };
        let indicator = div()
            .id("indicator")
            .flex_none()
            .size(box_size)
            .when(has_description, |el| el.mt((line_height - box_size) * 0.5))
            .flex()
            .items_center()
            .justify_center()
            .rounded(px(token::CHECKBOX_RADIUS[i]))
            .bg(bg)
            .border(theme.hairline)
            .border_color(border(token::checkbox_border_mix(dark), false))
            .when(!self.disabled, |el| {
                el.group_hover("natiru-check", |s| {
                    s.bg(hover)
                        .border_color(border(token::checkbox_hover_border_mix(dark), true))
                })
                .group_active("natiru-check", |s| {
                    s.bg(press)
                        .border_color(border(token::checkbox_pressed_border_mix(dark), true))
                })
            })
            .when(filled, |el| {
                el.child(check_mark(mixed, p.bright_text, box_size.into()))
            });
        let mut root = div()
            .id(self.id)
            .group("natiru-check")
            .role(Role::CheckBox)
            .aria_label(self.label.clone())
            .aria_toggled(if mixed {
                Toggled::Mixed
            } else if self.checked {
                Toggled::True
            } else {
                Toggled::False
            })
            .flex()
            .items_center()
            .when(has_description, |el| el.items_start())
            .gap(px(m.spacing_medium))
            .rounded(px(m.radius_small))
            .text_size(px(self.size.font(m)))
            .line_height(line_height)
            .text_color(p.text)
            .font_family(theme.font_family)
            .child(indicator);
        if !self.disabled {
            root = selection_control(
                interactive(root, ring),
                self.focus_handle,
                self.change,
                Some(!self.checked),
            );
        } else {
            root = root.opacity(m.disabled_opacity);
        }
        root.when(!self.label.is_empty() || self.description.is_some(), |el| {
            el.child(
                div()
                    .flex()
                    .flex_col()
                    .gap(px(2.))
                    .when(!self.label.is_empty(), |el| {
                        el.child(
                            div()
                                .when(self.description.is_some(), |el| {
                                    el.font_weight(FontWeight::MEDIUM)
                                })
                                .child(ControlText(self.label)),
                        )
                    })
                    .when_some(self.description, |el, text| {
                        el.child(
                            div()
                                .text_color(p.muted_text)
                                .text_size(px(if self.size == Size::Lg {
                                    m.font_size_small
                                } else {
                                    m.font_size_micro
                                }))
                                .child(text),
                        )
                    }),
            )
        })
    }
}

#[derive(IntoElement)]
pub struct Toggle {
    id: ElementId,
    label: SharedString,
    size: Size,
    checked: bool,
    disabled: bool,
    loading: bool,
    focus_handle: Option<FocusHandle>,
    change: Option<Change>,
}

impl Toggle {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            label: SharedString::default(),
            size: Size::Md,
            checked: false,
            disabled: false,
            loading: false,
            focus_handle: None,
            change: None,
        }
    }
    pub fn label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = label.into();
        self
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size.max(Size::Sm);
        self
    }
    pub fn checked(mut self, checked: bool) -> Self {
        self.checked = checked;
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
    pub fn track_focus(mut self, handle: &FocusHandle) -> Self {
        self.focus_handle = Some(handle.clone().tab_stop(true));
        self
    }
    pub fn on_change(mut self, action: impl Fn(&bool, &mut Window, &mut App) + 'static) -> Self {
        self.change = Some(Rc::new(action));
        self
    }
}

impl RenderOnce for Toggle {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size.field_index();
        // Derive the knob from the snapped track so opposite insets stay equal at fractional DPI
        let w = window.pixel_snap(px(token::TOGGLE_WIDTH[i]));
        let h = window.pixel_snap(px(token::TOGGLE_HEIGHT[i]));
        let inset = window.pixel_snap(px(token::TOGGLE_INSET));
        let diameter = h - inset * 2.;
        let position = super::transition(
            (self.id.clone(), "knob"),
            if self.checked { 1. } else { 0. },
            m.duration_normal,
            window,
            cx,
        );
        let x = inset + (w - h) * position;
        let enabled = !(self.disabled || self.loading);
        let (bg, hover, press) = if self.checked {
            (p.accent, p.accent_hover, p.accent_pressed)
        } else {
            (
                if dark {
                    p.fill_pressed
                } else {
                    p.overlay_tint.alpha(0.14)
                },
                p.overlay_tint.alpha(token::toggle_hover_alpha(dark)),
                p.overlay_tint.alpha(token::toggle_pressed_alpha(dark)),
            )
        };
        let muted = dark && !self.checked;
        let knob = div()
            .id("knob")
            .absolute()
            .left(x)
            .top(inset)
            .size(diameter)
            .rounded_full()
            .bg(if muted { p.muted_text } else { p.bright_text })
            .when(enabled && muted, |el| {
                el.group_hover("natiru-toggle", |s| s.bg(p.text))
            })
            .flex()
            .justify_center()
            .items_center()
            .when(self.loading, |el| {
                el.child(Spinner::inline(
                    centered_length(window, diameter, token::TOGGLE_ICON_SIZE[i]).into(),
                    if self.checked { p.accent } else { p.canvas },
                ))
            });
        let border = if self.checked {
            if dark { p.top_highlight } else { gpui::rgba(0) }
        } else {
            p.hairline
        };
        let track = div()
            .id("track")
            .flex_none()
            .w(w)
            .h(h)
            .rounded_full()
            .bg(bg)
            .when(enabled, |el| {
                el.group_hover("natiru-toggle", |s| s.bg(hover))
                    .group_active("natiru-toggle", |s| s.bg(press))
            })
            .child(
                div()
                    .absolute()
                    .inset_0()
                    .rounded_full()
                    .border(theme.hairline)
                    .border_color(border)
                    .when(enabled && !self.checked, |el| {
                        el.group_hover("natiru-toggle", |s| s.border_color(p.hairline_strong))
                    }),
            )
            .child(knob);
        let root = div()
            .id(self.id)
            .group("natiru-toggle")
            .role(Role::Switch)
            .aria_label(self.label.clone())
            .aria_toggled(if self.checked {
                Toggled::True
            } else {
                Toggled::False
            })
            .flex()
            .items_center()
            .gap(px(m.spacing_medium))
            .rounded(px(m.radius_small))
            .font_family(theme.font_family)
            .text_size(px(self.size.font(m)))
            .line_height(h)
            .text_color(p.text)
            .child(track)
            .when(!self.label.is_empty(), |el| {
                el.child(ControlText(self.label))
            });
        if enabled {
            selection_control(
                interactive(root, p.accent_border),
                self.focus_handle,
                self.change,
                Some(!self.checked),
            )
        } else {
            root.opacity(if self.disabled {
                m.disabled_opacity
            } else {
                token::TOGGLE_LOADING_OPACITY
            })
        }
    }
}
