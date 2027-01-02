use super::{ControlText, Size};
use crate::{Theme, theme::component as token};
use gpui::{
    Animation, AnimationExt, App, ElementId, LineCap, PathBuilder, PathStyle, Rgba, SharedString,
    StrokeOptions, Window, canvas, div, point, prelude::*, px,
};
use std::{
    f32::consts::{FRAC_PI_2, TAU},
    time::Duration,
};

#[derive(IntoElement)]
pub struct Spinner {
    id: ElementId,
    size: Size,
    diameter: Option<f32>,
    color: Option<Rgba>,
    label: Option<SharedString>,
    running: bool,
    track: bool,
    inline: bool,
}

impl Spinner {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            size: Size::Md,
            diameter: None,
            color: None,
            label: None,
            running: true,
            track: true,
            inline: false,
        }
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size;
        self
    }
    pub fn diameter(mut self, diameter: f32) -> Self {
        self.diameter = Some(diameter);
        self
    }
    pub fn color(mut self, color: Rgba) -> Self {
        self.color = Some(color);
        self
    }
    pub fn label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = Some(label.into());
        self
    }
    pub fn running(mut self, running: bool) -> Self {
        self.running = running;
        self
    }
    pub fn track(mut self, track: bool) -> Self {
        self.track = track;
        self
    }
    pub(super) fn inline(diameter: f32, color: Rgba) -> Self {
        Self {
            inline: true,
            ..Self::new("natiru-spinner")
                .track(false)
                .diameter(diameter)
                .color(color)
        }
    }
}

fn arc_angle(turns: f32) -> f32 {
    turns * TAU - FRAC_PI_2
}

pub(super) fn paint_ring(
    mut ring: gpui::Div,
    stroke: f32,
    track: Option<Rgba>,
    color: Rgba,
    turns: f32,
    sweep_degrees: f32,
) -> gpui::Div {
    // A full arc has coincident endpoints and cannot determine a unique center
    let outline = if sweep_degrees >= 360. {
        Some(color)
    } else {
        track
    };
    if let Some(outline) = outline {
        ring = ring.child(
            div()
                .absolute()
                .inset_0()
                .rounded_full()
                .border(px(stroke))
                .border_color(outline),
        );
    }
    if sweep_degrees <= 0.1 || sweep_degrees >= 360. {
        return ring;
    }
    ring.child(
        canvas(
            |_, _, _| (),
            move |bounds, _, window, _| {
                let radius = (bounds.size.width - px(stroke)) * 0.5;
                if radius <= px(0.) {
                    return;
                }
                let at = |a: f32| bounds.center() + point(radius * a.cos(), radius * a.sin());
                let start = arc_angle(turns);
                let sweep = sweep_degrees.to_radians();
                let mut path =
                    PathBuilder::default().with_style(PathStyle::Stroke(StrokeOptions {
                        line_width: stroke,
                        line_cap: LineCap::Round,
                        ..Default::default()
                    }));
                path.move_to(at(start));
                let radii = point(radius, radius);
                if sweep_degrees > 180. {
                    path.arc_to(radii, px(0.), false, true, at(start + sweep * 0.5));
                }
                path.arc_to(radii, px(0.), false, true, at(start + sweep));
                if let Ok(path) = path.build() {
                    window.paint_path(path, color);
                }
            },
        )
        .absolute()
        .inset_0(),
    )
}

impl RenderOnce for Spinner {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let d = self
            .diameter
            .unwrap_or(token::SPINNER_DIAMETER[self.size as usize])
            .max(2.);
        let color = self.color.unwrap_or(theme.colors.accent);
        let (stroke, sweep, ms) = if self.inline {
            (
                token::SPINNER_INLINE_MIN_STROKE.max(d * token::SPINNER_INLINE_STROKE),
                token::SPINNER_INLINE_SWEEP,
                token::SPINNER_INLINE_DURATION,
            )
        } else {
            (
                token::SPINNER_MIN_STROKE.max(d * token::SPINNER_STROKE),
                token::SPINNER_SWEEP,
                token::SPINNER_DURATION,
            )
        };
        let ring = div().flex_none().relative().size(px(d));
        let track = self
            .track
            .then(|| color.alpha(token::spinner_track_alpha(theme.dark)));
        let paint = move |ring, t| paint_ring(ring, stroke, track, color, t, sweep);
        let ring = if self.running && !cx.reduce_motion() {
            ring.with_animation(
                self.id,
                Animation::new(Duration::from_millis(ms)).repeat_synced(),
                paint,
            )
            .into_any_element()
        } else {
            paint(ring, 0.).into_any_element()
        };
        let font = if self.size == Size::Md {
            theme.metrics.font_size_small
        } else {
            self.size.font(theme.metrics)
        };
        div()
            .flex()
            .items_center()
            .gap(px(token::SPINNER_GAP[self.size as usize]))
            .font_family(theme.font_family)
            .text_size(px(font))
            .text_color(theme.colors.muted_text)
            .child(ring)
            .children(self.label.map(ControlText))
    }
}

#[test]
fn ring_starts_at_twelve_and_turns_clockwise_once() {
    for (turns, x, y) in [
        (0., 0., -1.),
        (0.25, 1., 0.),
        (0.5, 0., 1.),
        (0.75, -1., 0.),
        (1., 0., -1.),
    ] {
        let angle = arc_angle(turns);
        assert!((angle.cos() - x).abs() < 1e-6);
        assert!((angle.sin() - y).abs() < 1e-6);
    }
}
