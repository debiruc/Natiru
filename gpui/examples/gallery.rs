#![cfg_attr(
    all(target_os = "windows", not(debug_assertions)),
    windows_subsystem = "windows"
)]

use gpui::{
    App, Bounds, Context, Div, Entity, FocusHandle, Focusable, FontWeight, KeyBinding, Role,
    SharedString, Window, WindowBounds, WindowOptions, actions, div, prelude::*, px, rgb, size,
};
use natiru_gpui::{
    Accent, Badge, BadgeSize, BadgeTone, BadgeVariant, Button, ButtonVariant, Card, CardVariant,
    Checkbox, Divider, DividerOrientation, Elevation, Icon, Input, InputEvent, InputVariant, Kbd,
    KbdSize, Label, LabelSize, Lucide, Material, Mode, Preset, Progress, ProgressSize,
    ProgressTone, ProgressVariant, Radio, RadioGroup, RadioGroupOrientation, RadioLabelPosition,
    ResolvedTheme, ScrollArea, Size, Spinner, Surface, Theme, Toggle,
};
use std::{path::PathBuf, time::Duration};

#[path = "gallery/controls.rs"]
mod controls;
#[path = "gallery/display.rs"]
mod display;
#[path = "gallery/forms.rs"]
mod forms;
#[path = "gallery/overview.rs"]
mod overview;
#[path = "gallery/scroll.rs"]
mod scroll;
#[path = "gallery/typography.rs"]
mod typography;

actions!(gallery, [Tab, TabPrev]);

fn main() {
    let mut args = std::env::args_os().skip(1);
    let mut output = None;
    let mut page = Page::Overview;
    let mut mode = Mode::Dark;
    let mut preset = Preset::Default;
    let mut accent = Accent::default();
    while let Some(arg) = args.next() {
        match arg.to_str() {
            Some("--screenshot") => {
                output = Some(PathBuf::from(args.next().expect("expected a PNG path")))
            }
            Some("--page") => {
                let name = args.next().expect("expected a page name");
                page = Page::ALL
                    .into_iter()
                    .find(|p| p.label().eq_ignore_ascii_case(&name.to_string_lossy()))
                    .expect("unknown component");
            }
            Some("--light") => mode = Mode::Light,
            Some("--preset") => {
                let name = args.next().expect("expected a preset");
                preset = Preset::ALL
                    .into_iter()
                    .find(|p| p.as_str() == name)
                    .expect("unknown preset");
            }
            Some("--accent") => {
                let name = args.next().expect("expected an accent");
                accent = Accent::ALL
                    .into_iter()
                    .find(|a| a.as_str() == name)
                    .expect("unknown accent");
            }
            _ => panic!("unknown option {arg:?}"),
        }
    }
    gpui_platform::application().run(move |cx: &mut App| {
        let visible = output.is_none();
        cx.set_text_rendering_mode(gpui::TextRenderingMode::Grayscale);
        cx.bind_keys([
            KeyBinding::new("tab", Tab, Some("NatiruGallery")),
            KeyBinding::new("shift-tab", TabPrev, Some("NatiruGallery")),
        ]);
        cx.on_window_closed(|cx, _| cx.quit()).detach();
        let bounds = Bounds::centered(None, size(px(1060.), px(740.)), cx);
        let opening = cx.open_window(
            WindowOptions {
                window_bounds: Some(WindowBounds::Windowed(bounds)),
                window_min_size: Some(size(px(820.), px(570.))),
                focus: visible,
                show: visible,
                ..Default::default()
            },
            move |window, cx| {
                natiru_gpui::init(window, cx).expect("could not load Natiru fonts");
                window.set_window_title("Natiru · GPUI Gallery");
                Theme::update(cx, |theme| {
                    theme.mode = mode;
                    theme.set_accent(accent);
                    theme.apply_preset(preset);
                    theme.transition_duration = Some(0);
                });
                cx.global_mut::<Theme>().transition_duration = None;
                cx.new(|cx| Gallery::new(page, window, cx))
            },
        );
        cx.spawn(async move |cx| {
            let handle = opening.await.expect("could not open the GPUI window");
            if let Some(path) = output {
                let handle: gpui::AnyWindowHandle = handle.into();
                // Hidden Win32 windows start with a 1x1 swap chain until the first resize
                #[cfg(target_os = "windows")]
                {
                    handle
                        .update(cx, |_, window, _| window.resize(bounds.size))
                        .expect("could not resize the hidden window");
                    for _ in 0..60 {
                        cx.background_executor()
                            .timer(Duration::from_millis(16))
                            .await;
                        if handle
                            .update(cx, |_, w, _| w.viewport_size().width > px(100.))
                            .unwrap_or(false)
                        {
                            break;
                        }
                    }
                }
                cx.update(|cx| {
                    handle
                        .update(cx, |_, window, cx| {
                            window.refresh();
                            window.draw(cx).clear(cx);
                            let image = window
                                .render_to_image()
                                .expect("could not render the scene");
                            assert!(image.width() > 1 && image.height() > 1, "empty window");
                            image.save(&path).expect("could not save PNG");
                        })
                        .expect("window closed during screenshot");
                    cx.quit();
                });
            } else {
                cx.update(|cx| cx.activate(true));
            }
        })
        .detach();
    });
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Page {
    Overview,
    Button,
    Input,
    Checkbox,
    Toggle,
    Radio,
    RadioGroup,
    Label,
    Kbd,
    Progress,
    Divider,
    Scroll,
    Card,
    Surface,
    Badge,
    Icon,
    Spinner,
}
impl Page {
    const ALL: [Self; 17] = [
        Self::Overview,
        Self::Button,
        Self::Input,
        Self::Checkbox,
        Self::Toggle,
        Self::Radio,
        Self::RadioGroup,
        Self::Label,
        Self::Kbd,
        Self::Progress,
        Self::Divider,
        Self::Scroll,
        Self::Card,
        Self::Surface,
        Self::Badge,
        Self::Icon,
        Self::Spinner,
    ];
    fn label(self) -> &'static str {
        match self {
            Self::Overview => "Overview",
            Self::Button => "Button",
            Self::Input => "Input",
            Self::Checkbox => "Checkbox",
            Self::Toggle => "Toggle",
            Self::Radio => "Radio",
            Self::RadioGroup => "RadioGroup",
            Self::Label => "Label",
            Self::Kbd => "Kbd",
            Self::Progress => "Progress",
            Self::Divider => "Divider",
            Self::Scroll => "Scroll",
            Self::Card => "Card",
            Self::Surface => "Surface",
            Self::Badge => "Badge",
            Self::Icon => "Icon",
            Self::Spinner => "Spinner",
        }
    }
    fn icon(self) -> Lucide {
        match self {
            Self::Overview => Lucide::PanelsTopLeft,
            Self::Button => Lucide::MousePointerClick,
            Self::Input => Lucide::TextCursorInput,
            Self::Checkbox => Lucide::SquareCheck,
            Self::Toggle => Lucide::ToggleRight,
            Self::Radio => Lucide::CircleDot,
            Self::RadioGroup => Lucide::List,
            Self::Label => Lucide::Tag,
            Self::Kbd => Lucide::Keyboard,
            Self::Progress => Lucide::Gauge,
            Self::Divider => Lucide::SeparatorHorizontal,
            Self::Scroll => Lucide::MoveVertical,
            Self::Card => Lucide::SquareStack,
            Self::Surface => Lucide::Layers,
            Self::Badge => Lucide::CircleCheck,
            Self::Icon => Lucide::Shapes,
            Self::Spinner => Lucide::RefreshCcw,
        }
    }
}

struct Gallery {
    page: Page,
    focus: FocusHandle,
    name: Entity<Input>,
    custom: Entity<Input>,
    fields: Vec<Entity<Input>>,
    checks: [bool; 3],
    toggles: [bool; 3],
    radio: SharedString,
    radio_size: Size,
    radio_orientation: RadioGroupOrientation,
    progress: f32,
    progress_indeterminate: bool,
    busy: bool,
    saved: bool,
    favorite: bool,
    spinning: bool,
    selected_card: usize,
    current_icon: usize,
    clicks: u32,
    message: SharedString,
}

fn parse_accent(text: &str) -> Option<gpui::Rgba> {
    let text = text.trim();
    let digits = text.strip_prefix('#').unwrap_or(text);
    if digits.len() != 6 || !digits.bytes().all(|c| c.is_ascii_hexdigit()) {
        return None;
    }
    u32::from_str_radix(digits, 16).ok().map(rgb)
}

fn row(gap: f32) -> Div {
    div().flex().items_center().gap(px(gap))
}
fn column(gap: f32) -> Div {
    div().flex().flex_col().gap(px(gap))
}
fn label(text: impl Into<SharedString>, t: &ResolvedTheme) -> Div {
    div()
        .text_size(px(t.metrics.font_size_small))
        .line_height(px(t.metrics.font_size_small + 5.))
        .text_color(t.colors.muted_text)
        .child(text.into())
}
fn rule(t: &ResolvedTheme) -> Div {
    div()
        .w_full()
        .h(t.hairline)
        .flex_none()
        .bg(t.colors.hairline)
}

impl Gallery {
    fn new(page: Page, window: &mut Window, cx: &mut Context<Self>) -> Self {
        let name = cx.new(|cx| {
            Input::new(window, cx)
                .aria_label("Workspace name")
                .placeholder("Workspace name")
                .value("Studio North")
                .icon(Lucide::Folder)
                .clearable(true)
        });
        let custom = cx.new(|cx| {
            Input::new(window, cx)
                .size(Size::Sm)
                .mono(true)
                .aria_label("Custom accent in hexadecimal")
                .placeholder("#RRGGBB")
                .value("#377BD9")
        });
        cx.subscribe(&custom, |_, field, event, cx| {
            if *event != InputEvent::Changed {
                return;
            }
            let color = parse_accent(field.read(cx).text());
            field.update(cx, |input, cx| input.set_invalid(color.is_none(), cx));
            if let Some(color) = color {
                Theme::update(cx, |theme| theme.set_custom_accent(color, None));
            }
        })
        .detach();
        let fields = vec![
            cx.new(|cx| {
                Input::new(window, cx)
                    .variant(InputVariant::Outline)
                    .placeholder("Search in this workspace")
                    .size(Size::Sm)
                    .icon(Lucide::Search)
                    .clearable(true)
            }),
            cx.new(|cx| {
                Input::new(window, cx)
                    .variant(InputVariant::Ghost)
                    .placeholder("Write a short description")
                    .size(Size::Lg)
            }),
            cx.new(|cx| {
                Input::new(window, cx)
                    .value("missing-domain@")
                    .aria_label("Invalid email")
                    .icon(Lucide::Mail)
                    .invalid(true)
            }),
            cx.new(|cx| {
                Input::new(window, cx)
                    .value("src/components")
                    .aria_label("Read only path")
                    .read_only(true)
                    .mono(true)
                    .icon(Lucide::Lock)
            }),
            cx.new(|cx| {
                Input::new(window, cx)
                    .placeholder("Disabled field")
                    .disabled(true)
            }),
        ];
        cx.subscribe_in(&name, window, |s, field, event, window, cx| match event {
            InputEvent::Accepted => s.save(window, cx),
            InputEvent::Changed => {
                s.saved = false;
                let empty = field.read(cx).text().trim().is_empty();
                field.update(cx, |input, cx| input.set_invalid(empty, cx));
                cx.notify();
            }
            _ => {}
        })
        .detach();
        let focus = cx.focus_handle();
        window.focus(&focus, cx);
        Self {
            page,
            focus,
            name,
            custom,
            fields,
            checks: [true, false, true],
            toggles: [true, false, true],
            radio: "balanced".into(),
            radio_size: Size::Md,
            radio_orientation: RadioGroupOrientation::Vertical,
            progress: 0.62,
            progress_indeterminate: false,
            busy: false,
            saved: false,
            favorite: true,
            spinning: true,
            selected_card: 0,
            current_icon: 0,
            clicks: 0,
            message: "Ready".into(),
        }
    }

    fn save(&mut self, window: &mut Window, cx: &mut Context<Self>) {
        if self.busy || self.name.read(cx).text().trim().is_empty() {
            return;
        }
        self.busy = true;
        self.saved = false;
        self.message = "Saving preview…".into();
        self.name
            .update(cx, |input, cx| input.set_read_only(true, window, cx));
        cx.notify();
        cx.spawn_in(window, async move |this, cx| {
            cx.background_executor()
                .timer(Duration::from_millis(850))
                .await;
            let _ = this.update_in(cx, |s, window, cx| {
                s.busy = false;
                s.saved = true;
                s.message = "Preview saved".into();
                s.name
                    .update(cx, |input, cx| input.set_read_only(false, window, cx));
                cx.notify();
            });
        })
        .detach();
    }

    fn navigate(&mut self, page: Page, window: &mut Window, cx: &mut Context<Self>) {
        self.page = page;
        window.focus(&self.focus, cx);
        cx.notify();
    }

    fn sidebar(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let mut list = column(3.).px(px(m.spacing_medium));
        for (i, page) in Page::ALL.into_iter().enumerate() {
            if matches!(page, Page::Button | Page::Card | Page::Divider) {
                list = list.child(
                    label(
                        match page {
                            Page::Button => "CONTROLS",
                            Page::Divider => "TYPOGRAPHY & LAYOUT",
                            _ => "DISPLAY",
                        },
                        t,
                    )
                    .text_size(px(m.font_size_micro))
                    .mt(px(m.spacing_large))
                    .mb(px(m.spacing_xs))
                    .px(px(m.spacing_medium)),
                );
            }
            let active = page == self.page;
            list = list.child(
                row(m.spacing_medium)
                    .h(px(m.row_height))
                    .flex_none()
                    .id(("nav", i))
                    .role(Role::Button)
                    .aria_label(page.label())
                    .focusable()
                    .tab_stop(true)
                    .px(px(m.spacing_medium))
                    .rounded(px(m.radius_small))
                    .cursor_pointer()
                    .text_color(if active { p.accent_text } else { p.muted_text })
                    .when(active, |el| {
                        el.bg(p.accent_soft).font_weight(FontWeight::MEDIUM)
                    })
                    .when(!active, |el| {
                        el.hover(|s| s.bg(p.fill_hover).text_color(p.text))
                    })
                    .focus_visible(|s| s.bg(p.fill_pressed).text_color(p.text))
                    .on_click(cx.listener(move |s, _, window, cx| s.navigate(page, window, cx)))
                    .child(Icon::new(page.icon()).size(15.))
                    .child(page.label())
                    .debug_selector(|| format!("nav-{}", page.label())),
            );
        }
        column(0.)
            .w(px(196.))
            .h_full()
            .flex_none()
            .border_r(t.hairline)
            .border_color(p.hairline)
            .bg(p.surface)
            .child(
                row(m.spacing_medium)
                    .h(px(78.))
                    .flex_none()
                    .px(px(m.spacing_large))
                    .child(
                        row(0.)
                            .justify_center()
                            .size(px(32.))
                            .rounded(px(m.radius_medium))
                            .bg(p.accent)
                            .text_color(p.bright_text)
                            .text_size(px(m.font_size_title))
                            .font_weight(FontWeight::MEDIUM)
                            .child("N"),
                    )
                    .child(
                        column(1.)
                            .child(
                                div()
                                    .text_size(px(m.font_size_base + 1.))
                                    .font_weight(FontWeight::MEDIUM)
                                    .child("Natiru"),
                            )
                            .child(label("GPUI Gallery", t)),
                    ),
            )
            .child(
                ScrollArea::new("navigation")
                    .flex_1()
                    .auto_hide(true)
                    .child(list),
            )
            .child(rule(t))
            .child(
                row(m.spacing_small)
                    .px(px(m.spacing_large))
                    .h(px(52.))
                    .flex_none()
                    .child(Icon::new(Lucide::Layers).color(p.muted_text))
                    .child(label("GPUI 0.3", t))
                    .child(div().flex_1())
                    .child(Badge::new("Rust").size(BadgeSize::Sm).mono(true)),
            )
    }

    fn header(&self, t: &ResolvedTheme, cx: &mut Context<Self>) -> Div {
        let (p, m) = (t.colors, t.metrics);
        let theme = Theme::global(cx);
        let mut modes = row(m.spacing_xs);
        for (mode, name, icon) in [
            (Mode::System, "System", Lucide::Monitor),
            (Mode::Dark, "Dark", Lucide::Moon),
            (Mode::Light, "Light", Lucide::Sun),
        ] {
            let active = theme.mode == mode;
            modes = modes.child(
                Button::new(name)
                    .label(name)
                    .icon(icon)
                    .checked(active)
                    .variant(if active {
                        ButtonVariant::Primary
                    } else {
                        ButtonVariant::Outline
                    })
                    .on_click(move |_, _, cx| Theme::update(cx, |t| t.mode = mode)),
            );
        }
        let mut swatches = row(m.spacing_small).child(label("Accent", t).mr(px(m.spacing_xs)));
        for accent in Accent::ALL {
            let active = !theme.has_custom_accent() && theme.accent() == accent;
            let color = accent.palette(t.dark).accent;
            swatches = swatches.child(
                row(0.)
                    .id(accent.as_str())
                    .debug_selector(|| accent.as_str().to_string())
                    .size(px(23.))
                    .justify_center()
                    .rounded_full()
                    .bg(color)
                    .focusable()
                    .tab_stop(true)
                    .role(Role::Button)
                    .aria_label(accent.as_str())
                    .cursor_pointer()
                    .border_1()
                    .border_color(p.hairline)
                    .hover(|s| s.border_color(p.text))
                    .focus_visible(|s| s.border_color(p.text))
                    .on_click(move |_, _, cx| Theme::update(cx, |t| t.set_accent(accent)))
                    .when(active, |el| {
                        el.child(Icon::new(Lucide::Check).size(15.).color(p.bright_text))
                    }),
            );
        }
        swatches = swatches.child(
            Button::new("custom")
                .aria_label("Custom accent")
                .size(Size::Xs)
                .pill(true)
                .icon(Lucide::Palette)
                .variant(if theme.has_custom_accent() {
                    ButtonVariant::Primary
                } else {
                    ButtonVariant::Outline
                })
                .on_click(cx.listener(|s, _, window, cx| {
                    let color = parse_accent(s.custom.read(cx).text())
                        .unwrap_or_else(|| Theme::global(cx).palette(window.appearance()).accent);
                    Theme::update(cx, |t| t.set_custom_accent(color, None));
                    window.focus(&s.custom.read(cx).focus_handle(cx), cx);
                    s.custom
                        .update(cx, |input, cx| input.select_all(window, cx));
                })),
        );
        if theme.has_custom_accent() {
            swatches = swatches.child(div().w(px(96.)).child(self.custom.clone()));
        }
        let mut presets = row(m.spacing_xs).child(label("Style", t).mr(px(m.spacing_xs)));
        for (preset, name) in Preset::ALL
            .into_iter()
            .zip(["Default", "Sharp", "Rounded", "Compact"])
        {
            let active = theme.preset() == preset;
            presets = presets.child(
                Button::new(preset.as_str())
                    .label(name)
                    .size(Size::Xs)
                    .checked(active)
                    .variant(if active {
                        ButtonVariant::Primary
                    } else {
                        ButtonVariant::Ghost
                    })
                    .on_click(move |_, _, cx| Theme::update(cx, |t| t.apply_preset(preset))),
            );
        }
        column(m.spacing_large)
            .flex_none()
            .child(
                row(m.spacing_medium)
                    .justify_between()
                    .child(
                        row(m.spacing_medium)
                            .child(
                                div()
                                    .font_weight(FontWeight::MEDIUM)
                                    .text_size(px(m.font_size_hero - 3.))
                                    .line_height(px(m.font_size_hero + 6.))
                                    .child(self.page.label()),
                            )
                            .when(self.page == Page::Overview, |el| {
                                el.child(
                                    Badge::new(format!("{} components", Page::ALL.len() - 1))
                                        .size(BadgeSize::Sm),
                                )
                            }),
                    )
                    .child(modes),
            )
            .child(
                row(m.spacing_medium)
                    .justify_between()
                    .flex_wrap()
                    .child(swatches)
                    .child(presets),
            )
            .child(rule(t))
    }
}

impl Render for Gallery {
    fn render(&mut self, window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let t = Theme::current(window, cx);
        let (m, p) = (t.metrics, t.colors);
        let body = match self.page {
            Page::Overview => self.overview(&t, cx),
            Page::Button => self.buttons(&t, cx),
            Page::Input => self.inputs(&t, cx),
            Page::Checkbox | Page::Toggle => self.switches(&t, cx),
            Page::Radio | Page::RadioGroup => self.radios(&t, cx),
            Page::Label => self.labels(&t, cx),
            Page::Kbd => self.kbds(&t),
            Page::Progress => self.progress(&t, cx),
            Page::Divider => self.dividers(&t),
            Page::Scroll => self.scroll(&t),
            Page::Card => self.cards(&t, cx),
            Page::Surface => self.surfaces(&t),
            Page::Badge => self.badges(&t),
            Page::Icon => self.icons(&t, cx),
            Page::Spinner => self.spinners(&t, cx),
        };
        let theme = Theme::global(cx);
        let footer = row(m.spacing_medium)
            .justify_between()
            .flex_none()
            .pt(px(m.spacing_medium))
            .border_t(t.hairline)
            .border_color(p.hairline)
            .child(
                row(m.spacing_small)
                    .child(Icon::new(Lucide::Command).size(13.).color(p.muted_text))
                    .child(label("Tab to focus  ·  Enter or Space to activate", &t)),
            )
            .child(
                label(
                    format!(
                        "{}   /   {}   /   {}",
                        if t.dark { "Dark" } else { "Light" },
                        if theme.has_custom_accent() {
                            "custom"
                        } else {
                            theme.accent().as_str()
                        },
                        theme.preset().as_str()
                    ),
                    &t,
                )
                .font_family(t.mono_font_family.clone()),
            );
        div()
            .size_full()
            .flex()
            .key_context("NatiruGallery")
            .track_focus(&self.focus)
            .on_action(|_: &Tab, window, cx| window.focus_next(cx))
            .on_action(|_: &TabPrev, window, cx| window.focus_prev(cx))
            .bg(p.canvas)
            .font_family(t.font_family.clone())
            .text_size(px(m.font_size_medium))
            .line_height(px(m.font_size_medium + 5.))
            .text_color(p.text)
            .child(self.sidebar(&t, cx))
            .child(
                column(m.spacing_large)
                    .flex_1()
                    .min_w_0()
                    .h_full()
                    .px(px(m.spacing_xl))
                    .pt(px(m.spacing_xl))
                    .pb(px(m.spacing_large))
                    .child(self.header(&t, cx))
                    .child(
                        ScrollArea::new(("page", self.page as usize))
                            .flex_1()
                            .auto_hide(true)
                            .child(body),
                    )
                    .child(footer),
            )
    }
}

#[cfg(all(test, debug_assertions))]
#[gpui::test]
fn gallery_navigation_and_page_scroll_independently(cx: &mut gpui::TestAppContext) {
    let (view, cx) = cx.add_window_view(|window, cx| {
        natiru_gpui::init(window, cx).unwrap();
        cx.set_reduce_motion(true);
        Gallery::new(Page::Radio, window, cx)
    });
    cx.simulate_scale_factor_change(1.25);
    cx.simulate_resize(size(px(1060.), px(740.)));
    cx.run_until_parked();
    let scroll = |cx: &mut gpui::VisualTestContext, position| {
        cx.simulate_event(gpui::ScrollEvent {
            position,
            delta: gpui::ScrollDelta::Pixels(gpui::point(px(0.), px(-800.))),
            ..Default::default()
        });
    };
    let initial = cx.debug_bounds("size-Large").unwrap();
    let nav = cx.debug_bounds("nav-Radio").unwrap();
    scroll(cx, initial.center());
    assert!(cx.debug_bounds("size-Large").unwrap().top() < initial.top());
    assert_eq!(cx.debug_bounds("nav-Radio").unwrap(), nav);
    scroll(cx, nav.center());
    let end = cx.debug_bounds("nav-Spinner").unwrap();
    cx.simulate_click(end.center(), gpui::Modifiers::default());
    view.update(cx, |s, _| assert_eq!(s.page, Page::Spinner));
    assert_eq!(cx.debug_bounds("nav-Spinner").unwrap(), end);
    let back = cx.debug_bounds("nav-Radio").unwrap();
    cx.simulate_click(back.center(), gpui::Modifiers::default());
    assert_eq!(cx.debug_bounds("size-Large").unwrap(), initial);
}

#[cfg(all(test, debug_assertions))]
#[gpui::test]
fn gallery_navigation_and_save(cx: &mut gpui::TestAppContext) {
    let (view, cx) = cx.add_window_view(|window, cx| {
        natiru_gpui::init(window, cx).unwrap();
        cx.set_reduce_motion(true);
        Gallery::new(Page::Overview, window, cx)
    });
    cx.simulate_resize(size(px(1060.), px(900.)));
    cx.run_until_parked();
    let selectors = [
        "nav-Overview",
        "nav-Button",
        "nav-Input",
        "nav-Checkbox",
        "nav-Toggle",
        "nav-Radio",
        "nav-RadioGroup",
        "nav-Label",
        "nav-Kbd",
        "nav-Progress",
        "nav-Divider",
        "nav-Scroll",
        "nav-Card",
        "nav-Surface",
        "nav-Badge",
        "nav-Icon",
        "nav-Spinner",
    ];
    for (page, selector) in Page::ALL.into_iter().zip(selectors) {
        let item = cx.debug_bounds(selector).expect("missing navigation item");
        cx.simulate_click(item.center(), gpui::Modifiers::default());
        cx.run_until_parked();
        view.update(cx, |s, _| assert_eq!(s.page, page, "failed {selector}"));
        if page == Page::RadioGroup {
            let small = cx.debug_bounds("size-Small").unwrap();
            cx.simulate_click(
                gpui::point(small.left() + px(8.), small.center().y),
                gpui::Modifiers::default(),
            );
            cx.run_until_parked();
            view.update(cx, |s, _| {
                assert_eq!(s.radio_size, Size::Sm);
                assert_eq!(s.radio.as_ref(), "balanced");
            });
        }
        if page == Page::Button {
            for (selector, height) in [
                ("natiru-button-XS", 24.),
                ("natiru-button-SM", 28.),
                ("natiru-button-MD", 34.),
                ("natiru-button-LG", 40.),
            ] {
                assert_eq!(cx.debug_bounds(selector).unwrap().size.height, px(height));
            }
        }
    }
    for accent in Accent::ALL {
        let swatch = cx.debug_bounds(accent.as_str()).expect("missing accent");
        cx.simulate_click(swatch.center(), gpui::Modifiers::default());
        cx.update(|_, cx| assert_eq!(Theme::global(cx).accent(), accent));
    }
    let custom = cx.debug_bounds("natiru-button-custom").unwrap();
    cx.simulate_click(custom.center(), gpui::Modifiers::default());
    cx.simulate_keystrokes("1 2 a b 3 4");
    cx.update(|window, cx| assert_eq!(Theme::current(window, cx).colors.accent, rgb(0x12ab34)));
    cx.simulate_keystrokes("backspace");
    cx.update(|window, cx| assert_eq!(Theme::current(window, cx).colors.accent, rgb(0x12ab34)));
    view.update_in(cx, |s, window, cx| {
        s.navigate(Page::Overview, window, cx);
        s.name
            .update(cx, |field, cx| field.set_text("  ", window, cx));
        s.save(window, cx);
        assert!(!s.busy);
        s.name
            .update(cx, |field, cx| field.set_text("Project", window, cx));
        s.save(window, cx);
        assert!(s.busy);
    });
    cx.run_until_parked();
    cx.background_executor.advance_clock(Duration::from_secs(1));
    cx.run_until_parked();
    view.update(cx, |s, _| assert!(s.saved && !s.busy));
}
