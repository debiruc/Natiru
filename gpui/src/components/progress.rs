use super::{ControlText, spinner::paint_ring};
use crate::{Theme, theme::component as token};
use gpui::{
    Animation, AnimationExt, App, Bounds, ElementId, FontWeight, Pixels, Rgba, Role, SharedString,
    StyleRefinement, Window, canvas, div, prelude::*, px,
};
use std::{f32::consts::PI, time::Duration};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum ProgressVariant {
    #[default]
    Bar,
    Ring,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum ProgressSize {
    Sm,
    #[default]
    Md,
    Lg,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum ProgressTone {
    #[default]
    Accent,
    Success,
    Warn,
    Danger,
    Info,
    Neutral,
}

type ValueFormatter = Box<dyn Fn(f32) -> SharedString>;

#[derive(IntoElement)]
pub struct Progress {
    id: ElementId,
    value: f32,
    from: f32,
    to: f32,
    indeterminate: bool,
    variant: ProgressVariant,
    size: ProgressSize,
    tone: ProgressTone,
    label: Option<SharedString>,
    show_value: bool,
    formatter: Option<ValueFormatter>,
    animated: bool,
    style: StyleRefinement,
}

impl Progress {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            value: 0.,
            from: 0.,
            to: 100.,
            indeterminate: false,
            variant: ProgressVariant::Bar,
            size: ProgressSize::Md,
            tone: ProgressTone::Accent,
            label: None,
            show_value: false,
            formatter: None,
            animated: true,
            style: StyleRefinement::default(),
        }
    }
    pub fn value(mut self, value: f32) -> Self {
        self.value = value;
        self
    }
    pub fn from(mut self, from: f32) -> Self {
        self.from = from;
        self
    }
    pub fn to(mut self, to: f32) -> Self {
        self.to = to;
        self
    }
    pub fn indeterminate(mut self, indeterminate: bool) -> Self {
        self.indeterminate = indeterminate;
        self
    }
    pub fn variant(mut self, variant: ProgressVariant) -> Self {
        self.variant = variant;
        self
    }
    pub fn size(mut self, size: ProgressSize) -> Self {
        self.size = size;
        self
    }
    pub fn tone(mut self, tone: ProgressTone) -> Self {
        self.tone = tone;
        self
    }
    pub fn label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = Some(label.into());
        self
    }
    pub fn show_value(mut self, show_value: bool) -> Self {
        self.show_value = show_value;
        self
    }
    pub fn value_formatter(mut self, formatter: impl Fn(f32) -> SharedString + 'static) -> Self {
        self.formatter = Some(Box::new(formatter));
        self
    }
    pub fn animated(mut self, animated: bool) -> Self {
        self.animated = animated;
        self
    }
}

impl Styled for Progress {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}

pub(super) fn fraction(value: f32, from: f32, to: f32) -> f32 {
    let span = (to - from).abs().max(1e-9);
    ((value - from) / span).clamp(0., 1.)
}

pub(super) fn format_value(
    frac: f32,
    formatter: Option<&ValueFormatter>,
    value: f32,
) -> SharedString {
    if let Some(f) = formatter {
        f(value)
    } else {
        format!("{}%", (frac * 100.).round() as i32).into()
    }
}

fn paint_bar(
    bounds: Bounds<Pixels>,
    phase: Option<f32>,
    fraction: f32,
    color: Rgba,
    window: &mut Window,
) {
    let width = bounds.size.width;
    let height = bounds.size.height;
    let (start, end) = if let Some(phase) = phase {
        let start = phase * width;
        (
            start.max(px(0.)),
            (start + px(24.).max(width * 0.36)).min(width),
        )
    } else {
        let min = if fraction > 0.001 { height } else { px(0.) };
        (px(0.), (width * fraction).max(min).min(width))
    };
    if end > start {
        let mut rect = bounds;
        rect.origin.x += start;
        rect.size.width = end - start;
        window.paint_quad(gpui::fill(rect, color).corner_radii(height.min(rect.size.width) * 0.5));
    }
}

impl RenderOnce for Progress {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let i = self.size as usize;
        let frac = fraction(self.value, self.from, self.to);
        let display = if self.animated && !self.indeterminate {
            super::transition(
                (self.id.clone(), "value"),
                frac,
                token::PROGRESS_VALUE_DURATION,
                window,
                cx,
            )
        } else {
            frac
        };
        let formatted = format_value(frac, self.formatter.as_ref(), self.value);
        let fill = match self.tone {
            ProgressTone::Accent => p.accent,
            ProgressTone::Success => p.success,
            ProgressTone::Warn => p.warn,
            ProgressTone::Danger => p.danger,
            ProgressTone::Info => p.info,
            ProgressTone::Neutral => p.text,
        };
        let track = p.overlay_tint.alpha(token::progress_track_alpha(dark));
        let mut el = div()
            .id(self.id.clone())
            .role(Role::ProgressIndicator)
            .aria_label(self.label.clone().unwrap_or_else(|| formatted.clone()))
            .aria_numeric_value(self.value as f64)
            .aria_min_numeric_value(self.from as f64)
            .aria_max_numeric_value(self.to as f64);
        if self.variant == ProgressVariant::Ring {
            let d = token::PROGRESS_RING_SIZE[i];
            let stroke = token::PROGRESS_RING_STROKE[i];
            let sweep = if self.indeterminate {
                token::PROGRESS_RING_INDETERMINATE_SWEEP
            } else {
                display * 360.
            };
            let mut ring = div().flex_none().relative().size(px(d));
            if self.show_value && !self.indeterminate && self.size != ProgressSize::Sm {
                ring = ring.child(
                    div()
                        .absolute()
                        .inset_0()
                        .flex()
                        .items_center()
                        .justify_center()
                        .line_height(px(d))
                        .font_family(theme.mono_font_family.clone())
                        .font_weight(FontWeight::MEDIUM)
                        .text_size(px(if self.size == ProgressSize::Lg {
                            m.font_size_small
                        } else {
                            m.font_size_micro
                        }))
                        .text_color(p.text)
                        .child(ControlText(formatted)),
                );
            }
            let paint = move |ring, t| paint_ring(ring, stroke, Some(track), fill, t, sweep);
            el = if self.indeterminate && self.animated && !cx.reduce_motion() {
                el.child(
                    ring.with_animation(
                        (self.id, "ring"),
                        Animation::new(Duration::from_millis(
                            token::PROGRESS_RING_INDETERMINATE_DURATION,
                        ))
                        .repeat(),
                        paint,
                    ),
                )
            } else {
                el.child(paint(ring, 0.))
            };
        } else {
            let h = token::PROGRESS_BAR_HEIGHT[i];
            let header = self.label.is_some() || (self.show_value && !self.indeterminate);
            let bar = div()
                .relative()
                .w_full()
                .h(px(h))
                .rounded_full()
                .bg(track)
                .overflow_hidden();
            let paint = move |bar: gpui::Div, t: f32| {
                let phase = self.indeterminate.then_some(-0.34 + t * 1.34);
                bar.child(
                    canvas(
                        |_, _, _| (),
                        move |bounds, _, window, _| paint_bar(bounds, phase, display, fill, window),
                    )
                    .absolute()
                    .inset_0(),
                )
            };
            let bar = if self.indeterminate && self.animated && !cx.reduce_motion() {
                bar.with_animation(
                    (self.id, "indeterminate"),
                    Animation::new(Duration::from_millis(
                        token::PROGRESS_INDETERMINATE_DURATION,
                    ))
                    .repeat()
                    .with_easing(|t| 0.5 - 0.5 * (t * PI).cos()),
                    paint,
                )
                .into_any_element()
            } else {
                paint(bar, 0.5).into_any_element()
            };
            let col = div()
                .flex()
                .flex_col()
                .min_w_0()
                .gap(px(token::PROGRESS_COLUMN_GAP))
                .when(header, |el| {
                    el.child(
                        div()
                            .flex()
                            .justify_between()
                            .gap(px(m.spacing_small))
                            .when_some(self.label.clone(), |el, text| {
                                el.child(
                                    div()
                                        .flex_1()
                                        .min_w_0()
                                        .truncate()
                                        .text_size(px(m.font_size_small))
                                        .text_color(p.text)
                                        .child(text),
                                )
                            })
                            .when(self.show_value && !self.indeterminate, |el| {
                                el.child(
                                    div()
                                        .flex_none()
                                        .font_family(theme.mono_font_family.clone())
                                        .text_size(px(m.font_size_micro))
                                        .text_color(p.muted_text)
                                        .child(formatted.clone()),
                                )
                            }),
                    )
                })
                .child(bar);
            el = el.w_full().min_w_0().child(col);
        }
        el.style().refine(&self.style);
        el
    }
}
