mod buffer;
mod platform;

use self::buffer::Buffer;
use super::{Icon, Size, centered_length, text::baseline_shift};
use crate::{
    ResolvedTheme, Theme,
    theme::{component as token, mix},
};
use gpui::{
    App, Bounds, ClipboardItem, Context, CursorStyle, ElementInputHandler, EventEmitter,
    FocusHandle, Focusable, KeyDownEvent, MouseButton, MouseDownEvent, MouseMoveEvent, PathBuilder,
    Pixels, Point, Rgba, Role, ShapedLine, SharedString, Task, TextAlign, UnderlineStyle, Window,
    canvas, div, fill, point, prelude::*, px, rgba, size,
};
use std::{ops::Range, time::Duration};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum InputVariant {
    #[default]
    Filled,
    Outline,
    Ghost,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum InputEvent {
    Changed,
    Accepted,
    Blurred,
}

struct Layout {
    line: ShapedLine,
    bounds: Bounds<Pixels>,
    origin_x: Pixels,
}

/// A single-line editor. Keep the entity returned by cx.new across render passes
pub struct Input {
    focus: FocusHandle,
    buffer: Buffer,
    undo: Vec<Buffer>,
    redo: Vec<Buffer>,
    layout: Option<Layout>,
    scroll: Pixels,
    dragging: bool,
    caret: bool,
    blink: Option<Task<()>>,
    placeholder: SharedString,
    label: Option<SharedString>,
    icon: Option<Icon>,
    variant: InputVariant,
    size: Size,
    invalid: bool,
    disabled: bool,
    read_only: bool,
    mono: bool,
    clearable: bool,
}

impl EventEmitter<InputEvent> for Input {}
impl Focusable for Input {
    fn focus_handle(&self, _: &App) -> FocusHandle {
        self.focus.clone()
    }
}

impl Input {
    pub fn new(window: &mut Window, cx: &mut Context<Self>) -> Self {
        let focus = cx.focus_handle().tab_stop(true);
        cx.on_focus(&focus, window, |input, _, cx| {
            input.reset_blink(cx);
            cx.notify();
        })
        .detach();
        cx.on_blur(&focus, window, |input, _, cx| {
            input.blink = None;
            input.dragging = false;
            input.buffer.marked = None;
            cx.emit(InputEvent::Blurred);
            cx.notify();
        })
        .detach();
        Self {
            focus,
            buffer: Buffer::default(),
            undo: vec![],
            redo: vec![],
            layout: None,
            scroll: px(0.),
            dragging: false,
            caret: true,
            blink: None,
            placeholder: SharedString::default(),
            label: None,
            icon: None,
            variant: InputVariant::Filled,
            size: Size::Md,
            invalid: false,
            disabled: false,
            read_only: false,
            mono: false,
            clearable: false,
        }
    }
    pub fn placeholder(mut self, text: impl Into<SharedString>) -> Self {
        self.placeholder = text.into();
        self
    }
    pub fn aria_label(mut self, label: impl Into<SharedString>) -> Self {
        self.label = Some(label.into());
        self
    }
    pub fn icon(mut self, icon: impl Into<Icon>) -> Self {
        self.icon = Some(icon.into());
        self
    }
    pub fn size(mut self, size: Size) -> Self {
        self.size = size.max(Size::Sm);
        self
    }
    pub fn variant(mut self, variant: InputVariant) -> Self {
        self.variant = variant;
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
    pub fn read_only(mut self, read_only: bool) -> Self {
        self.read_only = read_only;
        self
    }
    pub fn mono(mut self, mono: bool) -> Self {
        self.mono = mono;
        self
    }
    pub fn clearable(mut self, clearable: bool) -> Self {
        self.clearable = clearable;
        self
    }
    pub fn value(mut self, value: &str) -> Self {
        self.buffer
            .replace(0..self.text().len(), value, false, None);
        self
    }
    pub fn text(&self) -> &str {
        &self.buffer.text
    }
    pub fn set_invalid(&mut self, invalid: bool, cx: &mut Context<Self>) {
        self.invalid = invalid;
        cx.notify();
    }
    pub fn set_read_only(&mut self, read_only: bool, window: &mut Window, cx: &mut Context<Self>) {
        self.read_only = read_only;
        self.buffer.marked = None;
        window.notify_text_input_changed(&self.focus);
        cx.notify();
    }
    pub fn set_disabled(&mut self, disabled: bool, window: &mut Window, cx: &mut Context<Self>) {
        self.disabled = disabled;
        if disabled && self.focus.is_focused(window) {
            window.blur(cx);
        }
        cx.notify();
    }
    pub fn set_text(&mut self, text: &str, window: &mut Window, cx: &mut Context<Self>) {
        self.buffer.replace(0..self.text().len(), text, false, None);
        self.undo.clear();
        self.redo.clear();
        self.changed(window, cx);
    }
    pub fn select_all(&mut self, window: &mut Window, cx: &mut Context<Self>) {
        self.buffer.anchor = 0;
        self.buffer.head = self.text().len();
        self.selection_changed(window, cx);
    }

    fn editable(&self) -> bool {
        !self.disabled && !self.read_only
    }

    fn reset_blink(&mut self, cx: &mut Context<Self>) {
        self.caret = true;
        self.blink = (!cx.reduce_motion()).then(|| {
            cx.spawn(async move |this, cx| {
                loop {
                    cx.background_executor()
                        .timer(Duration::from_millis(530))
                        .await;
                    if this
                        .update(cx, |input, cx| {
                            input.caret = !input.caret;
                            cx.notify();
                        })
                        .is_err()
                    {
                        break;
                    }
                }
            })
        });
    }

    fn selection_changed(&mut self, window: &Window, cx: &mut Context<Self>) {
        if self.focus.is_focused(window) {
            self.reset_blink(cx);
        }
        window.notify_text_selection_changed(&self.focus);
        cx.notify();
    }

    fn changed(&mut self, window: &Window, cx: &mut Context<Self>) {
        self.layout = None;
        if self.focus.is_focused(window) {
            self.reset_blink(cx);
        }
        window.notify_text_input_changed(&self.focus);
        cx.emit(InputEvent::Changed);
        cx.notify();
    }

    fn edit(
        &mut self,
        range: Option<Range<usize>>,
        text: &str,
        composing: bool,
        selection: Option<Range<usize>>,
        window: &mut Window,
        cx: &mut Context<Self>,
    ) {
        if !self.editable() {
            return;
        }
        let bytes = range
            .map(|r| self.buffer.bytes(r))
            .or_else(|| self.buffer.marked.clone())
            .unwrap_or_else(|| self.buffer.selection());
        if self.buffer.marked.is_none() {
            if bytes.is_empty() && text.is_empty() {
                return;
            }
            if self.undo.len() >= 64 {
                self.undo.remove(0);
            }
            self.undo.push(self.buffer.clone());
            self.redo.clear();
        }
        self.buffer.replace(bytes, text, composing, selection);
        self.changed(window, cx);
    }

    fn hit(&self, position: Point<Pixels>) -> usize {
        if self.text().is_empty() {
            return 0;
        }
        let Some(layout) = self.layout.as_ref() else {
            return self.buffer.head;
        };
        layout
            .line
            .closest_index_for_x(position.x - layout.origin_x)
            .min(self.text().len())
    }

    fn mouse_down(&mut self, event: &MouseDownEvent, window: &mut Window, cx: &mut Context<Self>) {
        window.focus(&self.focus, cx);
        let index = self.hit(event.position);
        self.dragging = event.click_count == 1;
        match event.click_count {
            1 => self.buffer.select(index, event.modifiers.shift),
            2 => self.buffer.select_word(index),
            _ => {
                self.select_all(window, cx);
                return;
            }
        }
        self.selection_changed(window, cx);
    }

    fn key_down(&mut self, event: &KeyDownEvent, window: &mut Window, cx: &mut Context<Self>) {
        if self.disabled || self.buffer.marked.is_some() || event.prefer_character_input {
            return;
        }
        let key = event.keystroke.key.as_str();
        let mods = event.keystroke.modifiers;
        let shortcut = mods.secondary(cx) && !mods.alt;
        let word = if cfg!(target_os = "macos") {
            mods.alt
        } else {
            shortcut
        };
        match key {
            "a" if shortcut => self.select_all(window, cx),
            "c" | "x" if shortcut => {
                let selected = self.buffer.selection();
                if !selected.is_empty() {
                    cx.write_to_clipboard(ClipboardItem::new_string(
                        self.text()[selected].to_owned(),
                    ));
                    if key == "x" {
                        self.edit(None, "", false, None, window, cx);
                    }
                }
            }
            "v" if shortcut && self.editable() => {
                if let Some(text) = cx.read_from_clipboard().and_then(|clip| clip.text()) {
                    self.edit(None, &text, false, None, window, cx);
                }
            }
            "z" | "y" if shortcut && self.editable() => {
                let (src, dst) = if key == "y" || mods.shift {
                    (&mut self.redo, &mut self.undo)
                } else {
                    (&mut self.undo, &mut self.redo)
                };
                if let Some(previous) = src.pop() {
                    dst.push(std::mem::replace(&mut self.buffer, previous));
                    self.changed(window, cx);
                }
            }
            "left" | "right" | "home" | "end" => {
                let range = self.buffer.selection();
                let forward = matches!(key, "right" | "end");
                let edge = matches!(key, "home" | "end") || (cfg!(target_os = "macos") && shortcut);
                let head = if edge {
                    if forward { self.text().len() } else { 0 }
                } else if !mods.shift && !range.is_empty() && !word {
                    if forward { range.end } else { range.start }
                } else {
                    self.buffer.adjacent(forward, word)
                };
                self.buffer.select(head, mods.shift);
                self.selection_changed(window, cx);
            }
            "backspace" | "delete" if self.editable() => {
                let mut range = self.buffer.selection();
                if range.is_empty() {
                    if key == "delete" {
                        range.end = self.buffer.adjacent(true, word);
                    } else {
                        range.start = self.buffer.adjacent(false, word);
                    }
                }
                self.edit(Some(self.buffer.utf16(range)), "", false, None, window, cx);
            }
            "enter" if !mods.modified() => cx.emit(InputEvent::Accepted),
            "escape" => window.blur(cx),
            _ => return,
        }
        window.prevent_default();
        cx.stop_propagation();
    }

    fn paint_text(
        &mut self,
        bounds: Bounds<Pixels>,
        theme: &ResolvedTheme,
        window: &mut Window,
        cx: &mut Context<Self>,
    ) {
        let active = !self.disabled && self.focus.is_focused(window);
        if active {
            window.handle_input(
                &self.focus,
                ElementInputHandler::new(bounds, cx.entity()),
                cx,
            );
        }
        let colors = theme.colors;
        let empty = self.text().is_empty();
        let text = if empty {
            self.placeholder.clone()
        } else {
            SharedString::from(self.text().to_owned())
        };
        let style = window.text_style();
        let mut runs = Vec::with_capacity(3);
        if let Some(range) = &self.buffer.marked {
            if range.start > 0 {
                runs.push(style.to_run(range.start));
            }
            let mut run = style.to_run(range.len());
            run.underline = Some(UnderlineStyle {
                thickness: theme.hairline,
                color: Some(colors.accent_text.into()),
                wavy: false,
            });
            runs.push(run);
            if range.end < text.len() {
                runs.push(style.to_run(text.len() - range.end));
            }
        } else {
            let mut run = style.to_run(text.len());
            if empty {
                run.color = colors.placeholder_text.into();
            }
            runs.push(run);
        }
        let line = window.text_system().shape_line(
            text,
            style.font_size.to_pixels(window.rem_size()),
            &runs,
            None,
        );
        let caret_x = line.x_for_index(self.buffer.head);
        let width = (bounds.size.width - px(1.)).max(px(0.));
        self.scroll = if empty {
            px(0.)
        } else {
            self.scroll
                .max(caret_x - width)
                .min(caret_x)
                .min((line.width - width).max(px(0.)))
        };
        let origin = bounds.origin - point(self.scroll, px(0.));
        let range = self.buffer.selection();
        if active && !range.is_empty() {
            let x = origin.x + line.x_for_index(range.start);
            let y = origin.x + line.x_for_index(range.end);
            window.paint_quad(fill(
                Bounds::from_corners(
                    point(x.min(y), bounds.top()),
                    point(x.max(y), bounds.bottom()),
                ),
                colors.accent_border,
            ));
        }
        let shift = baseline_shift(window, &style.font(), &line, bounds.size.height);
        let _ = line.paint(
            origin + point(px(0.), shift),
            bounds.size.height,
            TextAlign::Left,
            None,
            window,
            cx,
        );
        if active && range.is_empty() && self.caret && !self.read_only {
            window.paint_quad(fill(
                Bounds::new(
                    origin + point(caret_x, px(0.)),
                    size(px(1.), bounds.size.height),
                ),
                colors.accent_text,
            ));
        }
        self.layout = Some(Layout {
            line,
            bounds,
            origin_x: origin.x,
        });
    }

    fn chrome(&self, t: &ResolvedTheme, focused: bool, hover: bool) -> (Rgba, Rgba) {
        use InputVariant::*;
        let (p, d) = (t.colors, t.dark);
        let ghost = self.variant == Ghost;
        let surface = |weight| mix(p.surface, p.text, weight);
        let fill = if self.disabled || self.read_only {
            if ghost {
                rgba(0)
            } else if self.disabled {
                p.fill_faint
            } else if d {
                mix(p.surface, p.canvas, 0.44)
            } else {
                surface(0.016)
            }
        } else {
            match self.variant {
                Ghost if focused || hover => p.fill_faint,
                Ghost => rgba(0),
                Outline if !d => p.surface,
                Outline => mix(
                    p.canvas,
                    p.text,
                    if focused {
                        0.04
                    } else if hover {
                        0.025
                    } else {
                        0.
                    },
                ),
                Filled => surface(if focused {
                    token::field_focus_mix(d)
                } else if hover {
                    token::field_hover_mix(d)
                } else {
                    token::field_fill_mix(d)
                }),
            }
        };
        let border = if self.invalid {
            mix(
                p.surface,
                p.danger,
                if focused {
                    token::field_invalid_focus_mix(d)
                } else if hover {
                    token::field_invalid_hover_mix(d)
                } else {
                    token::field_invalid_mix(d)
                },
            )
        } else if ghost && !focused {
            rgba(0)
        } else if self.read_only {
            surface(match (focused, d) {
                (true, true) => 0.24,
                (true, false) => 0.26,
                (false, true) => 0.06,
                (false, false) => 0.08,
            })
        } else if focused {
            mix(p.surface, p.accent, token::field_focus_border_mix(d))
        } else if self.variant == Outline {
            surface(if hover {
                token::field_outline_hover_mix(d)
            } else {
                token::field_outline_mix(d)
            })
        } else {
            surface(if hover {
                token::field_border_hover_mix(d)
            } else {
                token::field_border_mix(d)
            })
        };
        (fill, border)
    }
}

fn clear_mark() -> impl IntoElement {
    canvas(
        |_, _, _| (),
        |bounds, _, window, _| {
            let r = bounds.size.width * 0.15;
            let mut path = PathBuilder::stroke(bounds.size.width * 0.07);
            for x in [-r, r] {
                path.move_to(bounds.center() - point(x, r));
                path.line_to(bounds.center() + point(x, r));
            }
            if let Ok(path) = path.build() {
                window.paint_path(path, window.text_style().color);
            }
        },
    )
    .size_full()
}

impl Render for Input {
    fn render(&mut self, window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let t = Theme::current(window, cx);
        let (m, p) = (t.metrics, t.colors);
        let focused = !self.disabled && self.focus.is_focused(window);
        let i = self.size.field_index();
        let (fill, border) = self.chrome(&t, focused, false);
        let (hover, edge) = self.chrome(&t, focused, true);
        let id = cx.entity_id();
        let entity = cx.entity();
        let size = self.size.font(m);
        let height = px(token::FIELD_HEIGHT[i]);
        let mut el = div()
            .id(("natiru-input", id))
            .key_context("NatiruInput")
            .role(Role::TextInput)
            .aria_label(
                self.label
                    .clone()
                    .unwrap_or_else(|| self.placeholder.clone()),
            )
            .aria_placeholder(self.placeholder.clone())
            .aria_value(self.text().to_owned())
            .w_full()
            .min_w_0()
            .h(height)
            .flex()
            .items_center()
            .gap(px(token::FIELD_GAP[i]))
            .px(px(token::FIELD_PADDING[i]) - t.hairline)
            .rounded(px(self.size.radius(m)))
            .bg(fill)
            .border(t.hairline)
            .border_color(border)
            .font_family(if self.mono {
                t.mono_font_family.clone()
            } else {
                t.font_family.clone()
            })
            .text_size(px(size))
            .text_color(p.text)
            .when_some(self.icon.clone(), |el, icon| {
                let diameter = centered_length(window, height, token::FIELD_ICON_SIZE[i]);
                el.child(icon.size(diameter.into()).color(if self.invalid {
                    p.danger
                } else if focused {
                    p.muted_text
                } else {
                    p.placeholder_text
                }))
            })
            .child(
                div()
                    .flex_1()
                    .min_w_0()
                    .h(centered_length(window, height, size + 5.))
                    .overflow_hidden()
                    .child(
                        canvas(
                            |_, _, _| (),
                            move |bounds, _, window, cx| {
                                entity.update(cx, |input, cx| {
                                    input.paint_text(bounds, &t, window, cx)
                                })
                            },
                        )
                        .size_full(),
                    ),
            );
        if self.disabled {
            return el.opacity(m.disabled_opacity);
        }
        el = el
            .track_focus(&self.focus)
            .cursor(CursorStyle::IBeam)
            .hover(|s| s.bg(hover).border_color(edge))
            .on_key_down(cx.listener(Self::key_down))
            .on_mouse_down(MouseButton::Left, cx.listener(Self::mouse_down))
            .on_mouse_up(
                MouseButton::Left,
                cx.listener(|s, _, _, _| s.dragging = false),
            )
            .on_mouse_up_out(
                MouseButton::Left,
                cx.listener(|s, _, _, _| s.dragging = false),
            )
            .on_mouse_move(cx.listener(|s, e: &MouseMoveEvent, w, cx| {
                if s.dragging && e.pressed_button == Some(MouseButton::Left) {
                    s.buffer.select(s.hit(e.position), true);
                    s.selection_changed(w, cx);
                }
            }));
        if self.clearable && !self.read_only && !self.text().is_empty() {
            el = el.child(
                div()
                    .id("clear")
                    .role(Role::Button)
                    .aria_label("Clear")
                    .cursor_pointer()
                    .size(centered_length(window, height, token::FIELD_CLEAR_SIZE[i]))
                    .rounded_full()
                    .flex()
                    .items_center()
                    .justify_center()
                    .text_color(p.muted_text)
                    .hover(|s| s.bg(p.fill_hover).text_color(p.text))
                    .child(clear_mark())
                    .on_mouse_down(MouseButton::Left, |_, w, cx| {
                        w.prevent_default();
                        cx.stop_propagation();
                    })
                    .on_click(cx.listener(|s, _, w, cx| {
                        w.focus(&s.focus, cx);
                        s.edit(
                            Some(0..s.text().encode_utf16().count()),
                            "",
                            false,
                            None,
                            w,
                            cx,
                        );
                    })),
            );
        }
        el
    }
}

#[cfg(test)]
#[gpui::test]
fn focus_keeps_text_bounds_stable(cx: &mut gpui::TestAppContext) {
    let (field, cx) = cx.add_window_view(|window, cx| {
        crate::init(window, cx).unwrap();
        Input::new(window, cx).value("1").clearable(true)
    });
    let bounds = |cx: &gpui::VisualTestContext| {
        field.read_with(cx, |input, _| input.layout.as_ref().unwrap().bounds)
    };
    for scale in [1., 1.25, 1.5, 1.75, 2.] {
        cx.simulate_scale_factor_change(scale);
        cx.run_until_parked();
        let before = bounds(cx);
        cx.simulate_click(before.center(), gpui::Modifiers::default());
        cx.update(|window, cx| assert!(field.read(cx).focus.is_focused(window)));
        assert_eq!(bounds(cx), before, "focus at {scale}x");
        cx.update(|window, cx| window.blur(cx));
        cx.run_until_parked();
        assert_eq!(bounds(cx), before, "blur at {scale}x");
        let i = Size::Md.field_index();
        let clear_x = before.right() + px(token::FIELD_GAP[i] + token::FIELD_CLEAR_SIZE[i] * 0.5);
        cx.simulate_click(
            point(clear_x, before.center().y),
            gpui::Modifiers::default(),
        );
        cx.run_until_parked();
        field.update_in(cx, |field, window, cx| {
            assert!(field.text().is_empty(), "clear at {scale}x");
            assert!(field.focus.is_focused(window));
            field.set_text("1", window, cx);
            window.blur(cx);
        });
        cx.run_until_parked();
    }
}
