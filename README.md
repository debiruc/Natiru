# Natiru

English | [简体中文](README.zh-CN.md)

Native UI components for **Qt Quick** and **GPUI**. Each backend renders its own controls and shares the color palette, typography, metrics, presets and optional assets.

## Choose a backend

| Backend | Getting started | Distribution |
| --- | --- | --- |
| Qt Quick | [CMake and QML](#qt-quick-start) | Qt-only source archive from [Releases](https://github.com/debiruc/Natiru/releases) |
| GPUI | [Rust integration and gallery](gpui/README.md) | Local Cargo dependency pointing to `gpui/` |

### GPUI preview

The GPUI gallery demonstrates `Button`, `Icon`, `Spinner`, `Badge`, `Surface`, `Card`, `Input`, `Checkbox`, `Toggle`, `Divider`, `Label`, `Kbd`, `Progress`, `Radio`, `RadioGroup` and `ScrollArea`. Run the example from the backend directory to select its Rust toolchain.

```sh
cd gpui
cargo run --locked --example gallery
```

### Qt requirements

- CMake ≥ 3.21, C++17+
- Qt ≥ 6.8 (`Quick`, `QtQuick.Shapes`, `QmlIntegration`, `ShaderTools`; `Svg` for WebAssembly gallery)

## Qt quick start

Configure Qt after `project()` and before creating the application target. Merge these settings with any existing Qt setup.

```cmake
find_package(Qt6 6.8 REQUIRED COMPONENTS Quick)
qt_standard_project_setup(REQUIRES 6.8)
set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")
```

Choose a `qt-vX.Y.Z` tag under [Releases](https://github.com/debiruc/Natiru/releases) and copy its `FetchContent` snippet. The template below takes the URL and SHA-256 from that release. Select `natiru-qt-X.Y.Z.tar.gz`. GitHub's automatic Source code archives include the entire repository.

```cmake
include(FetchContent)
FetchContent_Declare(Natiru
    URL "${NATIRU_URL}"
    URL_HASH "SHA256=${NATIRU_SHA256}"
)
FetchContent_MakeAvailable(Natiru)
```

The Qt release archive has its own top-level `CMakeLists.txt`. To fetch the full Git repository, add `SOURCE_SUBDIR qt` to `FetchContent_Declare`. For offline builds, set `NATIRU_URL` to the local Qt archive path. Link the required modules after creating the app target.

```cmake
target_link_libraries(my_app PRIVATE
    Qt6::Quick
    Natiru::UI       # Natiru.Core + Natiru.Components
    Natiru::Icons    # optional Lucide icon font singleton
)
```

```cpp
// main.cpp — keep text crisp on fractional DPI scales
QQuickWindow::setTextRenderType(QQuickWindow::QtTextRendering);
```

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
        width: 340
        title: qsTr("Workspace")

        N.Input {
            Layout.fillWidth: true
            placeholderText: qsTr("Project name")
            leadingIconCode: Lucide.Folder
            clearable: true
        }

        footer: [
            N.Button {
                text: qsTr("Theme")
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

    N.ToastHost { position: N.ToastHost.BottomRight }
}
```

## Qt components

- **Actions:** `Button`, `ButtonGroup`, `ButtonGroupText`, `ButtonGroupSeparator`
- **Inputs:** `Input`, `TextArea`, `Label`, `Select`, `Combobox`, `Checkbox`, `Radio`, `RadioGroup`, `Toggle`, `Slider`, `DatePicker`, `DateRangePicker`
- **Layout & Nav:** `Surface`, `Card`, `AnimatedGrid`, `Divider`, `TabBar`, `Tab`, `Accordion`, `AccordionItem`, `Pagination`, `Sidebar`, `SidebarHeader`, `SidebarContent`, `SidebarFooter`, `SidebarGroup`, `SidebarItem`, `SidebarTrigger`, `ScrollRail`, `SmoothWheelHandler`
- **Data:** `Table`, `TableColumn`, `Avatar`, `AvatarGroup`, `Attachment`, `AttachmentGroup`, `Badge`, `Kbd`, `Icon`
- **Overlays & Feedback:** `Modal`, `ConfirmDialog`, `Popover`, `Menu`, `MenuItem`, `MenuSection`, `MenuSeparator`, `Tooltip`, `ToastHost`, `Toast`, `Toasts`, `Progress`, `Spinner`, `Skeleton`, `ShimmerText`

## Qt theming & customization

```qml
Theme.mode = Theme.Dark             // System | Dark | Light
Theme.accent = "violet"             // crimson | violet | ash | cyan | emerald | amber
Theme.setCustomAccent("#e86a33")
Theme.applyPreset("sharp")          // default | sharp | rounded | compact
Theme.radiusCard = 6
Theme.resetTheme()
```

- **Per-control overrides:** override exposed visual properties (`fillColor`, `borderColor`, `radius`, etc.), swap `background:` / `contentItem:`, or supply `optionDelegate` / `toastDelegate` / `cellTemplate`.
- **Edit tokens:** modify [`shared/tokens.json`](shared/tokens.json) and run `python shared/gen_tokens.py`.

## Build the Qt gallery

```powershell
# Desktop (MSVC / Ninja)
cmake -S qt -B qt/build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=<path-to-Qt6>
.\tools\build.bat

# WebAssembly (single-threaded)
.\tools\build_wasm.bat
python -m http.server 8080 -d qt\build\wasm\gallery
```

CMake options: `NATIRU_EMBED_FONTS=ON`, `NATIRU_BUILD_ICONS=ON`, `NATIRU_BUILD_GALLERY` (`OFF` when consumed as a subproject).

## Shared design data

Edit [shared/tokens.json](shared/tokens.json) for palettes, presets and component metrics. From the repository root, regenerate the native sources and the self-contained Cargo assets, then verify both backends with Python 3.10 or newer.

```sh
python shared/gen_tokens.py
python shared/gen_icons.py
python shared/tests/test_shared.py
```

Generated component values are available as `Theme.components` in QML and `natiru_gpui::theme::component` in Rust. See [the design data guide](shared/README.md) for size order, color formats and asset ownership.

## AI Agent Skill

Install or copy [`skills/natiru-ui/`](skills/natiru-ui/) into your agent's skills directory for full component & theming references.

## License

- **Natiru source:** [MIT](LICENSE) — Copyright (c) 2026 NineYYY.
- **Bundled fonts & Lucide icons:** SIL OFL 1.1 / ISC / MIT — see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- **Qt runtime:** governed by the license of the Qt version you link (LGPLv3, GPLv3 — including Qt for WebAssembly open-source builds — or Qt Commercial).
