//! Application-wide settings and the resolved palette for each window

#[rustfmt::skip]
mod generated;

pub use generated::{Accent, FONT_FAMILY, MONO_FONT_FAMILY, Metrics, Palette, Preset, component};
use gpui::{App, Global, Pixels, Rgba, SharedString, Window, WindowAppearance, px, rgba};
use std::time::{Duration, Instant};

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Mode {
    #[default]
    Dark,
    Light,
    System,
}

impl Mode {
    pub fn is_dark(self, appearance: WindowAppearance) -> bool {
        match self {
            Self::Dark => true,
            Self::Light => false,
            Self::System => matches!(
                appearance,
                WindowAppearance::Dark | WindowAppearance::VibrantDark
            ),
        }
    }
}

#[derive(Clone)]
struct Transition {
    from: [Palette; 2],
    start: Instant,
    duration: Duration,
}

#[derive(Clone)]
pub struct Theme {
    pub mode: Mode,
    pub metrics: Metrics,
    pub font_family: SharedString,
    pub mono_font_family: SharedString,
    /// Milliseconds. None follows the preset, zero switches immediately
    pub transition_duration: Option<u64>,
    accent: Accent,
    custom: Option<(Rgba, Option<Rgba>)>,
    preset: Preset,
    transition: Option<Transition>,
}

impl Global for Theme {}

impl Default for Theme {
    fn default() -> Self {
        Self {
            mode: Mode::default(),
            metrics: Preset::default().metrics(),
            font_family: FONT_FAMILY.into(),
            mono_font_family: MONO_FONT_FAMILY.into(),
            transition_duration: None,
            accent: Accent::default(),
            custom: None,
            preset: Preset::default(),
            transition: None,
        }
    }
}

/// A snapshot for one render pass. Metrics are expressed in logical pixels and milliseconds
#[derive(Clone)]
pub struct ResolvedTheme {
    pub dark: bool,
    pub colors: Palette,
    pub metrics: Metrics,
    pub font_family: SharedString,
    pub mono_font_family: SharedString,
    pub hairline: Pixels,
}

impl Theme {
    pub fn global(cx: &App) -> &Self {
        cx.global::<Self>()
    }

    pub fn current(window: &Window, cx: &App) -> ResolvedTheme {
        let theme = Self::global(cx);
        let appearance = window.appearance();
        let (colors, animating) = if cx.reduce_motion() {
            (theme.palette(appearance), false)
        } else {
            theme.frame(appearance, Instant::now())
        };
        if animating {
            window.request_animation_frame();
        }
        ResolvedTheme {
            colors,
            dark: theme.mode.is_dark(appearance),
            metrics: theme.metrics,
            font_family: theme.font_family.clone(),
            mono_font_family: theme.mono_font_family.clone(),
            hairline: px(1.0 / window.scale_factor().max(1.0)),
        }
    }

    /// Apply a single change to all windows, resuming an interrupted transition at its visible color
    pub fn update(cx: &mut App, change: impl FnOnce(&mut Self)) {
        let theme = cx.global_mut::<Self>();
        let now = Instant::now();
        let appearances = [WindowAppearance::Light, WindowAppearance::Dark];
        let from = appearances.map(|a| theme.frame(a, now).0);
        let before = (theme.mode, theme.accent, theme.custom);
        change(theme);
        let ms = theme
            .transition_duration
            .unwrap_or(theme.metrics.duration_normal);
        if ms == 0 {
            theme.transition = None;
        } else if before != (theme.mode, theme.accent, theme.custom) {
            theme.transition = Some(Transition {
                from,
                start: now,
                duration: Duration::from_millis(ms),
            });
        }
        cx.refresh_windows();
    }

    pub fn preset(&self) -> Preset {
        self.preset
    }

    pub fn apply_preset(&mut self, preset: Preset) {
        self.preset = preset;
        self.metrics = preset.metrics();
        self.font_family = FONT_FAMILY.into();
        self.mono_font_family = MONO_FONT_FAMILY.into();
        self.transition_duration = None;
    }

    pub fn accent(&self) -> Accent {
        self.accent
    }

    pub fn set_accent(&mut self, accent: Accent) {
        self.accent = accent;
        self.custom = None;
    }

    pub fn set_custom_accent(&mut self, primary: Rgba, aura: Option<Rgba>) {
        self.custom = Some((primary, aura));
    }

    pub fn has_custom_accent(&self) -> bool {
        self.custom.is_some()
    }

    pub fn clear_custom_accent(&mut self) {
        self.custom = None;
    }

    /// Returns the final palette, independent of any active transition
    pub fn palette(&self, appearance: WindowAppearance) -> Palette {
        let dark = self.mode.is_dark(appearance);
        let mut palette = self.accent.palette(dark);
        if let Some((primary, aura)) = self.custom {
            palette.customize(dark, primary, aura);
        }
        palette
    }

    fn frame(&self, appearance: WindowAppearance, now: Instant) -> (Palette, bool) {
        let to = self.palette(appearance);
        if let Some(anim) = &self.transition {
            let t = now.duration_since(anim.start).as_secs_f32() / anim.duration.as_secs_f32();
            if t < 1.0 {
                let from = anim.from[Mode::System.is_dark(appearance) as usize];
                return (from.interpolate(to, 1.0 - (1.0 - t).powi(3)), true);
            }
        }
        (to, false)
    }
}

impl Palette {
    fn customize(&mut self, dark: bool, primary: Rgba, aura: Option<Rgba>) {
        use generated::*;
        let [r, g, b, a] = [primary.r, primary.g, primary.b, primary.a]
            .map(|c| (c.clamp(0., 1.) * 255.).round() as u8);
        let mapped = |table: &[u8; 256]| {
            let alpha = if table[255] == 255 {
                table[a as usize]
            } else {
                255 - table[(255 - a) as usize]
            };
            rgba(u32::from_be_bytes([
                table[r as usize],
                table[g as usize],
                table[b as usize],
                alpha,
            ]))
        };
        let alpha = |v| rgba(u32::from_be_bytes([r, g, b, v]));
        self.accent = alpha(a);
        self.accent_hover = mapped(if dark { &HOVER_DARK } else { &HOVER_LIGHT });
        self.accent_pressed = mapped(&PRESSED);
        self.accent_text = if dark {
            mapped(&LIFT)
        } else {
            self.accent_pressed
        };
        self.accent_soft = alpha(if dark {
            SOFT_ALPHA_DARK
        } else {
            SOFT_ALPHA_LIGHT
        });
        self.accent_border = alpha(if dark {
            BORDER_ALPHA_DARK
        } else {
            BORDER_ALPHA_LIGHT
        });
        self.aura = aura.unwrap_or_else(|| mapped(&LIFT));
    }
}

pub(crate) fn mix(a: Rgba, b: Rgba, t: f32) -> Rgba {
    let channel = |x: f32, y: f32| x + (y - x) * t;
    Rgba {
        r: channel(a.r, b.r),
        g: channel(a.g, b.g),
        b: channel(a.b, b.b),
        a: channel(a.a, b.a),
    }
}
