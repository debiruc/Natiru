use super::*;

impl Gallery {
    pub(super) fn cards(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let m = t.metrics;
        let mut examples = column(m.spacing_large);
        for (i, (variant, title, text)) in [
            (
                CardVariant::Solid,
                "Solid",
                "Default surface with a subtle edge",
            ),
            (
                CardVariant::Elevated,
                "Elevated",
                "Higher contrast on a dark canvas",
            ),
            (
                CardVariant::Outline,
                "Outline",
                "Transparent surface with a border",
            ),
            (
                CardVariant::Ghost,
                "Ghost",
                "Shows a background on interaction",
            ),
        ]
        .into_iter()
        .enumerate()
        {
            let selected = i == self.selected_card;
            examples = examples.child(
                Card::new(("card", i))
                    .title(title)
                    .description(text)
                    .variant(variant)
                    .selected(selected)
                    .header_extra(
                        Icon::new(if selected {
                            Lucide::CircleCheck
                        } else {
                            Lucide::ChevronRight
                        })
                        .size(18.)
                        .color(if selected {
                            t.colors.accent_text
                        } else {
                            t.colors.muted_text
                        }),
                    )
                    .on_click(cx.listener(move |s, _, _, cx| {
                        s.selected_card = i;
                        cx.notify();
                    })),
            );
        }
        examples
    }

    pub(super) fn surfaces(&self, t: &ResolvedTheme) -> Div {
        let m = t.metrics;
        let mut base = row(m.spacing_large);
        for (material, name) in [
            (Material::Solid, "Solid"),
            (Material::Elevated, "Elevated"),
            (Material::Translucent, "Translucent"),
        ] {
            base = base.child(
                Surface::new()
                    .material(material)
                    .flex_1()
                    .h(px(124.))
                    .items_center()
                    .justify_center()
                    .gap(px(m.spacing_medium))
                    .child(
                        Icon::new(Lucide::Layers)
                            .size(24.)
                            .color(t.colors.accent_text),
                    )
                    .child(name),
            );
        }
        let mut shadows = row(m.spacing_large)
            .p(px(m.spacing_large))
            .pb(px(44.))
            .bg(t.colors.fill_faint)
            .rounded(px(m.radius_card));
        for (level, name) in [
            (Elevation::None, "Flat"),
            (Elevation::Low, "Low"),
            (Elevation::High, "High"),
        ] {
            shadows = shadows.child(
                Surface::new()
                    .elevation(level)
                    .flex_1()
                    .h(px(100.))
                    .items_center()
                    .justify_center()
                    .child(name),
            );
        }
        column(m.spacing_large)
            .child(label("Materials", t))
            .child(base)
            .child(label("Elevation", t))
            .child(shadows)
    }

    pub(super) fn badges(&self, t: &ResolvedTheme) -> Div {
        use BadgeTone::*;
        let m = t.metrics;
        let mut list = column(m.spacing_large);
        for (variant, name) in [
            (BadgeVariant::Soft, "Soft"),
            (BadgeVariant::Solid, "Solid"),
            (BadgeVariant::Outline, "Outline"),
        ] {
            let mut items = row(m.spacing_medium).flex_wrap();
            for (tone, text) in [
                (Neutral, "Neutral"),
                (Accent, "Accent"),
                (Success, "Success"),
                (Warn, "Warning"),
                (Danger, "Danger"),
                (Info, "Info"),
            ] {
                items = items.child(Badge::new(text).dot(true).tone(tone).variant(variant));
            }
            list = list.child(Card::new(name).title(name).child(items));
        }
        list.child(
            Card::new("details").title("Sizes, icons and shapes").child(
                row(m.spacing_medium)
                    .flex_wrap()
                    .child(Badge::new("Small").size(BadgeSize::Sm))
                    .child(Badge::new("Medium"))
                    .child(Badge::new("Merged").icon(Lucide::GitBranch).tone(Success))
                    .child(Badge::new("v0.1.0").mono(true).pill(false))
                    .child(Badge::new("New").tone(Accent).variant(BadgeVariant::Solid)),
            ),
        )
    }

    pub(super) fn icons(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let icons = [
            (Lucide::Component, "Component"),
            (Lucide::Sparkles, "Sparkles"),
            (Lucide::Boxes, "Boxes"),
            (Lucide::Layers, "Layers"),
            (Lucide::Folder, "Folder"),
            (Lucide::Cloud, "Cloud"),
            (Lucide::Mail, "Mail"),
            (Lucide::Globe, "Globe"),
            (Lucide::Settings2, "Settings2"),
            (Lucide::Star, "Star"),
            (Lucide::Rocket, "Rocket"),
            (Lucide::Check, "Check"),
            (Lucide::CircleCheck, "CircleCheck"),
            (Lucide::ChevronRight, "ChevronRight"),
            (Lucide::ArrowUpRight, "ArrowUpRight"),
            (Lucide::Plus, "Plus"),
            (Lucide::Activity, "Activity"),
            (Lucide::Command, "Command"),
            (Lucide::SlidersHorizontal, "SlidersHorizontal"),
            (Lucide::Bell, "Bell"),
            (Lucide::Heart, "Heart"),
            (Lucide::Palette, "Palette"),
            (Lucide::Monitor, "Monitor"),
            (Lucide::Sun, "Sun"),
            (Lucide::Moon, "Moon"),
            (Lucide::Lock, "Lock"),
            (Lucide::Search, "Search"),
            (Lucide::Zap, "Zap"),
            (Lucide::BookOpen, "BookOpen"),
            (Lucide::Save, "Save"),
            (Lucide::Trash2, "Trash2"),
            (Lucide::FileText, "FileText"),
        ];
        let (current, name) = icons[self.current_icon];
        let mut grid = row(m.spacing_medium).flex_wrap();
        for (i, (icon, label)) in icons.into_iter().enumerate() {
            grid = grid.child(
                Button::new(("glyph", i))
                    .aria_label(label)
                    .icon(icon)
                    .size(Size::Lg)
                    .variant(ButtonVariant::Outline)
                    .checked(self.current_icon == i)
                    .on_click(cx.listener(move |s, _, _, cx| {
                        s.current_icon = i;
                        cx.notify();
                    })),
            );
        }
        let mut sizes = row(m.spacing_xl);
        for n in [12., 14., 16., 20., 24., 32., 48.] {
            sizes = sizes.child(
                column(m.spacing_small)
                    .items_center()
                    .child(row(0.).h(px(54.)).child(Icon::new(current).size(n)))
                    .child(label(format!("{n}px"), t)),
            );
        }
        column(m.spacing_large)
            .child(
                Card::new("icon")
                    .title(format!("Lucide::{name}"))
                    .description("Choose a glyph to preview it at several sizes.")
                    .header_extra(
                        Badge::new(format!("U+{:04X}", current.glyph() as u32))
                            .mono(true)
                            .tone(BadgeTone::Accent),
                    )
                    .child(sizes.text_color(p.accent_text)),
            )
            .child(Card::new("glyphs").title("Lucide icon font").child(grid))
    }

    pub(super) fn spinners(&self, t: &ResolvedTheme, cx: &Context<Self>) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let mut sizes = row(m.spacing_xl);
        for (name, size) in [
            ("XS", Size::Xs),
            ("SM", Size::Sm),
            ("MD", Size::Md),
            ("LG", Size::Lg),
        ] {
            sizes = sizes.child(
                Spinner::new(name)
                    .size(size)
                    .running(self.spinning)
                    .label(name),
            );
        }
        column(m.spacing_large)
            .child(
                Card::new("motion")
                    .title("Sizes")
                    .header_extra(
                        Toggle::new("running")
                            .label("Running")
                            .checked(self.spinning)
                            .on_change(cx.listener(|s, v: &bool, _, cx| {
                                s.spinning = *v;
                                cx.notify();
                            })),
                    )
                    .child(sizes),
            )
            .child(
                Card::new("tones").title("Colors and tracks").child(
                    row(m.spacing_xl)
                        .flex_wrap()
                        .child(
                            Spinner::new("accent")
                                .label("Loading")
                                .running(self.spinning),
                        )
                        .child(
                            Spinner::new("neutral")
                                .color(p.muted_text)
                                .track(false)
                                .running(self.spinning)
                                .label("No track"),
                        )
                        .child(
                            Spinner::new("success")
                                .color(p.success)
                                .diameter(26.)
                                .running(self.spinning)
                                .label("Custom"),
                        ),
                ),
            )
            .child(
                Card::new("inline").title("Loading controls").child(
                    row(m.spacing_large)
                        .child(
                            Button::new("save")
                                .variant(ButtonVariant::Primary)
                                .label("Saving")
                                .loading(true),
                        )
                        .child(
                            Toggle::new("sync")
                                .label("Syncing")
                                .checked(true)
                                .loading(true),
                        ),
                ),
            )
    }
}
