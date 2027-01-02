//! Composable GPUI elements. Use stable, distinct IDs for interactive siblings

mod badge;
mod button;
mod divider;
mod icon;
mod input;
mod kbd;
mod label;
mod progress;
mod radio;
mod scroll;
mod selection;
mod spinner;
mod surface;
mod text;

pub use badge::{Badge, BadgeSize, BadgeTone, BadgeVariant};
pub use button::{Button, ButtonVariant};
pub use divider::{Divider, DividerOrientation};
pub use icon::Icon;
pub use input::{Input, InputEvent, InputVariant};
pub use kbd::{Kbd, KbdSize};
pub use label::{Label, LabelSize};
pub use progress::{Progress, ProgressSize, ProgressTone, ProgressVariant};
pub use radio::{Radio, RadioGroup, RadioGroupOrientation, RadioLabelPosition};
pub use scroll::ScrollArea;
pub use selection::{Checkbox, Toggle};
pub use spinner::Spinner;
pub use surface::{Card, CardVariant, Elevation, Material, Surface};

use self::text::ControlText;
use crate::theme::{Metrics, component as token};
use gpui::{
    App, BoxShadow, ClickEvent, Div, FocusHandle, Pixels, Rgba, Stateful, Window, prelude::*, px,
};
use std::{rc::Rc, time::Instant};

type Click = Box<dyn Fn(&ClickEvent, &mut Window, &mut App)>;
type Change = Rc<dyn Fn(&bool, &mut Window, &mut App)>;

gpui::actions!(natiru, [ActivateLabelTarget]);

#[derive(Clone, Copy, Debug, Default, Eq, Ord, PartialEq, PartialOrd)]
pub enum Size {
    Xs,
    Sm,
    #[default]
    Md,
    Lg,
}

impl Size {
    fn font(self, m: Metrics) -> f32 {
        match self {
            Self::Xs => m.font_size_micro,
            Self::Sm => m.font_size_small,
            Self::Md => m.font_size_medium,
            Self::Lg => m.font_size_base,
        }
    }

    pub(super) fn radius(self, m: Metrics) -> f32 {
        match self {
            Self::Xs | Self::Sm => m.radius_small,
            Self::Md | Self::Lg => m.radius_medium,
        }
    }

    pub(super) fn field_index(self) -> usize {
        (self as usize).saturating_sub(1)
    }
}

fn centered_length(window: &Window, height: Pixels, length: f32) -> Pixels {
    let height = window.pixel_snap(height);
    let inset = window.pixel_snap((height - px(length)) * 0.5);
    height - inset * 2.
}

fn selection_sizes(window: &Window, size: f32, font_size: f32) -> (Pixels, Pixels) {
    let height = (font_size + 5.).max(size);
    // Preserve exact token sizes. For a fractional indicator, snap the insets within the first line instead
    if window.pixel_snap(px(size)) == px(size) {
        (px(size), centered_length(window, px(size), height))
    } else {
        let line = window.pixel_snap(px(height));
        (centered_length(window, line, size), line)
    }
}

fn transition(
    id: (gpui::ElementId, &'static str),
    target: f32,
    duration_ms: u64,
    window: &mut Window,
    cx: &mut App,
) -> f32 {
    if cx.reduce_motion() || duration_ms == 0 {
        return target;
    }
    struct Transition {
        value: f32,
        from: f32,
        to: f32,
        start: Instant,
    }
    let now = cx.background_executor().now();
    let state = window.use_keyed_state(id, cx, |_, _| Transition {
        value: target,
        from: target,
        to: target,
        start: now,
    });
    state.update(cx, |state, _| {
        if state.to != target {
            state.from = state.value;
            state.to = target;
            state.start = now;
        }
        if state.value != target {
            let t = (now.duration_since(state.start).as_secs_f32() * 1000. / duration_ms as f32)
                .min(1.);
            state.value = target + (state.from - target) * (1. - t).powi(3);
            if t < 1. {
                window.request_animation_frame();
            }
        }
        state.value
    })
}

fn interactive(el: Stateful<Div>, ring: Rgba) -> Stateful<Div> {
    el.focusable()
        .tab_stop(true)
        .cursor_pointer()
        .focus_visible(|s| {
            s.shadow(vec![
                BoxShadow::new(px(0.), px(0.), ring.into()).spread_radius(px(token::FOCUS_WIDTH)),
            ])
        })
}

fn selection_control(
    el: Stateful<Div>,
    handle: Option<FocusHandle>,
    change: Option<Change>,
    next: Option<bool>,
) -> Stateful<Div> {
    el.when_some(handle, |el, handle| {
        el.track_focus(&handle)
            .when_some(change.clone(), |el, change| {
                el.on_action(move |_: &ActivateLabelTarget, window, cx| {
                    if let Some(next) = next {
                        change(&next, window, cx);
                    }
                })
            })
    })
    .when_some(change, |el, change| {
        el.on_click(move |_, window, cx| {
            cx.stop_propagation();
            if let Some(next) = next {
                change(&next, window, cx);
            }
        })
    })
}
