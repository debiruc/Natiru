use super::{Click, interactive};
use crate::{
    ResolvedTheme, Theme,
    theme::{component as token, mix},
};
use gpui::{
    AnyElement, App, BoxShadow, ClickEvent, ElementId, FontWeight, Role, SharedString,
    StyleRefinement, Window, div, prelude::*, px, rgba,
};

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum Material {
    #[default]
    Solid,
    Elevated,
    Translucent,
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum Elevation {
    #[default]
    None,
    Low,
    High,
}

impl Elevation {
    fn shadows(self, theme: &ResolvedTheme) -> Vec<BoxShadow> {
        let (sigma, y, opacity) = match self {
            Self::None => return vec![],
            Self::Low => (
                token::SHADOW_SIGMA,
                token::SHADOW_OFFSET_Y,
                token::shadow_opacity(theme.dark),
            ),
            Self::High => (
                token::SHADOW_HIGH_SIGMA,
                token::SHADOW_HIGH_OFFSET_Y,
                token::shadow_high_opacity(theme.dark),
            ),
        };
        vec![
            BoxShadow::new(px(0.), px(y), theme.colors.shadow.opacity(opacity).into())
                .blur_radius(px(sigma * 2.)),
        ]
    }
}

#[derive(Default, IntoElement)]
pub struct Surface {
    material: Material,
    elevation: Elevation,
    style: StyleRefinement,
    children: Vec<AnyElement>,
}

impl Surface {
    pub fn new() -> Self {
        Self::default()
    }
    pub fn material(mut self, material: Material) -> Self {
        self.material = material;
        self
    }
    pub fn elevation(mut self, elevation: Elevation) -> Self {
        self.elevation = elevation;
        self
    }
}

impl Styled for Surface {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}
impl ParentElement for Surface {
    fn extend(&mut self, children: impl IntoIterator<Item = AnyElement>) {
        self.children.extend(children);
    }
}
impl RenderOnce for Surface {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        let theme = Theme::current(window, cx);
        let p = theme.colors;
        let fill = match self.material {
            Material::Solid => p.surface,
            Material::Elevated => p.elevated,
            Material::Translucent => p.glass_tint,
        };
        let mut el = div()
            .flex()
            .flex_col()
            .rounded(px(theme.metrics.radius_card))
            .bg(fill)
            .border(theme.hairline)
            .border_color(p.hairline)
            .shadow(self.elevation.shadows(&theme))
            .text_color(p.text)
            .font_family(theme.font_family)
            .text_size(px(theme.metrics.font_size_medium));
        el.style().refine(&self.style);
        el.children(self.children)
    }
}

#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]
pub enum CardVariant {
    #[default]
    Solid,
    Elevated,
    Outline,
    Ghost,
}

#[derive(IntoElement)]
pub struct Card {
    id: ElementId,
    variant: CardVariant,
    title: Option<SharedString>,
    description: Option<SharedString>,
    header_extra: Option<AnyElement>,
    footer: Option<AnyElement>,
    footer_divider: bool,
    selected: bool,
    disabled: bool,
    click: Option<Click>,
    style: StyleRefinement,
    children: Vec<AnyElement>,
}

impl Card {
    pub fn new(id: impl Into<ElementId>) -> Self {
        Self {
            id: id.into(),
            variant: CardVariant::Solid,
            title: None,
            description: None,
            header_extra: None,
            footer: None,
            footer_divider: true,
            selected: false,
            disabled: false,
            click: None,
            style: StyleRefinement::default(),
            children: Vec::new(),
        }
    }
    pub fn title(mut self, title: impl Into<SharedString>) -> Self {
        self.title = Some(title.into());
        self
    }
    pub fn description(mut self, description: impl Into<SharedString>) -> Self {
        self.description = Some(description.into());
        self
    }
    pub fn header_extra(mut self, element: impl IntoElement) -> Self {
        self.header_extra = Some(element.into_any_element());
        self
    }
    pub fn footer(mut self, element: impl IntoElement) -> Self {
        self.footer = Some(element.into_any_element());
        self
    }
    pub fn footer_divider(mut self, divider: bool) -> Self {
        self.footer_divider = divider;
        self
    }
    pub fn variant(mut self, variant: CardVariant) -> Self {
        self.variant = variant;
        self
    }
    pub fn selected(mut self, selected: bool) -> Self {
        self.selected = selected;
        self
    }
    pub fn disabled(mut self, disabled: bool) -> Self {
        self.disabled = disabled;
        self
    }
    pub fn on_click(mut self, f: impl Fn(&ClickEvent, &mut Window, &mut App) + 'static) -> Self {
        self.click = Some(Box::new(f));
        self
    }
}
impl Styled for Card {
    fn style(&mut self) -> &mut StyleRefinement {
        &mut self.style
    }
}
impl ParentElement for Card {
    fn extend(&mut self, children: impl IntoIterator<Item = AnyElement>) {
        self.children.extend(children);
    }
}

impl RenderOnce for Card {
    fn render(self, window: &mut Window, cx: &mut App) -> impl IntoElement {
        use CardVariant::*;
        let theme = Theme::current(window, cx);
        let (p, m, dark) = (theme.colors, theme.metrics, theme.dark);
        let base = if self.variant == Elevated {
            p.elevated
        } else {
            p.surface
        };
        let clear = matches!(self.variant, Outline | Ghost);
        let selected = if clear {
            p.fill_faint
        } else {
            mix(base, p.text, token::card_selected_mix(dark))
        };
        let hover = if clear {
            p.fill_faint
        } else {
            mix(base, p.text, token::card_hover_mix(dark))
        };
        let border = |weight| mix(p.surface, p.text, weight);
        let active = border(token::card_active_border_mix(dark));
        let (bg, edge) = match self.variant {
            _ if self.selected => (selected, active),
            Ghost => (rgba(0), rgba(0)),
            Outline => (rgba(0), border(token::card_outline_mix(dark))),
            _ => (base, border(token::card_border_mix(dark))),
        };
        let mut card = div()
            .id(self.id)
            .flex()
            .flex_col()
            .gap(px(m.spacing_medium))
            .min_w(px(token::CARD_MIN_WIDTH))
            .p(px(m.spacing_large) - theme.hairline)
            .rounded(px(m.radius_card))
            .font_family(theme.font_family)
            .text_size(px(m.font_size_medium))
            .line_height(px(m.font_size_medium + 5.))
            .text_color(p.text)
            .bg(bg)
            .border(theme.hairline)
            .border_color(edge);
        if let Some(title) = self.title.clone() {
            card = card.aria_label(title);
        }
        if self.disabled {
            card = card.opacity(m.disabled_opacity);
        }
        if let Some(f) = self.click.filter(|_| !self.disabled) {
            card = interactive(card, p.accent_border)
                .role(Role::Button)
                .on_click(f)
                .when(!self.selected, |el| {
                    el.hover(|s| s.bg(hover).border_color(active))
                        .active(|s| s.bg(hover).border_color(active))
                });
        } else {
            card = card.role(Role::Group);
        }
        if self.title.is_some() || self.description.is_some() || self.header_extra.is_some() {
            let labels = div()
                .flex()
                .flex_col()
                .flex_1()
                .min_w_0()
                .gap(px(token::CARD_HEADER_GAP))
                .when_some(self.title, |el, text| {
                    el.child(
                        div()
                            .font_weight(FontWeight::MEDIUM)
                            .text_size(px(m.font_size_base))
                            .text_color(if self.selected { p.accent_text } else { p.text })
                            .child(text),
                    )
                })
                .when_some(self.description, |el, text| {
                    el.child(
                        div()
                            .text_size(px(m.font_size_small))
                            .text_color(p.muted_text)
                            .child(text),
                    )
                });
            card = card.child(
                div()
                    .flex()
                    .items_center()
                    .gap(px(m.spacing_medium))
                    .child(labels)
                    .children(self.header_extra),
            );
        }
        card.style().refine(&self.style);
        card.children(self.children)
            .when_some(self.footer, |el, footer| {
                el.when(self.footer_divider, |el| {
                    el.child(div().w_full().h(theme.hairline).bg(p.hairline))
                })
                .child(footer)
            })
    }
}
