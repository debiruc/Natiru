use gpui::{
    App, Bounds, Element, ElementId, Font, GlobalElementId, InspectorElementId, LayoutId,
    LineLayout, Pixels, SharedString, TextLayout, Window, px,
};
use std::panic::Location;

// A fallback run can change the shaped line's metrics while typing. Anchor the baseline to the primary font
pub(super) fn baseline_shift(
    window: &Window,
    font: &Font,
    line: &LineLayout,
    height: Pixels,
) -> Pixels {
    let fonts = window.text_system();
    let id = fonts.resolve_font(font);
    let ascent = window.pixel_snap(fonts.ascent(id, line.font_size));
    let descent = window.pixel_snap(fonts.descent(id, line.font_size));
    // Font descent is negative, line descent is positive. Assign odd pixels of leading above the baseline in local coordinates
    let scale = window.scale_factor();
    let baseline = ((height + ascent + descent).as_f32() * scale).round() * 0.5;
    px(baseline.ceil() / scale) - (height + line.ascent - line.descent) * 0.5
}

pub(super) struct ControlText(pub SharedString);

impl Element for ControlText {
    type RequestLayoutState = TextLayout;
    type PrepaintState = ();

    fn id(&self) -> Option<ElementId> {
        None
    }

    fn source_location(&self) -> Option<&'static Location<'static>> {
        None
    }

    fn request_layout(
        &mut self,
        id: Option<&GlobalElementId>,
        inspector: Option<&InspectorElementId>,
        window: &mut Window,
        cx: &mut App,
    ) -> (LayoutId, TextLayout) {
        self.0.request_layout(id, inspector, window, cx)
    }

    fn prepaint(
        &mut self,
        id: Option<&GlobalElementId>,
        inspector: Option<&InspectorElementId>,
        mut bounds: Bounds<Pixels>,
        layout: &mut TextLayout,
        window: &mut Window,
        cx: &mut App,
    ) {
        if let Some(line) = layout.line_layout_for_index(0) {
            bounds.origin.y += baseline_shift(
                window,
                &window.text_style().font(),
                &line.unwrapped_layout,
                layout.line_height(),
            );
        }
        self.0.prepaint(id, inspector, bounds, layout, window, cx);
    }

    fn paint(
        &mut self,
        id: Option<&GlobalElementId>,
        inspector: Option<&InspectorElementId>,
        bounds: Bounds<Pixels>,
        layout: &mut TextLayout,
        state: &mut (),
        window: &mut Window,
        cx: &mut App,
    ) {
        self.0
            .paint(id, inspector, bounds, layout, state, window, cx);
    }
}

#[cfg(test)]
#[gpui::test]
fn fallback_runs_keep_the_primary_baseline(cx: &mut gpui::TestAppContext) {
    let cx = cx.add_empty_window();
    for scale in [1., 1.1, 1.25, 1.5, 1.75, 2., 2.25, 1.25] {
        cx.simulate_scale_factor_change(scale);
        cx.run_until_parked();
        cx.update(|window, _| {
            assert_eq!(window.scale_factor(), scale);
            let font = window.text_style().font();
            let height = window.pixel_snap(px(18.));
            let baselines = [(12.594, 3.136), (13.203, 3.307), (14.028, 3.263)].map(|(a, d)| {
                let line = LineLayout {
                    font_size: px(13.),
                    ascent: px(a),
                    descent: px(d),
                    ..Default::default()
                };
                let shift = baseline_shift(window, &font, &line, height);
                let baseline = shift + (height - line.ascent - line.descent) * 0.5 + line.ascent;
                let device = baseline.as_f32() * scale;
                assert!((device - device.round()).abs() < 0.001);
                device.round()
            });
            assert_eq!(baselines, [baselines[0]; 3], "{scale}x");
        });
    }
}
