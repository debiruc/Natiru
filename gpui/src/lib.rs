#![doc = include_str!("../README.md")]

pub mod components;
#[cfg(feature = "icons")]
pub mod icons;
pub mod theme;

pub use components::*;
#[cfg(feature = "icons")]
pub use icons::Lucide;
pub use theme::{Accent, Metrics, Mode, Palette, Preset, ResolvedTheme, Theme};

use gpui::{App, Window};

/// Call when constructing each window. Fonts are installed once per app
pub fn init(window: &mut Window, cx: &mut App) -> gpui::Result<()> {
    if !cx.has_global::<Theme>() {
        #[cfg(any(feature = "fonts", feature = "icons"))]
        cx.text_system().add_fonts(vec![
            #[cfg(feature = "fonts")]
            std::borrow::Cow::Borrowed(include_bytes!("../assets/fonts/Inter-Regular.ttf")),
            #[cfg(feature = "fonts")]
            std::borrow::Cow::Borrowed(include_bytes!("../assets/fonts/Inter-Medium.ttf")),
            #[cfg(feature = "fonts")]
            std::borrow::Cow::Borrowed(include_bytes!("../assets/fonts/JetBrainsMono-Regular.ttf")),
            #[cfg(feature = "icons")]
            std::borrow::Cow::Borrowed(include_bytes!("../assets/lucide/lucide.ttf")),
        ])?;
        cx.set_global(Theme::default());
    }
    window
        .observe_window_appearance(|window, cx| {
            if Theme::global(cx).mode == Mode::System {
                window.refresh();
            }
        })
        .detach();
    Ok(())
}
