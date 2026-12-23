# Natiru

A cross-native-framework UI library targeting **Qt Quick (C++20 / QML)** — with a unified design-token pipeline designed for future **GPUI (Rust)** backends — featuring separate idiomatic native implementations and a single shared source of truth for visual tokens.

## Highlights

- **Single source of truth for tokens:** Dark/Light palettes, 6 built-in accents (+ custom accent), typography, radii, spacing, and motion durations generated deterministically from [`shared/tokens.json`](shared/tokens.json).
- **Zero bundled business SVGs:** Built-in micro-glyphs stay inline; optional [`Natiru.Icons`](qt/src/Natiru/Icons/) ships the Lucide icon font as a strongly typed `Lucide.*` enum singleton.
- **Native GPU rendering:** Zero `Canvas` usage across the library. Uses pixel-snapped `CurveRenderer` strokes (`FramePlate`), analytical SDF shaders (`ShadowFrame`, `RoundedImage`, `Skeleton`), and a glyph-masked `ShimmerText` effect — compatible with desktop RHI and WebGL 2 (WebAssembly).
- **Three-tier customization:** Live `Theme` token overrides & presets (`default`, `sharp`, `rounded`, `compact`), direct per-control visual property overrides (`fillColor`, `borderColor`, `radius`, etc.), full `background:`/`contentItem:` replacement, and `required property` delegates (`optionDelegate`, `toastDelegate`, `cellTemplate`).
- **IDE & static-check ready:** Declarative `QML_ELEMENT`/`QML_SINGLETON` registration, `pragma ComponentBehavior: Bound`, strong QML enums, and zero `qmllint` warnings.

## Repository Layout

```text
shared/                     tokens.json, deterministic generators, Latin Inter/JetBrains Mono fonts, optional Lucide font
qt/
  src/Natiru/
    Core/                   Natiru.Core  (Theme singleton)           -> Natiru::Core
    Components/             Natiru.Components (UI controls & shaders)-> Natiru::Components
    Icons/                  Natiru.Icons (optional Lucide singleton) -> Natiru::Icons
    CMakeLists.txt          Natiru umbrella module                   -> Natiru::UI
  gallery/                  Standalone desktop & WebAssembly showcase app
skills/natiru-ui/           Agent skill with component & theming references
tools/                      Desktop (build.bat) and WebAssembly (build_wasm.bat) build wrappers
```

## Components

| Category | Controls |
|---|---|
| **Actions** | `Button`, `ButtonGroup`, `ButtonGroupText`, `ButtonGroupSeparator` |
| **Forms & Inputs** | `Input`, `TextArea`, `Label`, `Select`, `Combobox`, `Checkbox`, `Radio`, `RadioGroup`, `Toggle`, `Slider`, `DatePicker`, `DateRangePicker` |
| **Layout & Navigation** | `Surface`, `Card`, `Divider`, `TabBar`, `Tab`, `Accordion`, `AccordionItem`, `Pagination`, `ScrollRail`, `SmoothWheelHandler` |
| **Data & Identity** | `Table`, `TableColumn`, `Avatar`, `AvatarGroup`, `Attachment`, `AttachmentGroup`, `Badge`, `Kbd`, `Icon` |
| **Overlays & Feedback** | `Modal`, `ConfirmDialog`, `Popover`, `Menu`, `MenuItem`, `MenuSection`, `MenuSeparator`, `Tooltip`, `ToastHost`, `Toast`, `Toasts`, `Progress`, `Spinner`, `Skeleton`, `ShimmerText` |

## Requirements

- CMake ≥ 3.21, Ninja (recommended), C++20 compiler
- Qt ≥ 6.8 (`Quick`, `QuickShapes`, `QmlIntegration`, `ShaderTools`; `Svg` additionally for WebAssembly gallery)
- Optional: Emscripten SDK + Qt `wasm_singlethread` kit for WebAssembly builds

## Quick Start

### 1. Link in CMake

Each module exposes an `INTERFACE` alias bundling both the static library and its QML plugin:

```cmake
add_subdirectory(path/to/Natiru)

target_link_libraries(my_app PRIVATE
    Qt6::Quick
    Natiru::UI       # Natiru.Core + Natiru.Components (+ umbrella Natiru)
    Natiru::Icons    # optional Lucide icon font singleton
)
```

CMake options:

| Option | Default | Description |
|---|---|---|
| `NATIRU_EMBED_FONTS` | `ON` | Embed Latin subsets of Inter & JetBrains Mono |
| `NATIRU_BUILD_ICONS` | `ON` | Build optional `Natiru::Icons` (`Lucide` singleton) |
| `NATIRU_BUILD_GALLERY` | `ON` (top-level only) | Build the `natiru_gallery` showcase app (`OFF` when consumed as a subproject) |

Set distance-field text rendering in `main.cpp` for consistent rendering on fractional Windows DPI scales:

```cpp
QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);
```

### 2. Use in QML

```qml
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

Window {
    width: 640
    height: 420
    visible: true
    color: Theme.canvasColor

    N.Card {
        anchors.centerIn: parent
        width: 360
        title: qsTr("Workspace")
        description: qsTr("Configure theme and trigger notifications")

        N.Input {
            Layout.fillWidth: true
            placeholderText: qsTr("Project name")
            leadingIconCode: Lucide.Folder
            clearable: true
        }

        footer: [
            N.Button {
                text: qsTr("Toggle Theme")
                variant: N.Button.Outline
                onClicked: Theme.toggleMode()
            },
            N.Button {
                text: qsTr("Deploy")
                iconCode: Lucide.Rocket
                variant: N.Button.Primary
                onClicked: N.Toasts.success(qsTr("Deployed"), qsTr("All checks passed"))
            }
        ]
    }

    N.ToastHost {
        position: N.ToastHost.BottomRight
    }
}
```

## Theming & Customization

```qml
// Global mode, accent, style presets, and live token overrides
Theme.mode = Theme.Dark             // Theme.System | Theme.Dark | Theme.Light
Theme.accent = "violet"             // crimson | violet | ash | cyan | emerald | amber
Theme.setCustomAccent("#e86a33")
Theme.applyPreset("sharp")          // default | sharp | rounded | compact
Theme.radiusCard = 6
Theme.resetTheme()
```

After editing [`shared/tokens.json`](shared/tokens.json), regenerate the C++ token tables:

```powershell
python shared/gen_tokens.py
```

Per-component customization works without fighting the library:
1. **Override visual properties** (`fillColor`, `borderColor`, `labelColor`, `radius`, etc.) while keeping focus rings, animations, and group splicing.
2. **Swap `background:` or `contentItem:`** on `Basic.Control`/`Basic.Popup`-backed controls using standardized public state (`hovered`, `pressed`, `focused`, `visualFocus`, `interactive`, `invalid`).
3. **Supply custom delegates** (`optionDelegate` on `Select`/`Combobox`, `toastDelegate` on `ToastHost`, `cellTemplate` on `TableColumn`) declaring only the `required property` roles you need.

## Building the Gallery

### Desktop (Windows / MSVC / Ninja)

```powershell
cmake -S . -B build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DCMAKE_PREFIX_PATH=<path-to-Qt6>
.\tools\build.bat build\debug
cmake --build build/debug --target all_qmllint
```

### WebAssembly (Single-Threaded)

```powershell
.\tools\build_wasm.bat
python -m http.server 8080 -d build\wasm\qt\gallery
```

Then open `http://localhost:8080/index.html`.

## AI Agent Skill

A ready-to-use agent skill describing Natiru's CMake integration, component catalog, and theming patterns is included under [`skills/natiru-ui/`](skills/natiru-ui/). Copy or install it into your AI tool's skill directory to give coding agents accurate Natiru API knowledge.

## License

- **Natiru source code:** [MIT License](LICENSE) — Copyright (c) 2026 NineYYY.
- **Bundled third-party assets (fonts & Lucide icons):** Permissive licenses (SIL OFL 1.1 / ISC / MIT); see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- **Qt runtime:** Consumers linking against Qt (and any redistributed binaries or WebAssembly builds) must comply with the license of the Qt version they use (LGPLv3, GPLv3 — including Qt for WebAssembly open-source builds — or Qt Commercial).
