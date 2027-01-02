use crate::Theme;
use gpui::{
    Along, AnyElement, App, Axis, Bounds, Context, CursorStyle, DispatchPhase, ElementId, Entity,
    Hitbox, HitboxBehavior, MouseButton, MouseDownEvent, MouseExitEvent, MouseMoveEvent,
    MouseUpEvent, OngoingScroll, Pixels, ScrollEvent, ScrollHandle, StyleRefinement, Task, Window,
    canvas, div, fill, prelude::*, px,
};
use std::time::{Duration, Instant};

const WHEEL_DURATION: Duration = Duration::from_millis(165);
const HIDE_DELAY: Duration = Duration::from_millis(900);

/// A single-axis viewport with an overlay scrollbar. Give it a bounded height or width
#[derive(IntoElement)]
pub struct ScrollArea {
    id: ElementId,
    axis: Axis,
    handle: Option<ScrollHandle>,
    auto_hide: bool,
    smooth: bool,
    chain_to_parent: bool,
    style: StyleRefinement,
    children: Vec<AnyElement>,
}

impl ScrollArea {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            axis: Axis::Vertical,
            handle: None,
            auto_hide: false,
            smooth: true,
            chain_to_parent: true,
            style: StyleRefinement::default(),
            children: Vec::new(),
        }
    }
    pub fn horizontal(mut self) -> Self {
        self.axis = Axis::Horizontal;
        self
    }
    pub fn track_scroll(mut self, handle: &ScrollHandle) -> Self {
        self.handle = Some(handle.clone());
        self
    }
    pub fn auto_hide(mut self, auto_hide: bool) -> Self {
        self.auto_hide = auto_hide;
        self
    }
    pub fn smooth(mut self, smooth: bool) -> Self {
        self.smooth = smooth;
        self
    }
    /// Pass further scrolling to the parent at either edge by default. Areas without overflow always pass it through
    pub fn chain_to_parent(mut self, enabled: bool) -> Self {
        self.chain_to_parent = enabled;
        self
    }
}

impl Styled for ScrollArea {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}
impl ParentElement for ScrollArea {
    fn extend(&mut self, children: impl IntoIterator<Item = AnyElement>) {
        self.children.extend(children);
    }
}

struct Motion {
    from: Pixels,
    to: Pixels,
    last: Pixels,
    start: Instant,
}

#[derive(Default)]
struct ScrollState {
    handle: ScrollHandle,
    gesture: OngoingScroll,
    motion: Option<Motion>,
    drag: Option<Pixels>,
    hovered: bool,
    hide: Option<Task<()>>,
}

impl ScrollState {
    fn reveal(&mut self, auto_hide: bool, cx: &mut Context<Self>) {
        if auto_hide {
            self.hide = Some(cx.spawn(async move |this, cx| {
                cx.background_executor().timer(HIDE_DELAY).await;
                let _ = this.update(cx, |state, cx| {
                    state.hide = None;
                    cx.notify();
                });
            }));
        }
    }

    fn set_position(&self, axis: Axis, position: Pixels) {
        self.handle
            .set_offset(self.handle.offset().apply_along(axis, |_| -position));
    }

    fn advance(&mut self, axis: Axis, smooth: bool, cx: &App) {
        let Some(mut motion) = self.motion.take() else {
            return;
        };
        // An external handle update or a layout clamp takes precedence over a pending wheel target
        if -self.handle.offset().along(axis) != motion.last {
            return;
        }
        let elapsed = cx.background_executor().now().duration_since(motion.start);
        let to = motion.to.min(self.handle.max_offset().along(axis));
        if !smooth || elapsed >= WHEEL_DURATION {
            self.set_position(axis, to);
            return;
        }
        let t = elapsed.as_secs_f32() / WHEEL_DURATION.as_secs_f32();
        motion.last = to + (motion.from - to) * (1. - t).powi(3);
        self.set_position(axis, motion.last);
        self.motion = Some(motion);
    }

    fn wheel(
        &mut self,
        event: &ScrollEvent,
        axis: Axis,
        smooth: bool,
        chain_to_parent: bool,
        cx: &App,
    ) -> bool {
        let mods = event.modifiers;
        if mods.control || mods.alt || mods.platform || mods.function || self.drag.is_some() {
            return false;
        }
        // Windows already includes the user's wheel line count and can remap Shift to the x axis
        let mut delta = event.delta.pixel_delta(px(16.));
        if event.delta.precise() {
            self.gesture.filter(&mut delta, event.touch_phase);
        }
        let delta = match axis {
            Axis::Vertical if mods.shift => return false,
            Axis::Horizontal if mods.shift && delta.x == px(0.) => delta.y,
            _ => delta.along(axis),
        };
        if delta == px(0.) {
            return false;
        }
        let animate = smooth && !event.delta.precise();
        if animate {
            self.advance(axis, smooth, cx);
        }
        let from = -self.handle.offset().along(axis);
        let max = self.handle.max_offset().along(axis);
        let mut to = (from - delta).clamp(px(0.), max);
        if to == from {
            self.motion = None;
            return !chain_to_parent && max > px(0.);
        }
        if !animate {
            self.motion = None;
            self.set_position(axis, to);
            return true;
        }
        if let Some(motion) = &self.motion
            && (motion.to - from).signum() == (to - from).signum()
        {
            to = (motion.to - delta).clamp(px(0.), max);
            // Restarting an ease already aimed at the edge can starve a scrollable ancestor
            if to == motion.to {
                return true;
            }
        }
        self.motion = Some(Motion {
            from,
            to,
            last: from,
            start: cx.background_executor().now(),
        });
        true
    }
}

#[derive(Clone, Copy)]
struct Rail {
    axis: Axis,
    track: Bounds<Pixels>,
    start: Pixels,
    length: Pixels,
    travel: Pixels,
    max: Pixels,
}

impl Rail {
    fn new(handle: &ScrollHandle, axis: Axis, window: &Window) -> Option<Self> {
        let bounds = handle.bounds();
        let max = handle.max_offset().along(axis);
        let extent = bounds.size.along(axis);
        let cross = axis.invert();
        if max <= px(2.) || extent <= px(24.) || bounds.size.along(cross) < px(10.) {
            return None;
        }
        // Rounding both ends independently would change the thumb length as it moves
        let length = window.pixel_snap((extent * (extent / (extent + max))).max(px(24.)));
        let travel = extent - length;
        let start = bounds.origin.along(axis) + travel * (-handle.offset().along(axis) / max);
        let track = Bounds::new(
            bounds
                .origin
                .apply_along(cross, |_| bounds.bottom_right().along(cross) - px(10.)),
            bounds.size.apply_along(cross, |_| px(10.)),
        );
        Some(Self {
            axis,
            track,
            start,
            length,
            travel,
            max,
        })
    }

    fn thumb(self, width: Pixels) -> Bounds<Pixels> {
        let cross = self.axis.invert();
        Bounds::new(
            self.track
                .origin
                .apply_along(self.axis, |_| self.start)
                .apply_along(cross, |edge| edge + px(8.) - width),
            self.track
                .size
                .apply_along(self.axis, |_| self.length)
                .apply_along(cross, |_| width),
        )
    }

    fn listen(
        self,
        hitbox: Hitbox,
        state: Entity<ScrollState>,
        auto_hide: bool,
        window: &mut Window,
    ) {
        let axis = self.axis;
        let id = hitbox.id;
        window.set_cursor_style(CursorStyle::PointingHand, &hitbox);
        let down = state.clone();
        window.on_mouse_event(move |event: &MouseDownEvent, phase, window, cx| {
            if phase != DispatchPhase::Bubble
                || event.button != MouseButton::Left
                || !id.is_hovered(window)
            {
                return;
            }
            window.prevent_default();
            cx.stop_propagation();
            down.update(cx, |s, cx| {
                s.motion = None;
                let grab = event.position.along(axis) - self.start;
                if (px(0.)..=self.length).contains(&grab) {
                    s.drag = Some(grab);
                } else {
                    let step = self.track.size.along(axis) * 0.8 * grab.signum();
                    let target = -s.handle.offset().along(axis) + step;
                    s.set_position(axis, target.clamp(px(0.), self.max));
                }
                s.reveal(auto_hide, cx);
                cx.notify();
            });
        });
        let moving = state.clone();
        window.on_mouse_event(move |event: &MouseMoveEvent, phase, window, cx| {
            if phase != DispatchPhase::Capture {
                return;
            }
            let hovered = id.is_hovered(window);
            let s = moving.read(cx);
            if s.hovered == hovered && s.drag.is_none() {
                return;
            }
            moving.update(cx, |s, cx| {
                s.hovered = hovered;
                if let Some(grab) = s.drag {
                    if event.dragging() {
                        let pos = event.position.along(axis) - self.track.origin.along(axis) - grab;
                        s.set_position(axis, self.max * (pos / self.travel).clamp(0., 1.));
                        cx.stop_propagation();
                    } else {
                        s.drag = None;
                    }
                }
                cx.notify();
            });
        });
        let exit = state.clone();
        window.on_mouse_event(move |_: &MouseExitEvent, phase, _, cx| {
            if phase == DispatchPhase::Capture && exit.read(cx).hovered {
                exit.update(cx, |s, cx| {
                    s.hovered = false;
                    cx.notify();
                });
            }
        });
        window.on_mouse_event(move |event: &MouseUpEvent, phase, _, cx| {
            if phase == DispatchPhase::Capture
                && event.button == MouseButton::Left
                && state.read(cx).drag.is_some()
            {
                state.update(cx, |s, cx| {
                    s.drag = None;
                    s.reveal(auto_hide, cx);
                    cx.notify();
                });
                cx.stop_propagation();
            }
        });
    }
}

impl RenderOnce for ScrollArea {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let axis = self.axis;
        let smooth = self.smooth && !cx.reduce_motion();
        let auto_hide = self.auto_hide;
        let state = window.use_keyed_state((self.id.clone(), "scroll"), cx, |_, _| {
            ScrollState::default()
        });
        let (handle, active, visible, pressed) = state.update(cx, |s, cx| {
            if let Some(handle) = self.handle {
                s.handle = handle;
            }
            s.advance(axis, smooth, cx);
            if s.motion.is_some() {
                window.request_animation_frame();
            }
            let active = s.hovered || s.drag.is_some();
            (
                s.handle.clone(),
                active,
                active || !auto_hide || s.hide.is_some(),
                s.drag.is_some(),
            )
        });
        let duration = theme.metrics.duration_fast;
        let opacity = super::transition(
            (self.id.clone(), "visibility"),
            f32::from(visible),
            duration,
            window,
            cx,
        );
        let hover = super::transition(
            (self.id.clone(), "hover"),
            f32::from(active),
            duration,
            window,
            cx,
        );
        let idle = 0.18 * 0.65;
        let alpha = if pressed {
            if theme.dark { 0.48 } else { 0.44 }
        } else {
            let over = if theme.dark { 0.34 } else { 0.30 };
            idle + (over - idle) * hover
        };
        let color = theme.colors.text.alpha(alpha * opacity);
        let width = window.pixel_snap(px(4. + 2. * hover));
        let wheel = state.clone();
        // Hidden overflow lets GPUI measure, clamp and clip without applying the same wheel input twice
        let viewport = div()
            .id("viewport")
            .size_full()
            .overflow_hidden()
            .track_scroll(&handle)
            .when(axis == Axis::Horizontal, |el| {
                el.flex().flex_row().items_start()
            })
            .on_scroll(move |event, _, cx| {
                wheel.update(cx, |s, cx| {
                    if s.wheel(event, axis, smooth, self.chain_to_parent, cx) {
                        s.reveal(auto_hide, cx);
                        cx.stop_propagation();
                        cx.notify();
                    }
                });
            })
            .children(self.children);
        let rail = canvas(
            move |_, window, _| {
                let rail = Rail::new(&handle, axis, window)?;
                let hitbox =
                    window.insert_hitbox(rail.track, HitboxBehavior::BlockMouseExceptScroll);
                Some((rail, hitbox))
            },
            move |_, rail, window, cx| {
                if let Some((rail, hitbox)) = rail {
                    let thumb = window.pixel_snap_bounds(rail.thumb(width));
                    window.paint_quad(fill(thumb, color).corner_radii(width * 0.5));
                    rail.listen(hitbox, state, auto_hide, window);
                } else {
                    state.update(cx, |s, _| {
                        s.hovered = false;
                        s.drag = None;
                    });
                }
            },
        )
        .absolute()
        .inset_0();
        let mut root = div().id(self.id).relative().min_w_0().min_h_0();
        root.style().refine(&self.style);
        root.child(viewport).child(rail)
    }
}
