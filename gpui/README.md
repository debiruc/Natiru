# Natiru for GPUI

Native GPUI 0.3 controls with shared Natiru design tokens. The crate contains the generated Rust code, font assets and their licenses. Applications choose their own GPUI window backend.

## Try the gallery

Use a rustup installation and the native build tools required by GPUI. On Windows, install the MSVC C++ build tools and Windows SDK. Run these commands **inside this directory** so rustup uses the pinned toolchain.

```sh
cargo run --locked --example gallery
cargo test --locked --all-targets
```

The overview contains an in-memory form and a live palette. Use the sidebar for individual controls. Tab and Shift+Tab move focus. Enter and Space activate buttons, checkboxes and switches. Arrow keys move selection inside a radio group. Enter in the workspace field runs the same local demo as Save changes.

On Windows, save a frame without displaying a window using `cargo run --locked --example gallery -- --page button --light --accent violet --preset compact --screenshot button.png`.

On a Windows desktop with DirectWrite and D3D11, run `cargo test --locked --test dpi -- --ignored` to check rendered alignment in a hidden window. The test switches between 100%, 125%, 150%, 175% and 200% scaling, scrolls the controls and checks that adding Chinese text or emoji leaves the input baseline in place.

## Use a local checkout

Point the dependency at this directory. Adjust the relative path to match the application layout.

```toml
[dependencies]
gpui = "0.3"
natiru-gpui = { path = "../Natiru/gpui" }
```

Call `natiru_gpui::init(window, cx)?` once when constructing each window. The first call registers the bundled fonts. The application manages Tab bindings with `window.focus_next(cx)` and `window.focus_prev(cx)`. See [the complete application](examples/gallery.rs) for window setup, focus traversal and input subscriptions.

```rust
use gpui::{App, IntoElement};
use natiru_gpui::{Accent, Button, ButtonVariant, Mode, Preset, Theme};

fn theme_button() -> impl IntoElement {
    Button::new("theme")
        .label("Use violet")
        .variant(ButtonVariant::Primary)
        .on_click(|_, _, cx: &mut App| {
            Theme::update(cx, |theme| {
                theme.mode = Mode::System;
                theme.set_accent(Accent::Violet);
                theme.apply_preset(Preset::Rounded);
            });
        })
}
```

- Give interactive siblings distinct, stable IDs. Checkbox, Toggle and Radio are controlled. Store their checked state in the parent and update it from `on_change`. Give each RadioGroup option a distinct `value` and keep its ID stable when reordering. Tab enters the selected option or the first enabled option. Arrow keys skip disabled options and wrap around.
- Use `Label::new("Name").target(input.focus_handle(cx))` to focus an Input. To activate a Checkbox, Toggle or Radio, keep a `FocusHandle` in the parent and pass it to both `.track_focus(&handle)` on the control and `.target(handle.clone())` on the Label. Disabled controls ignore label clicks.
- Create each Input once using `cx.new(|cx| Input::new(window, cx).placeholder("Name"))`. Keep the entity in the parent, render a clone and subscribe to `InputEvent`. Input supports single-line text, selection, clipboard shortcuts, undo, redo and IME composition.
- Surface and Card implement GPUI's `ParentElement` and `Styled` traits. Add children and set layout or surface styles with the GPUI prelude.
- Use `Theme::current(window, cx)` during rendering for resolved colors, metrics and a one-device-pixel hairline. Use `Theme::update` for live changes. Applying a preset resets font, spacing, radius and motion overrides while retaining mode and accent.
- Default features are `fonts` (Latin Inter and JetBrains Mono) and `icons` (Lucide). Turn either off with `default-features = false` and enable the desired feature by name. With icons disabled, `Icon::glyph` accepts a character and an application-supplied font family. System fallback supplies CJK text.

## Scrolling

Open the Scroll page with `cargo run --locked --example gallery -- --page Scroll`. Drag the thumb or click the track to page through the list. Hold Shift while turning the wheel to scroll horizontally.

By default, nested areas pass further scrolling to their parent at either edge. Use `.chain_to_parent(false)` to keep the parent still when the list reaches an edge. Input on the other axis and scrolling over content that fits still pass through.

```rust
use gpui::{ScrollHandle, div, prelude::*, px};
use natiru_gpui::ScrollArea;

fn activity(handle: &ScrollHandle) -> impl IntoElement {
    ScrollArea::new("activity")
        .h(px(240.))
        .chain_to_parent(false)
        .auto_hide(true)
        .track_scroll(handle)
        .children((1..=30).map(|i| div().h(px(32.)).child(format!("Event {i}"))))
}
```

Give the area a bounded height. For a horizontal strip, use `.horizontal()` with a bounded width and `.flex_none()` on fixed-width children. The scrollbar overlays the content, so leave space at the right or bottom edge for interactive controls.

Wheel steps accumulate and ease toward the target. Pixel input moves immediately. Use `.smooth(false)` for immediate wheel steps. The system's reduced motion setting also disables easing. The optional GPUI handle exposes `offset()`, `max_offset()` and `bounds()`. After `set_offset()` or `scroll_to_bottom()`, notify the owning view to redraw.

## Licensing

Natiru is MIT licensed. See [Inter](assets/fonts/Inter-OFL.txt), [JetBrains Mono](assets/fonts/JetBrainsMono-OFL.txt) and [Lucide](assets/lucide/LICENSE) for the bundled asset licenses.
