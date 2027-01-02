use super::*;

impl Gallery {
    pub(super) fn dividers(&self, t: &ResolvedTheme) -> Div {
        let m = t.metrics;
        column(m.spacing_large)
            .child(
                Card::new("horizontal")
                    .title("Horizontal")
                    .description("Full-width hairline aligned with the current theme density")
                    .child(
                        column(m.spacing_medium)
                            .child(label("Section above", t))
                            .child(Divider::new())
                            .child(label("Section below", t)),
                    ),
            )
            .child(
                Card::new("vertical").title("Vertical").child(
                    row(m.spacing_large)
                        .h(px(64.))
                        .child(label("Left", t))
                        .child(Divider::new().orientation(DividerOrientation::Vertical))
                        .child(label("Middle", t))
                        .child(Divider::new().vertical())
                        .child(label("Right", t)),
                ),
            )
    }

    pub(super) fn labels(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let m = t.metrics;
        column(m.spacing_large)
            .child(
                Card::new("sizes").title("Sizes and states").child(
                    row(m.spacing_large)
                        .flex_wrap()
                        .child(Label::new("Small").size(LabelSize::Sm))
                        .child(Label::new("Medium").size(LabelSize::Md))
                        .child(Label::new("Required").required(true))
                        .child(Label::new("Invalid").invalid(true))
                        .child(Label::new("Disabled").disabled(true)),
                ),
            )
            .child(
                Card::new("target")
                    .title("Associated control")
                    .description("Click the label to focus the workspace field")
                    .child(
                        row(m.spacing_medium)
                            .child(
                                Label::new("Workspace name")
                                    .target(self.name.read(cx).focus_handle(cx)),
                            )
                            .child(div().flex_1().min_w_0().child(self.name.clone())),
                    ),
            )
    }

    pub(super) fn kbds(&self, t: &ResolvedTheme) -> Div {
        let m = t.metrics;
        column(m.spacing_large)
            .child(
                Card::new("variants").title("Sizes and shapes").child(
                    row(m.spacing_large)
                        .flex_wrap()
                        .child(Kbd::new().text("Ctrl+S").size(KbdSize::Sm))
                        .child(Kbd::new().text("Ctrl+Shift+P"))
                        .child(Kbd::new().keys(["⌘", "K"]))
                        .child(Kbd::new().text("Enter").mono(false))
                        .child(Kbd::new().text("Esc").disabled(true)),
                ),
            )
            .child(
                Card::new("hints").title("Inline hints").child(
                    column(m.spacing_medium)
                        .child(
                            row(m.spacing_medium)
                                .child(Kbd::new().text("Ctrl+S").size(KbdSize::Sm))
                                .child(label("Save changes", t)),
                        )
                        .child(
                            row(m.spacing_medium)
                                .child(Kbd::new().text("⌘ + K").size(KbdSize::Sm))
                                .child(label("Open the command palette", t)),
                        ),
                ),
            )
    }
}
