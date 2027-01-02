use super::*;

impl Gallery {
    pub(super) fn radios(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        let m = t.metrics;
        let mut sizes = Card::new("sizes").title("Sizes");
        for (size, name) in [
            (Size::Sm, "Small"),
            (Size::Md, "Medium"),
            (Size::Lg, "Large"),
        ]
        .into_iter()
        {
            sizes = sizes.child(
                row(m.spacing_large)
                    .debug_selector(move || format!("size-{name}"))
                    .child(
                        Radio::new(name)
                            .label(name)
                            .size(size)
                            .checked(self.radio_size == size)
                            .on_change(cx.listener(move |s, _, _, cx| {
                                s.radio_size = size;
                                cx.notify();
                            })),
                    ),
            );
        }
        let states = Card::new("states")
            .title("States")
            .gap(px(m.spacing_large))
            .child(
                row(m.spacing_large).flex_wrap().child(
                    Radio::new("described")
                        .label("With description")
                        .description("Radio options support secondary text")
                        .checked(true),
                ),
            )
            .child(
                row(m.spacing_large)
                    .flex_wrap()
                    .child(
                        Radio::new("leading")
                            .label("Leading label")
                            .label_position(RadioLabelPosition::Leading)
                            .checked(true),
                    )
                    .child(
                        Radio::new("invalid")
                            .label("Invalid")
                            .invalid(true)
                            .checked(true),
                    )
                    .child(Radio::new("disabled").label("Disabled").disabled(true))
                    .child(
                        Radio::new("disabled-on")
                            .label("Disabled on")
                            .disabled(true)
                            .checked(true),
                    ),
            );
        let group = RadioGroup::new("radio-mode")
            .aria_label("Power mode")
            .orientation(self.radio_orientation)
            .value(self.radio.clone())
            .on_change(cx.listener(|s, value: &SharedString, _, cx| {
                s.radio = value.clone();
                cx.notify();
            }))
            .child(Radio::new("balanced").value("balanced").label("Balanced"))
            .child(
                Radio::new("performance")
                    .value("performance")
                    .label("Performance"),
            )
            .child(Radio::new("quiet").value("quiet").label("Quiet"));
        let orientation = row(m.spacing_small)
            .child(
                Button::new("orientation-vertical")
                    .label("Vertical")
                    .size(Size::Xs)
                    .checked(self.radio_orientation == RadioGroupOrientation::Vertical)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.radio_orientation = RadioGroupOrientation::Vertical;
                        cx.notify();
                    })),
            )
            .child(
                Button::new("orientation-horizontal")
                    .label("Horizontal")
                    .size(Size::Xs)
                    .checked(self.radio_orientation == RadioGroupOrientation::Horizontal)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.radio_orientation = RadioGroupOrientation::Horizontal;
                        cx.notify();
                    })),
            );
        column(m.spacing_large)
            .child(
                Card::new("active")
                    .title("Controlled selection")
                    .header_extra(
                        Badge::new(self.radio.clone())
                            .mono(true)
                            .tone(BadgeTone::Accent),
                    )
                    .child(group)
                    .footer(orientation),
            )
            .child(sizes.gap(px(m.spacing_large)))
            .child(states)
            .child(
                Card::new("keyboard").child(
                    row(m.spacing_medium)
                        .child(Kbd::new().keys(["↑", "↓"]).size(KbdSize::Sm))
                        .child(label("Move selection inside a RadioGroup", t)),
                ),
            )
    }

    pub(super) fn progress(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        let m = t.metrics;
        let mut tones = row(m.spacing_large).flex_wrap();
        for (tone, name) in [
            (ProgressTone::Accent, "Accent"),
            (ProgressTone::Success, "Success"),
            (ProgressTone::Warn, "Warning"),
            (ProgressTone::Danger, "Danger"),
            (ProgressTone::Info, "Info"),
            (ProgressTone::Neutral, "Neutral"),
        ]
        .into_iter()
        {
            tones = tones.child(
                div().w(px(150.)).child(
                    Progress::new(name)
                        .label(name)
                        .value(self.progress * 100.)
                        .tone(tone)
                        .show_value(true),
                ),
            );
        }
        let mut sizes = row(m.spacing_large).flex_wrap();
        for (size, name) in [
            (ProgressSize::Sm, "Small"),
            (ProgressSize::Md, "Medium"),
            (ProgressSize::Lg, "Large"),
        ]
        .into_iter()
        {
            sizes = sizes.child(
                div().w(px(180.)).child(
                    Progress::new(name)
                        .label(name)
                        .value(self.progress * 100.)
                        .size(size)
                        .show_value(true),
                ),
            );
        }
        let mut rings = row(m.spacing_xl);
        for (size, name) in [
            (ProgressSize::Sm, "SM"),
            (ProgressSize::Md, "MD"),
            (ProgressSize::Lg, "LG"),
        ]
        .into_iter()
        {
            rings = rings.child(
                column(m.spacing_small)
                    .items_center()
                    .child(
                        Progress::new(name)
                            .variant(ProgressVariant::Ring)
                            .size(size)
                            .value(self.progress * 100.)
                            .show_value(true),
                    )
                    .child(label(name, t)),
            );
        }
        let controls = row(m.spacing_medium)
            .flex_wrap()
            .child(
                Button::new("progress-toggle")
                    .label(if self.progress_indeterminate {
                        "Determinate"
                    } else {
                        "Indeterminate"
                    })
                    .size(Size::Xs)
                    .checked(self.progress_indeterminate)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.progress_indeterminate = !s.progress_indeterminate;
                        cx.notify();
                    })),
            )
            .child(
                Button::new("progress-less")
                    .label("−15%")
                    .size(Size::Xs)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.progress = (s.progress - 0.15).clamp(0., 1.);
                        cx.notify();
                    })),
            )
            .child(
                Button::new("progress-more")
                    .label("+15%")
                    .size(Size::Xs)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.progress = (s.progress + 0.15).clamp(0., 1.);
                        cx.notify();
                    })),
            )
            .child(label(
                format!("{}%", (self.progress * 100.).round() as i32),
                t,
            ));
        column(m.spacing_large)
            .child(
                Card::new("interactive")
                    .title("Live progress")
                    .description("Determinate values animate over 220ms; indeterminate modes loop")
                    .header_extra(
                        Badge::new(if self.progress_indeterminate {
                            "Loading"
                        } else {
                            "Active"
                        })
                        .tone(BadgeTone::Accent)
                        .dot(true),
                    )
                    .child(
                        row(m.spacing_xl)
                            .flex_wrap()
                            .child(
                                div()
                                    .flex_1()
                                    .min_w(px(natiru_gpui::theme::component::PROGRESS_MIN_WIDTH))
                                    .child(
                                        Progress::new("primary")
                                            .label("Uploading assets")
                                            .value(self.progress * 100.)
                                            .indeterminate(self.progress_indeterminate)
                                            .show_value(true),
                                    ),
                            )
                            .child(
                                Progress::new("primary-ring")
                                    .variant(ProgressVariant::Ring)
                                    .value(self.progress * 100.)
                                    .indeterminate(self.progress_indeterminate)
                                    .show_value(true),
                            ),
                    )
                    .footer(controls),
            )
            .child(
                Card::new("tones")
                    .title("Tones")
                    .child(column(m.spacing_medium).child(tones)),
            )
            .child(
                Card::new("sizes").title("Bar and ring sizes").child(
                    column(m.spacing_large)
                        .child(row(m.spacing_large).child(sizes.w_full()))
                        .child(rings),
                ),
            )
            .child(
                Card::new("custom")
                    .title("Custom range and formatter")
                    .child(
                        Progress::new("range")
                            .label("Build steps")
                            .value(4.)
                            .from(0.)
                            .to(6.)
                            .tone(ProgressTone::Success)
                            .show_value(true)
                            .value_formatter(|v| format!("{} / 6", v.round() as i32).into()),
                    ),
            )
    }
}
