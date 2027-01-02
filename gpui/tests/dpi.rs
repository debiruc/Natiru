#![cfg(all(target_os = "windows", feature = "fonts", feature = "icons"))]

use gpui::{
    App, Context, Entity, ScrollHandle, TextRenderingMode, Window, WindowOptions, div, point,
    prelude::*, px, rgb, size,
};
use natiru_gpui::{
    Checkbox, Input, Kbd, KbdSize, Lucide, Radio, ScrollArea, init, theme::component as token,
};
use std::{cell::RefCell, rc::Rc, time::Duration};

struct Controls {
    input: Entity<Input>,
    scroll: ScrollHandle,
}

impl Render for Controls {
    fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
        ScrollArea::new("scroll")
            .size_full()
            .bg(rgb(0x101010))
            .track_scroll(&self.scroll)
            .child(
                div()
                    .flex()
                    .flex_col()
                    .items_start()
                    .p(px(12.))
                    .gap(px(12.))
                    .w(px(224.))
                    .h(px(1000.))
                    .child(Kbd::new().text("Ctrl").size(KbdSize::Sm))
                    .child(self.input.clone())
                    .child(Radio::new("radio").checked(true).label("Balanced"))
                    .child(
                        Checkbox::new("check")
                            .checked(true)
                            .label("Control")
                            .description("Details"),
                    ),
            )
    }
}

fn sample(window: &mut Window, cx: &mut App) -> (i32, [i32; 7]) {
    window.refresh();
    window.draw(cx).clear(cx);
    let image = window.render_to_image().unwrap();
    let mut boxes = window
        .painted_quads()
        .into_iter()
        .filter(|q| q.corner_radii.top_left.0 > 0.)
        .map(|q| {
            let b = q.bounds;
            [b.top(), b.left(), b.bottom(), b.right()].map(|v| v.0.round() as i32)
        })
        .collect::<Vec<_>>();
    boxes.sort();
    boxes.dedup();
    let [thumb, key, field, radio, dot, check] = boxes[..] else {
        panic!("unexpected controls: {boxes:?}")
    };
    let dp = |n: f32| (n * window.scale_factor()).round() as i32;
    assert_eq!(thumb[3] - thumb[1], dp(4.));
    assert_eq!(
        thumb[2] - thumb[0],
        dp(window.viewport_size().height.as_f32().powi(2) / 1000.)
    );
    // Twice the displacement in device pixels, retaining half-pixel differences
    let offset = |[top, _, bottom, _]: [i32; 4], left: i32, right: i32| {
        let mut rows = (top + 1..bottom - 1)
            .filter(|&y| (left..right).any(|x| image.get_pixel(x as u32, y as u32)[1] > 55));
        let first = rows.next().expect("missing glyph");
        first + rows.next_back().expect("incomplete glyph") + 1 - top - bottom
    };
    let gap = token::FIELD_GAP[1];
    let text = field[1] + dp(token::FIELD_PADDING[1] + token::FIELD_ICON_SIZE[1] + gap);
    let clear = field[3] - dp(token::FIELD_PADDING[1] + token::FIELD_CLEAR_SIZE[1]);
    (
        key[0],
        [
            offset(key, key[1], key[3]),
            offset(field, field[1] + 2, text - dp(gap * 0.5)),
            offset(field, text, text + dp(9.)),
            offset(field, clear, field[3] - 2),
            offset(radio, radio[3] + 2, radio[3] + dp(80.)),
            dot[0] + dot[2] - radio[0] - radio[2],
            offset(check, check[3] + 2, check[3] + dp(80.)),
        ],
    )
}

#[test]
#[ignore = "requires a Windows desktop with DirectWrite and a D3D11 device"]
fn rendered_alignment() {
    let results = Rc::new(RefCell::new(Vec::new()));
    let frames = results.clone();
    gpui_platform::application().run(move |cx: &mut App| {
        cx.set_reduce_motion(true);
        cx.set_text_rendering_mode(TextRenderingMode::Grayscale);
        let opening = cx.open_window(
            WindowOptions {
                show: false,
                focus: false,
                ..Default::default()
            },
            |window, cx| {
                init(window, cx).unwrap();
                let input =
                    cx.new(|cx| Input::new(window, cx).icon(Lucide::Folder).clearable(true));
                cx.new(|_| Controls {
                    input,
                    scroll: ScrollHandle::new(),
                })
            },
        );
        cx.spawn(async move |cx| {
            let handle = opening.await.unwrap();
            handle
                .update(cx, |_, window, _| window.resize(size(px(560.), px(440.))))
                .unwrap();
            for _ in 0..60 {
                cx.background_executor()
                    .timer(Duration::from_millis(16))
                    .await;
                if handle
                    .update(cx, |_, w, _| w.viewport_size().width > px(100.))
                    .unwrap()
                {
                    break;
                }
            }
            let (input, scroll) = handle
                .update(cx, |view, _, _| (view.input.clone(), view.scroll.clone()))
                .unwrap();
            let handle: gpui::AnyWindowHandle = handle.into();
            cx.update(|cx| {
                handle
                    .update(cx, |_, w, cx| {
                        for scale in [1., 1.25, 1.5, 1.75, 2., 1.25] {
                            w.set_scale_factor(scale);
                            let frames = [
                                (0., "H"),
                                (0., "H中文"),
                                (0., "H🙂"),
                                (0.75, "H"),
                                (3.5, "H"),
                            ]
                            .map(|(dy, text)| {
                                input.update(cx, |input, cx| input.set_text(text, w, cx));
                                scroll.set_offset(point(px(0.), px(-dy)));
                                sample(w, cx)
                            });
                            results.borrow_mut().push((scale, frames));
                        }
                    })
                    .unwrap();
                cx.quit();
            });
        })
        .detach();
    });
    assert_eq!(frames.borrow().len(), 6);
    for (scale, frames) in frames.borrow().iter() {
        let (top, offsets) = frames[0];
        assert!(frames.last().unwrap().0 < top);
        for (_, current) in frames {
            assert_eq!(*current, offsets, "{scale}x");
        }
        assert!(
            offsets.iter().all(|d| d.abs() <= 1),
            "{scale}x: {offsets:?}"
        );
        let [key, _, text, clear, radio, dot, check] = offsets;
        assert_eq!([clear, dot], [0, 0], "{scale}x");
        if *scale == 1.25 {
            assert_eq!([key, text, radio, check], [0; 4]);
        }
    }
}
