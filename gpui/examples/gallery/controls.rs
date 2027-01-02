use super::*;

impl Gallery {
    fn sample(
        &self,
        id: impl Into<gpui::ElementId>,
        name: &'static str,
        cx: &Context<Self>,
    ) -> Button {
        Button::new(id)
            .label(name)
            .on_click(cx.listener(move |s, _, _, cx| {
                s.clicks += 1;
                s.message = format!("{name}  ·  {} clicks", s.clicks).into();
                cx.notify();
            }))
    }

    pub(super) fn buttons(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        use ButtonVariant::*;
        let m = t.metrics;
        let mut variants = row(m.spacing_medium).flex_wrap();
        for (variant, name) in [
            (Primary, "Primary"),
            (Secondary, "Secondary"),
            (Outline, "Outline"),
            (Ghost, "Ghost"),
            (Link, "Link"),
            (Danger, "Danger"),
        ] {
            variants = variants.child(self.sample(name, name, cx).variant(variant));
        }
        let mut sizes = row(m.spacing_medium).flex_wrap();
        for (size, name) in [
            (Size::Xs, "XS"),
            (Size::Sm, "SM"),
            (Size::Md, "MD"),
            (Size::Lg, "LG"),
        ] {
            sizes = sizes.child(self.sample(name, name, cx).variant(Primary).size(size));
        }
        sizes = sizes
            .child(
                self.sample("pill", "Pill", cx)
                    .pill(true)
                    .variant(Outline)
                    .icon(Lucide::Sparkles),
            )
            .child(
                self.sample("add", "Add", cx)
                    .label("")
                    .aria_label("Add")
                    .variant(Primary)
                    .icon(Lucide::Plus)
                    .pill(true),
            );
        let icons = row(m.spacing_medium)
            .flex_wrap()
            .child(
                self.sample("publish", "Publish", cx)
                    .variant(Primary)
                    .icon(Lucide::Rocket),
            )
            .child(self.sample("create", "Create", cx).icon(Lucide::Plus))
            .child(
                self.sample("next", "Continue", cx)
                    .trailing_icon(Lucide::ArrowRight)
                    .variant(Outline),
            )
            .child(
                self.sample("delete", "Delete", cx)
                    .icon(Lucide::Trash2)
                    .variant(Danger),
            )
            .child(
                Button::new("fav")
                    .label("Favorite")
                    .icon(Lucide::Heart)
                    .checked(self.favorite)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.favorite = !s.favorite;
                        cx.notify();
                    })),
            );
        let states = row(m.spacing_medium)
            .flex_wrap()
            .child(
                Button::new("save")
                    .label(if self.busy { "Saving" } else { "Click to save" })
                    .icon(Lucide::Save)
                    .variant(Primary)
                    .loading(self.busy)
                    .disabled(self.name.read(cx).text().trim().is_empty())
                    .on_click(cx.listener(|s, _, w, cx| s.save(w, cx))),
            )
            .child(Button::new("loading").label("Loading").loading(true))
            .child(Button::new("disabled").label("Disabled").disabled(true))
            .child(
                Button::new("disabled-primary")
                    .label("Disabled")
                    .variant(Primary)
                    .icon(Lucide::Lock)
                    .disabled(true),
            );
        column(m.spacing_medium)
            .child(
                Card::new("variants")
                    .title("Variants")
                    .header_extra(label(self.message.clone(), t))
                    .child(variants),
            )
            .child(Card::new("sizes").title("Sizes and shapes").child(sizes))
            .child(Card::new("icons").title("Icons and selection").child(icons))
            .child(Card::new("states").title("States").child(states))
    }

    pub(super) fn inputs(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let m = t.metrics;
        let count = self.name.read(cx).text().chars().count();
        let mut normal = Card::new("editable")
            .title("Editable fields")
            .description("Try selecting text, pasting, undoing an edit or typing with an IME.");
        for (name, field) in [
            ("SM · Outline", &self.fields[0]),
            ("MD · Filled", &self.name),
            ("LG · Ghost", &self.fields[1]),
        ] {
            normal = normal.child(
                row(m.spacing_large)
                    .child(label(name, t).w(px(110.)))
                    .child(div().flex_1().min_w_0().child(field.clone())),
            );
        }
        let mut states = Card::new("states").title("Validation and access");
        for (i, name) in ["Invalid", "Read only", "Disabled"].into_iter().enumerate() {
            states = states.child(
                row(m.spacing_large)
                    .child(label(name, t).w(px(110.)))
                    .child(div().flex_1().min_w_0().child(self.fields[2 + i].clone())),
            );
        }
        column(m.spacing_large)
            .child(
                normal.footer(
                    row(m.spacing_medium)
                        .justify_between()
                        .child(label("The filled field also updates Overview.", t))
                        .child(
                            Badge::new(format!("{count} characters"))
                                .mono(true)
                                .size(BadgeSize::Sm),
                        ),
                ),
            )
            .child(states)
    }

    pub(super) fn switches(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let m = t.metrics;
        let toggles = self.page == Page::Toggle;
        let mut sizes = Card::new("sizes").title("Sizes");
        for (i, (size, name)) in [
            (Size::Sm, "Small"),
            (Size::Md, "Medium"),
            (Size::Lg, "Large"),
        ]
        .into_iter()
        .enumerate()
        {
            let change = cx.listener(move |s, v: &bool, _, cx| {
                if toggles {
                    s.toggles[i] = *v;
                } else {
                    s.checks[i] = *v;
                }
                s.saved = false;
                cx.notify();
            });
            let sample = if toggles {
                Toggle::new(name)
                    .label(name)
                    .size(size)
                    .checked(self.toggles[i])
                    .on_change(change)
                    .into_any_element()
            } else {
                Checkbox::new(name)
                    .label(name)
                    .size(size)
                    .checked(self.checks[i])
                    .on_change(change)
                    .into_any_element()
            };
            sizes = sizes.child(row(m.spacing_large).child(sample));
        }
        let mut states = Card::new("states").title("States").gap(px(m.spacing_large));
        if toggles {
            states = states.child(
                row(m.spacing_large)
                    .flex_wrap()
                    .child(
                        Toggle::new("loading")
                            .loading(true)
                            .checked(true)
                            .label("Loading"),
                    )
                    .child(Toggle::new("disabled").disabled(true).label("Disabled"))
                    .child(
                        Toggle::new("on")
                            .disabled(true)
                            .checked(true)
                            .label("Disabled on"),
                    ),
            );
        } else {
            let count = self.checks.iter().filter(|v| **v).count();
            states = states
                .child(
                    row(m.spacing_large).child(
                        Checkbox::new("all")
                            .checked(count == 3)
                            .indeterminate(count == 1 || count == 2)
                            .label("Select all")
                            .description(format!("{count} of 3 selected"))
                            .on_change(cx.listener(|s, v: &bool, _, cx| {
                                s.checks.fill(*v);
                                s.saved = false;
                                cx.notify();
                            })),
                    ),
                )
                .child(
                    row(m.spacing_large)
                        .child(
                            Checkbox::new("invalid")
                                .invalid(!self.checks[1])
                                .checked(self.checks[1])
                                .label("Required")
                                .on_change(cx.listener(|s, v: &bool, _, cx| {
                                    s.checks[1] = *v;
                                    cx.notify();
                                })),
                        )
                        .child(
                            Checkbox::new("disabled")
                                .disabled(true)
                                .checked(true)
                                .label("Disabled"),
                        ),
                );
        }
        column(m.spacing_large)
            .child(sizes.gap(px(m.spacing_large)))
            .child(states)
    }
}
