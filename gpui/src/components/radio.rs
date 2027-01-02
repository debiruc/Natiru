use super::{Change, ControlText, Size, centered_length, interactive, selection_control};
use crate::{
    Theme,
    theme::{component as token, mix},
};
use gpui::{
    App, ElementId, FocusHandle, FontWeight, Role, SharedString, StyleRefinement, Toggled, Window,
    div, prelude::*, px, rgba,
};
use std::{collections::HashMap, rc::Rc};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum RadioLabelPosition {
    #[default]
    Trailing,
    Leading,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum RadioGroupOrientation {
    #[default]
    Vertical,
    Horizontal,
}

#[derive(IntoElement)]
pub struct Radio {
    id: ElementId,
    label: SharedString,
    description: Option<SharedString>,
    value: Option<SharedString>,
    size: Size,
    checked: bool,
    invalid: bool,
    disabled: bool,
    label_position: RadioLabelPosition,
    focus_handle: Option<FocusHandle>,
    change: Option<Change>,
    style: StyleRefinement,
}

impl Radio {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            label: SharedString::default(),
            description: None,
            value: None,
            size: Size::Md,
            checked: false,
            invalid: false,
            disabled: false,
            label_position: RadioLabelPosition::Trailing,
            focus_handle: None,
            change: None,
            style: StyleRefinement::default(),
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
    pub fn value(mut self, value: impl Into<SharedString>) -> Self {
        self.value = Some(value.into());
        self
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size.clamp(Size::Sm, Size::Lg);
        self
    }
    pub fn checked(mut self, checked: bool) -> Self {
        self.checked = checked;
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
    pub fn label_position(mut self, position: RadioLabelPosition) -> Self {
        self.label_position = position;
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

impl Styled for Radio {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

impl RenderOnce for Radio {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size.field_index();
        let font_size = self.size.font(m);
        let (ring_size, line_height) =
            super::selection_sizes(window, token::RADIO_RING_SIZE[i], font_size);
        let has_description = self.description.is_some() && !self.label.is_empty();
        let desc_size = if self.size == Size::Lg {
            m.font_size_small
        } else {
            m.font_size_micro
        };
        let surface = |weight| mix(p.surface, p.text, weight);
        let (bg, hover, press) = if self.checked {
            if self.invalid {
                (p.danger, p.danger_hover, p.danger_pressed)
            } else {
                (p.accent, p.accent_hover, p.accent_pressed)
            }
        } else {
            (
                surface(token::radio_fill_mix(dark)),
                surface(token::radio_hover_mix(dark)),
                surface(token::radio_pressed_mix(dark)),
            )
        };
        let border = |weight, invalid_hover| {
            if self.checked {
                if dark { p.top_highlight } else { rgba(0) }
            } else if self.invalid {
                mix(
                    p.surface,
                    p.danger,
                    if invalid_hover {
                        token::RADIO_INVALID_HOVER_BORDER_MIX
                    } else {
                        token::RADIO_INVALID_BORDER_MIX
                    },
                )
            } else {
                surface(weight)
            }
        };
        let ring = div()
            .id("ring")
            .flex_none()
            .size(ring_size)
            .flex()
            .items_center()
            .justify_center()
            .rounded_full()
            .bg(bg)
            .border(theme.hairline)
            .border_color(border(token::radio_border_mix(dark), false))
            .when(!self.disabled, |el| {
                el.group_hover("natiru-radio", |s| {
                    s.bg(hover)
                        .border_color(border(token::radio_hover_border_mix(dark), true))
                })
                .group_active("natiru-radio", |s| {
                    s.bg(press)
                        .border_color(border(token::radio_pressed_border_mix(dark), true))
                })
            })
            .when(self.checked, |el| {
                let dot_size = centered_length(window, ring_size, token::RADIO_DOT_SIZE[i]);
                el.child(
                    div()
                        .flex_none()
                        .size(dot_size)
                        .rounded_full()
                        .bg(p.bright_text),
                )
            });
        let focus_ring = if self.invalid {
            p.danger.alpha(token::FOCUS_DANGER_ALPHA)
        } else {
            p.accent_border
        };
        let focus = div()
            .absolute()
            .inset(px(-token::FOCUS_MARGIN))
            .rounded_full()
            .border(px(token::FOCUS_WIDTH))
            .border_color(focus_ring)
            .opacity(0.)
            .in_focus(|s| s.opacity(1.));
        let indicator = div()
            .relative()
            .flex_none()
            .size(ring_size)
            .when(has_description, |el| el.mt((line_height - ring_size) * 0.5))
            .flex()
            .items_center()
            .justify_center()
            .child(focus)
            .child(ring);
        let label_block = div()
            .flex()
            .flex_col()
            .gap(px(token::RADIO_LABEL_GAP))
            .when(!self.label.is_empty(), |el| {
                el.child(
                    div()
                        .when(self.description.is_some(), |el| {
                            el.font_weight(FontWeight::MEDIUM)
                        })
                        .text_color(if self.invalid {
                            p.danger
                        } else if self.checked {
                            p.text
                        } else {
                            p.muted_text
                        })
                        .when(!self.disabled && !self.invalid, |el| {
                            el.group_hover("natiru-radio", |s| s.text_color(p.text))
                        })
                        .child(ControlText(self.label.clone())),
                )
            })
            .when_some(self.description, |el, text| {
                el.child(
                    div()
                        .text_size(px(desc_size))
                        .text_color(p.placeholder_text)
                        .child(text),
                )
            });
        let (first, second) = match self.label_position {
            RadioLabelPosition::Trailing => {
                (indicator.into_any_element(), label_block.into_any_element())
            }
            RadioLabelPosition::Leading => {
                (label_block.into_any_element(), indicator.into_any_element())
            }
        };
        let mut root = div()
            .id(self.id)
            .group("natiru-radio")
            .role(Role::RadioButton)
            .aria_label(self.label.clone())
            .aria_toggled(if self.checked {
                Toggled::True
            } else {
                Toggled::False
            })
            .flex()
            .items_center()
            .when(has_description, |el| el.items_start())
            .gap(px(m.spacing_medium))
            .rounded(px(m.radius_small))
            .font_family(theme.font_family)
            .text_size(px(font_size))
            .line_height(line_height)
            .text_color(p.text)
            .child(first)
            .child(second);
        if self.disabled {
            root = root.opacity(m.disabled_opacity);
        } else {
            root = selection_control(
                interactive(root, focus_ring),
                self.focus_handle,
                self.change,
                (!self.checked).then_some(true),
            );
        }
        root.style().refine(&self.style);
        root
    }
}

type StringChange = Rc<dyn Fn(&SharedString, &mut Window, &mut App)>;

#[derive(IntoElement)]
pub struct RadioGroup {
    id: ElementId,
    value: Option<SharedString>,
    orientation: RadioGroupOrientation,
    gap: Option<f32>,
    disabled: bool,
    aria_label: Option<SharedString>,
    change: Option<StringChange>,
    children: Vec<Radio>,
    style: StyleRefinement,
}

impl RadioGroup {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            value: None,
            orientation: RadioGroupOrientation::Vertical,
            gap: None,
            disabled: false,
            aria_label: None,
            change: None,
            children: Vec::new(),
            style: StyleRefinement::default(),
        }
    }
    pub fn value(mut self, value: impl Into<SharedString>) -> Self {
        self.value = Some(value.into());
        self
    }
    pub fn orientation(mut self, orientation: RadioGroupOrientation) -> Self {
        self.orientation = orientation;
        self
    }
    pub fn vertical(self) -> Self {
        self.orientation(RadioGroupOrientation::Vertical)
    }
    pub fn horizontal(self) -> Self {
        self.orientation(RadioGroupOrientation::Horizontal)
    }
    pub fn gap(mut self, gap: f32) -> Self {
        self.gap = Some(gap);
        self
    }
    pub fn disabled(mut self, disabled: bool) -> Self {
        self.disabled = disabled;
        self
    }
    pub fn aria_label(mut self, label: impl Into<SharedString>) -> Self {
        self.aria_label = Some(label.into());
        self
    }
    pub fn on_change(
        mut self,
        action: impl Fn(&SharedString, &mut Window, &mut App) + 'static,
    ) -> Self {
        self.change = Some(Rc::new(action));
        self
    }
    pub fn child(mut self, radio: Radio) -> Self {
        self.children.push(radio);
        self
    }
    pub fn children(mut self, radios: impl IntoIterator<Item = Radio>) -> Self {
        self.children.extend(radios);
        self
    }
}

impl Styled for RadioGroup {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

impl RenderOnce for RadioGroup {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let m = theme.metrics;
        let gap = self.gap.unwrap_or(m.spacing_small);
        let mut root = div()
            .id(self.id.clone())
            .role(Role::RadioGroup)
            .flex()
            .gap(px(gap))
            .when(
                self.orientation == RadioGroupOrientation::Horizontal,
                |el| el.flex_row().items_center().flex_wrap(),
            )
            .when(self.orientation == RadioGroupOrientation::Vertical, |el| {
                el.flex_col()
            });
        if let Some(label) = self.aria_label {
            root = root.aria_label(label);
        }
        let mut children = self.children;
        let mut options = Vec::new();
        let mut selected = None;
        let handles = window.use_keyed_state((self.id, "radio-focus"), cx, |_, _| {
            HashMap::<ElementId, FocusHandle>::new()
        });
        let lost_focus = handles.update(cx, |handles, cx| {
            let mut previous = std::mem::take(handles);
            for (i, radio) in children.iter_mut().enumerate() {
                let value = radio.value.take().unwrap_or_else(|| {
                    if radio.label.is_empty() {
                        format!("radio-{i}").into()
                    } else {
                        radio.label.clone()
                    }
                });
                radio.checked = self.value.as_ref() == Some(&value);
                radio.disabled |= self.disabled;
                if radio.disabled {
                    continue;
                }
                let handle = radio
                    .focus_handle
                    .take()
                    .or_else(|| previous.remove(&radio.id))
                    .unwrap_or_else(|| cx.focus_handle());
                if radio.checked {
                    selected = Some(options.len());
                }
                handles.insert(radio.id.clone(), handle.clone());
                radio.focus_handle = Some(handle.clone());
                options.push((value.clone(), handle));
                if let Some(change) = self.change.clone() {
                    radio.change = Some(Rc::new(move |_, window, cx| change(&value, window, cx)));
                }
            }
            previous.values().any(|handle| handle.is_focused(window))
        });
        let tab_index = selected.unwrap_or(0);
        for (i, (_, handle)) in options.iter_mut().enumerate() {
            *handle = handle.clone().tab_stop(i == tab_index);
        }
        if lost_focus && !options.iter().any(|(_, handle)| handle.is_focused(window)) {
            if let Some((_, handle)) = options.get(tab_index) {
                window.focus(handle, cx);
            } else {
                window.blur(cx);
            }
        }
        root = root
            .children(children)
            .on_key_down(move |event, window, cx| {
                let Some(current) = options
                    .iter()
                    .position(|(_, handle)| handle.is_focused(window))
                else {
                    return;
                };
                let count = options.len();
                let next = match event.keystroke.key.as_str() {
                    "down" | "right" => (current + 1) % count,
                    "up" | "left" => (current + count - 1) % count,
                    _ => return,
                };
                window.prevent_default();
                cx.stop_propagation();
                let (value, handle) = &options[next];
                window.focus(handle, cx);
                if self.value.as_ref() != Some(value)
                    && let Some(change) = &self.change
                {
                    change(value, window, cx);
                }
            });
        root.style().refine(&self.style);
        root
    }
}
