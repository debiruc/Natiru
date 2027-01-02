# Natiru

[English](README.md) | 简体中文

面向 **Qt Quick** 和 **GPUI** 的原生 UI 组件库。两端各自实现控件，共享配色、字号、尺寸、样式预设和可选资源。

## 选择后端

| 后端 | 接入方式 | 获取方式 |
| --- | --- | --- |
| Qt Quick | [CMake 与 QML](#qt-快速上手) | 从 [Releases](https://github.com/debiruc/Natiru/releases) 下载独立的 Qt 源码包 |
| GPUI | [Rust 接入与示例](gpui/README.md) | Cargo 本地路径依赖，指向 `gpui/` |

### GPUI 预览

GPUI 画廊演示 `Button`、`Icon`、`Spinner`、`Badge`、`Surface`、`Card`、`Input`、`Checkbox`、`Toggle`、`Divider`、`Label`、`Kbd`、`Progress`、`Radio`、`RadioGroup` 和 `ScrollArea`。在子目录运行以下命令，rustup 会自动使用该目录指定的工具链。

```sh
cd gpui
cargo run --locked --example gallery
```

总览页可以切换主题、调整预设、输入工作区名称并预览状态。保存按钮只模拟加载和完成状态。左侧可进入各个组件的演示页。

### Qt 环境要求

- CMake ≥ 3.21，C++17+
- Qt ≥ 6.8（`Quick`、`QtQuick.Shapes`、`QmlIntegration`、`ShaderTools`；WebAssembly 预览额外需要 `Svg`）

## Qt 快速上手

在应用顶层的 `project()` 之后、创建应用目标之前配置 Qt。已有项目合并到现有设置中。

```cmake
find_package(Qt6 6.8 REQUIRED COMPONENTS Quick)
qt_standard_project_setup(REQUIRES 6.8)
set(QT_QML_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/qml")
```

从 [Qt 发布页](https://github.com/debiruc/Natiru/releases) 选择 `qt-vX.Y.Z` 版本，复制该版本的 `FetchContent` 片段。以下模板的两个变量分别使用发布页的源码包 URL 和 SHA-256 值。请选用 `natiru-qt-X.Y.Z.tar.gz`，GitHub 自动生成的 Source code 包含整个仓库。

```cmake
include(FetchContent)
FetchContent_Declare(Natiru
    URL "${NATIRU_URL}"
    URL_HASH "SHA256=${NATIRU_SHA256}"
)
FetchContent_MakeAvailable(Natiru)
```

Qt 发布包顶层自带 `CMakeLists.txt`。如果通过 Git 拉取整个仓库，在 `FetchContent_Declare` 中加上 `SOURCE_SUBDIR qt`。离线时可以把 `NATIRU_URL` 设为本地 Qt 压缩包的路径。创建应用目标后链接所需模块。

```cmake
target_link_libraries(my_app PRIVATE
    Qt6::Quick
    Natiru::UI       # Natiru.Core + Natiru.Components
    Natiru::Icons    # 可选 Lucide 图标字体单例
)
```

```cpp
// main.cpp — 保证分数 DPI 缩放下文字锐利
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
        title: qsTr("工作区")

        N.Input {
            Layout.fillWidth: true
            placeholderText: qsTr("项目名称")
            leadingIconCode: Lucide.Folder
            clearable: true
        }

        footer: [
            N.Button {
                text: qsTr("切换主题")
                variant: N.Button.Outline
                onClicked: Theme.toggleMode()
            },
            N.Button {
                text: qsTr("部署")
                iconCode: Lucide.Rocket
                variant: N.Button.Primary
                onClicked: N.Toasts.success(qsTr("已部署"), qsTr("所有检查已通过"))
            }
        ]
    }

    N.ToastHost { position: N.ToastHost.BottomRight }
}
```

## Qt 组件一览

- **操作：** `Button`、`ButtonGroup`、`ButtonGroupText`、`ButtonGroupSeparator`
- **表单与输入：** `Input`、`TextArea`、`Label`、`Select`、`Combobox`、`Checkbox`、`Radio`、`RadioGroup`、`Toggle`、`Slider`、`DatePicker`、`DateRangePicker`
- **布局与导航：** `Surface`、`Card`、`AnimatedGrid`、`Divider`、`TabBar`、`Tab`、`Accordion`、`AccordionItem`、`Pagination`、`Sidebar`、`SidebarHeader`、`SidebarContent`、`SidebarFooter`、`SidebarGroup`、`SidebarItem`、`SidebarTrigger`、`ScrollRail`、`SmoothWheelHandler`
- **数据展示：** `Table`、`TableColumn`、`Avatar`、`AvatarGroup`、`Attachment`、`AttachmentGroup`、`Badge`、`Kbd`、`Icon`
- **浮层与反馈：** `Modal`、`ConfirmDialog`、`Popover`、`Menu`、`MenuItem`、`MenuSection`、`MenuSeparator`、`Tooltip`、`ToastHost`、`Toast`、`Toasts`、`Progress`、`Spinner`、`Skeleton`、`ShimmerText`

## Qt 主题与自定义

```qml
Theme.mode = Theme.Dark             // System | Dark | Light
Theme.accent = "violet"             // crimson | violet | ash | cyan | emerald | amber
Theme.setCustomAccent("#e86a33")
Theme.applyPreset("sharp")          // default | sharp | rounded | compact
Theme.radiusCard = 6
Theme.resetTheme()
```

- **单组件定制：** 直接覆写公开视觉属性（`fillColor`、`borderColor`、`radius` 等）、替换 `background:` / `contentItem:`，或提供自定义 `optionDelegate` / `toastDelegate` / `cellTemplate`。
- **修改默认 Token：** 编辑 [`shared/tokens.json`](shared/tokens.json) 后执行 `python shared/gen_tokens.py`。

## 构建 Qt 画廊

```powershell
# 桌面端（MSVC / Ninja）
cmake -S qt -B qt/build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=<Qt6路径>
.\tools\build.bat

# WebAssembly（单线程）
.\tools\build_wasm.bat
python -m http.server 8080 -d qt\build\wasm\gallery
```

CMake 选项：`NATIRU_EMBED_FONTS=ON`、`NATIRU_BUILD_ICONS=ON`、`NATIRU_BUILD_GALLERY`（作为子项目引入时默认 `OFF`）。

## 共享设计数据

在 [shared/tokens.json](shared/tokens.json) 维护色板、预设和组件参数。使用 Python 3.10 或更高版本，在仓库根目录执行以下命令，即可同步两端源码与 Rust 包资源并检查一致性。

```sh
python shared/gen_tokens.py
python shared/gen_icons.py
python shared/tests/test_shared.py
```

QML 通过 `Theme.components` 读取组件参数，Rust 通过 `natiru_gpui::theme::component` 读取。尺寸顺序、颜色格式和资源维护方式参见[设计数据说明](shared/README.md)。

## AI Agent Skill

将 [`skills/natiru-ui/`](skills/natiru-ui/) 放入你的 AI 工具 skill 目录，即可让 AI 准确了解全部组件 API 与主题定制规范。

## 许可证

- **Natiru 源码：** [MIT](LICENSE) — Copyright (c) 2026 NineYYY。
- **内置字体与 Lucide 图标：** SIL OFL 1.1 / ISC / MIT — 详见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。
- **Qt 运行时：** 使用及分发构建产物时需遵守所链接 Qt 版本的协议（LGPLv3、GPLv3——含开源版 Qt for WebAssembly——或 Qt 商业授权）。
