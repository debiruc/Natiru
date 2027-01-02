---
name: natiru-ui
description: >-
  Guides AI agents on integrating, composing, theming, and customizing Qt Quick
  interfaces built with the Natiru UI library (Natiru.Core, Natiru.Components,
  Natiru.Icons). Use whenever creating screens, dialogs, forms, tables, or
  custom styled controls with Natiru in Qt 6 QML / CMake projects.
---

# Natiru UI (Qt Quick)

Use this skill when building or customizing Qt 6 QML applications with `Natiru`.
For full component APIs and `Theme` tokens, load the progressive references on demand:
- [Component Reference](./references/components.md) — all 53 controls, enums, key properties, signals, methods, and delegate roles
- [Theming & Customization Reference](./references/theming.md) — `Theme` tokens, runtime overrides, presets, and subclassing patterns

## 1. CMake Integration

Use the URL and SHA-256 of the `natiru-qt-X.Y.Z.tar.gz` release asset. Add `SOURCE_SUBDIR qt` to `FetchContent_Declare` when fetching the full repository. The interface targets link both the backing libraries and the static QML plugins.

```cmake
include(FetchContent)
FetchContent_Declare(Natiru
    URL "${NATIRU_URL}"
    URL_HASH "SHA256=${NATIRU_SHA256}"
)
FetchContent_MakeAvailable(Natiru)

target_link_libraries(my_app PRIVATE
    Qt6::Quick
    Natiru::UI       # Natiru.Core + Natiru.Components (+ umbrella Natiru)
    Natiru::Icons    # optional Lucide icon font singleton
)
```

Useful CMake options (all default to safe consumer values; `NATIRU_BUILD_GALLERY` defaults `OFF` when consumed as a subproject):
- `NATIRU_EMBED_FONTS` (`ON`): embeds Latin Inter + JetBrains Mono fonts.
- `NATIRU_BUILD_ICONS` (`ON`): builds `Natiru::Icons` (`Lucide` singleton).
- `NATIRU_BUILD_GALLERY` (`OFF` when not top-level): builds the showcase gallery.

In `main.cpp`, set distance-field text rendering before loading QML so fractional Windows DPI scales stay crisp:

```cpp
QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);
```

## 2. QML Imports & Setup

Always start QML files with `pragma ComponentBehavior: Bound` and use unversioned Qt 6 imports:

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons
```

Mount a single `N.ToastHost` at the root of your `Window` to enable app-wide `N.Toasts.*` calls:

```qml
Window {
    width: 1020
    height: 730
    visible: true
    color: Theme.canvasColor

    // Page content...

    N.ToastHost {
        anchors.fill: parent
        position: N.ToastHost.BottomRight
    }
}
```

## 3. Core Rules & Idioms

- **Use strongly typed enums, never magic strings** for variants, sizes, tones, and placements (e.g., `variant: N.Button.Primary`, `size: N.Input.MD`, `tone: N.Badge.Success`, `position: N.ToastHost.TopRight`).
- **Use `Theme` tokens, never hardcoded hex colors** — read `Theme.canvasColor`, `Theme.surfaceColor`, `Theme.elevatedColor`, `Theme.textColor`, `Theme.mutedTextColor`, `Theme.hairline`, `Theme.accentColor`, `Theme.radiusCard`, `Theme.spacingMedium`, `Theme.durationFast`, etc.
- **Icons are decoupled**: pass `iconCode: Lucide.Search` (from `Natiru.Icons`) or `iconSource: "qrc:/..."` URL. Never assume business SVGs exist inside Natiru.
- **Never import or instantiate `internal/*` types** (`FieldChrome`, `FramePlate`, `SurfacePlate`, `SegmentedPlate`, `ShadowFrame`, `RoundedImage`, `MicroGlyph`, `SpinnerArc`, `TextCaret`, `CalendarPanel`, `TimeColumns`) — they are marked `QT_QML_INTERNAL_TYPE TRUE`.
- **Layout sizing**: inside `RowLayout` / `ColumnLayout`, size Natiru controls via `Layout.fillWidth`, `Layout.preferredWidth`, `Layout.alignment` rather than bare `width`/`height` or mixing `anchors` with `Layout.*`.
- **Scroll pairing**: combine `Flickable` (`interactive: false`) with `N.SmoothWheelHandler` and `N.ScrollRail` (bind `wheelHandler:` on `ScrollRail`) for smooth desktop wheel scrolling and auto-hiding rails.

## 4. Quick Composition Patterns

### Forms with linked labels
```qml
N.Label { text: qsTr("API Key"); required: true; target: apiInput }
N.Input {
    id: apiInput
    Layout.fillWidth: true
    password: true
    clearable: true
    placeholderText: qsTr("sk-...")
}
```

### Notifications (Sonner-style)
```qml
N.Toasts.success(qsTr("Saved"), qsTr("Settings applied"))
N.Toasts.error(qsTr("Connection dropped"), qsTr("Gateway unreachable"), {
    actionText: qsTr("Retry"),
    onAction: () => reconnect()
})
```

### Overlays (Tooltip, Menu, Popover, Modal, ConfirmDialog)
- **Tooltip**: nest `N.Tooltip { text: qsTr("Copy"); shortcut: "Ctrl+C" }` directly inside its target control (auto-attaches hover + focus).
- **Menu**: declare `N.MenuItem`, `N.MenuSection`, `N.MenuSeparator` children; trigger via `menu.openAt(button)` or `menu.popupAt(sourceItem, mouse.x, mouse.y)`.
- **Popover**: trigger via `popover.toggleAt(anchorButton)`.
- **Modal / ConfirmDialog**: declare anywhere in the window (mounts on `Overlay.overlay`), open via `modal.open()` or `confirmDialog.ask(title, message)`.

## 5. Theming & Subclassing Customization

1. **Global Theme & Presets**:
   - Mode & accent: `Theme.mode = Theme.Dark | Theme.Light | Theme.System`, `Theme.accent = "violet"`, or `Theme.setCustomAccent("#e86a33")`.
   - Style presets: `Theme.applyPreset("default" | "sharp" | "rounded" | "compact")`, reset via `Theme.resetTheme()`.
   - Runtime metric/motion overrides: assign `Theme.radiusCard = 4`, `Theme.spacingMedium = 8`, `Theme.fontSizeMedium = 13`, `Theme.durationFast = 100` (setting `0` is valid for sharp corners or instant motion).
2. **Tier-1 Light Override (1–3 lines, keeps focus ring, animations, group splicing)**:
   - Core controls expose writable visual properties with reactive defaults (`fillColor`, `borderColor`, `labelColor`/`textColor`, `radius`/`baseRadius`, `hPad`, `targetHeight`, `boxFill`, `trackFill`, etc.):
   ```qml
   N.Button {
       text: qsTr("Deploy")
       fillColor: pressed ? "#0369a1" : (hovered ? "#0284c7" : "#0ea5e9")
       labelColor: Theme.brightTextColor
       radius: 10
   }
   ```
3. **Tier-2 Skin Replacement (`background:` / `contentItem:`)**:
   - `Basic.Control`-backed controls (`Button`, `Toggle`, `Checkbox`, `Radio`, `Tab`, `Modal`, `Popover`) support replacing `background:` or `contentItem:` without instantiating default chrome; read standardized public state (`hovered`, `pressed`, `focused`, `visualFocus`, `interactive`, `invalid`).
4. **Tier-3 Deep Delegates (`optionDelegate`, `toastDelegate`, `cellTemplate`)**:
   - `Select` / `Combobox` accept `optionDelegate: Component { ... }` and `ToastHost` accepts `toastDelegate: Component { ... }`. Declare only the `required property` roles you need — unused roles are silently skipped with zero warnings. See [Component Reference](./references/components.md) for exact role names.

## 6. Verification Checklist

After modifying QML that uses Natiru:
1. Build and verify `all_qmllint` reports **0 warnings**.
2. Inspect visual output without stealing focus (`--no-activate --screenshot <path>` for RHI / ShaderEffect rendering, or `QT_QPA_PLATFORM=offscreen` when ShaderEffect fidelity is not needed).
