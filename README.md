# Natiru

English | [简体中文](README.zh-CN.md)

Native UI component library for **Qt Quick** (with a shared design-token pipeline for future **GPUI** backends). Built on Qt 6, GPU shaders (zero `Canvas`), and live runtime theming.

## Requirements

- CMake ≥ 3.21, C++17+
- Qt ≥ 6.8 (`Quick`, `QuickShapes`, `QmlIntegration`, `ShaderTools`; `Svg` for WebAssembly gallery)

## Quick Start

Configure Qt after `project()` and before creating the application target. Merge these settings with any existing Qt setup.

```cmake
find_package(Qt6 6.8 REQUIRED COMPONENTS Quick QuickShapes)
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

For offline builds, replace the `FetchContent` block with `add_subdirectory(path/to/Natiru)` pointing to the extracted root containing `CMakeLists.txt`. Link the required modules after creating the app target.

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

## Components

- **Actions:** `Button`, `ButtonGroup`, `ButtonGroupText`, `ButtonGroupSeparator`
- **Inputs:** `Input`, `TextArea`, `Label`, `Select`, `Combobox`, `Checkbox`, `Radio`, `RadioGroup`, `Toggle`, `Slider`, `DatePicker`, `DateRangePicker`
- **Layout & Nav:** `Surface`, `Card`, `AnimatedGrid`, `Divider`, `TabBar`, `Tab`, `Accordion`, `AccordionItem`, `Pagination`, `Sidebar`, `SidebarHeader`, `SidebarContent`, `SidebarFooter`, `SidebarGroup`, `SidebarItem`, `SidebarTrigger`, `ScrollRail`, `SmoothWheelHandler`
- **Data:** `Table`, `TableColumn`, `Avatar`, `AvatarGroup`, `Attachment`, `AttachmentGroup`, `Badge`, `Kbd`, `Icon`
- **Overlays & Feedback:** `Modal`, `ConfirmDialog`, `Popover`, `Menu`, `MenuItem`, `MenuSection`, `MenuSeparator`, `Tooltip`, `ToastHost`, `Toast`, `Toasts`, `Progress`, `Spinner`, `Skeleton`, `ShimmerText`

## Theming & Customization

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

## Build Gallery

```powershell
# Desktop (MSVC / Ninja)
cmake -S . -B build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=<path-to-Qt6>
.\tools\build.bat build\debug

# WebAssembly (single-threaded)
.\tools\build_wasm.bat
python -m http.server 8080 -d build\wasm\qt\gallery
```

CMake options: `NATIRU_EMBED_FONTS=ON`, `NATIRU_BUILD_ICONS=ON`, `NATIRU_BUILD_GALLERY` (`OFF` when consumed as a subproject).

## AI Agent Skill

Install or copy [`skills/natiru-ui/`](skills/natiru-ui/) into your agent's skills directory for full component & theming references.

## License

- **Natiru source:** [MIT](LICENSE) — Copyright (c) 2026 NineYYY.
- **Bundled fonts & Lucide icons:** SIL OFL 1.1 / ISC / MIT — see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
- **Qt runtime:** governed by the license of the Qt version you link (LGPLv3, GPLv3 — including Qt for WebAssembly open-source builds — or Qt Commercial).
