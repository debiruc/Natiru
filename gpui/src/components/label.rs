use super::ControlText;
use crate::Theme;
use gpui::{
    App, ElementId, FocusHandle, FontWeight, Role, SharedString, StyleRefinement, Window, div,
    prelude::*, px,
};
use std::panic::Location;

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum LabelSize {
    Sm,
    #[default]
    Md,
}

impl From<crate::Size> for LabelSize {
    fn from(size: crate::Size) -> Self {
        match size {
            crate::Size::Xs | crate::Size::Sm => Self::Sm,
            crate::Size::Md | crate::Size::Lg => Self::Md,
        }
    }
}

#[derive(IntoElement)]
pub struct Label {
    id: ElementId,
    text: SharedString,
    size: LabelSize,
    required: bool,
    invalid: bool,
    disabled: bool,
    target: Option<FocusHandle>,
    style: StyleRefinement,
}

impl Label {
    #[track_caller]
    pub fn new(text: impl Into<SharedString>) -> Self {
        Self {
            id: ElementId::CodeLocation(*Location::caller()),
            text: text.into(),
            size: LabelSize::Sm,
            required: false,
            invalid: false,
            disabled: false,
            target: None,
            style: StyleRefinement::default(),
        }
    }
    pub fn id(mut self, id: impl Into<ElementId>) -> Self {
        self.id = id.into();
        self
    }
    pub fn size(mut self, size: impl Into<LabelSize>) -> Self {
        self.size = size.into();
        self
    }
    pub fn required(mut self, required: bool) -> Self {
        self.required = required;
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
    pub fn target(mut self, target: FocusHandle) -> Self {
        self.target = Some(target);
        self
    }
}

impl Styled for Label {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

impl RenderOnce for Label {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m) = (theme.colors, theme.metrics);
        let font_size = match self.size {
            LabelSize::Sm => m.font_size_small,
            LabelSize::Md => m.font_size_medium,
        };
        let enabled = !self.disabled
            && self.target.as_ref().is_none_or(|target| {
                // Disabled controls detach their handle. The dispatch tree is replaced after paint
                let attached = target.is_rendered(window);
                let view = window.current_view();
                let target = target.clone();
                window.defer(cx, move |window, cx| {
                    if attached != target.is_rendered(window) {
                        cx.notify(view);
                    }
                });
                attached
            });
        let interactive = self.target.is_some() && enabled;
        let mut el = div()
            .group("natiru-label")
            .id(self.id)
            .role(Role::Label)
            .aria_label(self.text.clone())
            .flex()
            .items_center()
            .gap(px(crate::theme::component::LABEL_GAP))
            .font_family(theme.font_family)
            .font_weight(FontWeight::MEDIUM)
            .text_size(px(font_size))
            .line_height(px(font_size + 5.))
            .child(
                div()
                    .text_color(if self.invalid { p.danger } else { p.muted_text })
                    .when(interactive && !self.invalid, |el| {
                        el.group_hover("natiru-label", |s| s.text_color(p.text))
                    })
                    .child(ControlText(self.text)),
            )
            .when(self.required, |el| {
                el.child(div().text_color(p.danger).child(ControlText("*".into())))
            })
            .when(!enabled, |el| el.opacity(m.disabled_opacity));
        if let Some(handle) = self.target.filter(|_| !self.disabled) {
            el = el
                .when(interactive, |el| el.cursor_pointer())
                .on_click(move |_, window, cx| {
                    if handle.is_rendered(window) {
                        window.focus(&handle, cx);
                        handle.dispatch_action(&super::ActivateLabelTarget, window, cx);
                        cx.stop_propagation();
                    }
                });
        }
        el.style().refine(&self.style);
        el
    }
}
