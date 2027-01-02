use super::*;

impl Gallery {
    pub(super) fn overview(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let name = self.name.read(cx).text().trim().to_owned();
        let empty = name.is_empty();
        let create = Button::new("save")
            .label(if self.busy {
                "Saving"
            } else if self.saved {
                "Saved"
            } else {
                "Save changes"
            })
            .icon(if self.saved {
                Lucide::Check
            } else {
                Lucide::Save
            })
            .variant(ButtonVariant::Primary)
            .size(Size::Md)
            .loading(self.busy)
            .disabled(empty)
            .on_click(cx.listener(|s, _, w, cx| s.save(w, cx)));
        let form = Card::new("workspace")
            .title("Workspace settings")
            .flex_1()
            .gap(px(m.spacing_large))
            .header_extra(
                Badge::new(if self.saved { "Saved" } else { "Preview" })
                    .tone(if self.saved {
                        BadgeTone::Success
                    } else {
                        BadgeTone::Accent
                    })
                    .size(BadgeSize::Sm)
                    .dot(true),
            )
            .child(
                column(m.spacing_small)
                    .child(label("Workspace name", t))
                    .child(self.name.clone())
                    .when(empty, |el| {
                        el.child(label("Enter a workspace name", t).text_color(p.danger))
                    }),
            )
            .child(
                Checkbox::new("updates")
                    .label("Desktop notifications")
                    .description("Notify me when a build finishes")
                    .checked(self.checks[0])
                    .disabled(self.busy)
                    .on_change(cx.listener(|s, v: &bool, _, cx| {
                        s.checks[0] = *v;
                        s.saved = false;
                        cx.notify();
                    })),
            )
            .child(
                Toggle::new("sync")
                    .checked(self.toggles[0])
                    .label("Sync settings")
                    .disabled(self.busy)
                    .on_change(cx.listener(|s, v: &bool, _, cx| {
                        s.toggles[0] = *v;
                        s.saved = false;
                        cx.notify();
                    })),
            )
            .footer(
                row(m.spacing_small)
                    .justify_end()
                    .child(
                        Button::new("reset")
                            .label("Reset")
                            .variant(ButtonVariant::Ghost)
                            .disabled(self.busy)
                            .on_click(cx.listener(|s, _, w, cx| {
                                s.name
                                    .update(cx, |input, cx| input.set_text("Studio North", w, cx));
                                s.checks[0] = true;
                                s.toggles[0] = true;
                                s.saved = false;
                                s.message = "Reset".into();
                                cx.notify();
                            })),
                    )
                    .child(create),
            );
        let preview = Card::new("preview")
            .title("Live preview")
            .flex_1()
            .gap(px(m.spacing_large))
            .header_extra(
                Button::new("star")
                    .aria_label("Favorite")
                    .icon(Lucide::Star)
                    .variant(ButtonVariant::Ghost)
                    .size(Size::Xs)
                    .checked(self.favorite)
                    .on_click(cx.listener(|s, _, _, cx| {
                        s.favorite = !s.favorite;
                        cx.notify();
                    })),
            )
            .child(
                Surface::new()
                    .material(Material::Elevated)
                    .p(px(m.spacing_large))
                    .gap(px(m.spacing_large))
                    .child(
                        row(m.spacing_medium)
                            .child(
                                row(0.)
                                    .justify_center()
                                    .size(px(42.))
                                    .flex_none()
                                    .bg(p.accent_soft)
                                    .rounded(px(m.radius_medium))
                                    .child(Icon::new(Lucide::Boxes).size(24.).color(p.accent_text)),
                            )
                            .child(
                                column(2.)
                                    .flex_1()
                                    .min_w_0()
                                    .child(
                                        div()
                                            .truncate()
                                            .font_weight(FontWeight::MEDIUM)
                                            .text_size(px(m.font_size_title))
                                            .line_height(px(m.font_size_title + 5.))
                                            .child(if empty {
                                                "Untitled".to_owned()
                                            } else {
                                                name
                                            }),
                                    )
                                    .child(label("Personal workspace", t)),
                            ),
                    )
                    .child(
                        row(m.spacing_small)
                            .flex_wrap()
                            .child(
                                Badge::new(if self.toggles[0] { "Sync on" } else { "Local" })
                                    .icon(Lucide::Cloud)
                                    .tone(if self.toggles[0] {
                                        BadgeTone::Success
                                    } else {
                                        BadgeTone::Neutral
                                    }),
                            )
                            .child(
                                Badge::new(if self.checks[0] { "Alerts on" } else { "Muted" })
                                    .icon(Lucide::Bell)
                                    .tone(if self.checks[0] {
                                        BadgeTone::Accent
                                    } else {
                                        BadgeTone::Neutral
                                    }),
                            ),
                    ),
            )
            .child(
                row(m.spacing_small)
                    .child(Icon::new(Lucide::Info).color(p.muted_text))
                    .child(label("Changes stay in this demo.", t)),
            )
            .footer(
                row(m.spacing_small)
                    .justify_between()
                    .child(label("Status", t))
                    .child(if self.busy {
                        Spinner::new("save-busy")
                            .size(Size::Sm)
                            .label("Saving")
                            .into_any_element()
                    } else {
                        Badge::new(if self.saved { "Saved" } else { "Ready" })
                            .tone(BadgeTone::Success)
                            .dot(true)
                            .into_any_element()
                    }),
            );
        let mut colors = row(m.spacing_medium).flex_wrap();
        for (label_text, color) in [
            ("Canvas", p.canvas),
            ("Surface", p.surface),
            ("Elevated", p.elevated),
            ("Accent", p.accent),
            ("Success", p.success),
            ("Warning", p.warn),
            ("Danger", p.danger),
        ] {
            colors = colors.child(
                column(m.spacing_xs)
                    .flex_1()
                    .min_w(px(71.))
                    .child(
                        div()
                            .w_full()
                            .h(px(44.))
                            .rounded(px(m.radius_small))
                            .bg(color)
                            .border(t.hairline)
                            .border_color(p.hairline_strong),
                    )
                    .child(div().child(label_text))
                    .child(
                        label(format!("#{:06X}", u32::from(color) >> 8), t)
                            .font_family(t.mono_font_family.clone())
                            .text_size(px(m.font_size_micro)),
                    ),
            );
        }
        column(m.spacing_large)
            .child(
                row(m.spacing_large)
                    .items_stretch()
                    .child(form)
                    .child(preview),
            )
            .child(
                Card::new("tokens")
                    .title("Theme tokens")
                    .header_extra(
                        label("shared/tokens.json", t).font_family(t.mono_font_family.clone()),
                    )
                    .child(colors),
            )
    }
}
