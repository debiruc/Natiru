use super::*;

impl Gallery {
    pub(super) fn scroll(&self, t: &ResolvedTheme) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let line = || {
            row(m.spacing_medium)
                .h(px(m.row_height + 4.))
                .pr(px(m.spacing_large))
        };
        let value = |text: String| label(text, t).font_family(t.mono_font_family.clone());
        let pages = Page::ALL.into_iter().skip(1).enumerate().map(|(i, page)| {
            line()
                .child(value(format!("{:02}", i + 1)))
                .child(Icon::new(page.icon()).size(15.).color(p.accent_text))
                .child(page.label())
        });
        let metrics = [
            ("Row height", m.row_height),
            ("Title bar", m.title_bar_height),
            ("Sidebar", m.side_bar_width),
            ("Small radius", m.radius_small),
            ("Medium radius", m.radius_medium),
            ("Card radius", m.radius_card),
            ("Small spacing", m.spacing_small),
            ("Medium spacing", m.spacing_medium),
            ("Large spacing", m.spacing_large),
            ("Small text", m.font_size_small),
            ("Body text", m.font_size_medium),
            ("Title text", m.font_size_title),
            ("Hero text", m.font_size_hero),
        ]
        .into_iter()
        .map(|(name, n)| {
            line()
                .justify_between()
                .child(name)
                .child(value(format!("{n} px")))
        });
        let vertical = row(m.spacing_large)
            .items_stretch()
            .child(
                Card::new("components")
                    .flex_1()
                    .title("Always visible")
                    .description("At either end, scrolling moves the page.")
                    .child(ScrollArea::new("pages").h(px(252.)).children(pages)),
            )
            .child(
                Card::new("metrics")
                    .flex_1()
                    .title("Auto-hide")
                    .description("At either end, the page stays still.")
                    .child(
                        ScrollArea::new("values")
                            .h(px(252.))
                            .chain_to_parent(false)
                            .auto_hide(true)
                            .children(metrics),
                    ),
            );
        let swatches = Accent::ALL.into_iter().map(|accent| {
            let color = accent.palette(t.dark).accent;
            column(m.spacing_small)
                .flex_none()
                .w(px(180.))
                .pr(px(m.spacing_medium))
                .child(div().h(px(74.)).rounded(px(m.radius_medium)).bg(color))
                .child(
                    row(m.spacing_small)
                        .justify_between()
                        .child(accent.as_str())
                        .child(value(format!("#{:06X}", u32::from(color) >> 8))),
                )
        });
        let horizontal = Card::new("horizontal")
            .title("Horizontal")
            .description(
                "Hold Shift and turn the wheel, swipe sideways, or drag the bottom scrollbar.",
            )
            .child(
                ScrollArea::new("accents")
                    .horizontal()
                    .h(px(120.))
                    .children(swatches),
            );
        let chaining = Card::new("chaining")
            .title("Scroll chaining")
            .description("Drag each scrollbar to the bottom, then keep scrolling over the list.")
            .child(
                row(m.spacing_medium)
                    .child(value(".chain_to_parent(true)".into()))
                    .child("Left list (default)"),
            )
            .child(
                row(m.spacing_medium)
                    .child(value(".chain_to_parent(false)".into()))
                    .child("Right list"),
            );
        column(m.spacing_large)
            .child(vertical)
            .child(horizontal)
            .child(chaining)
    }
}
