pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property real temperature: 0.7
    property real topP: 0.9
    property bool streamTokens: true
    property string workspaceAlias: "debiru-core"
    property bool asyncLoading: false
    property string placementNote: qsTr("Bottom placement")

    property var tagOptions: [
        { value: "qml", label: "qml", group: "Frontend" },
        { value: "gpui", label: "gpui", group: "Frontend" },
        { value: "design-system", label: "design-system", group: "Frontend" },
        { value: "cpp20", label: "cpp20", group: "Native" },
        { value: "rust", label: "rust", group: "Native" },
        { value: "sqlite", label: "sqlite", group: "Backend" }
    ]

    readonly property var modelCatalog: [
        { value: "claude-sonnet-4", label: "Claude Sonnet 4", description: "Balanced coding & agent reasoning", group: "Anthropic", keywords: ["coding", "sonnet", "fast"], iconCode: Lucide.Sparkles },
        { value: "claude-opus-4", label: "Claude Opus 4", description: "Deep multi-step architectural planning", group: "Anthropic", keywords: ["opus", "reasoning", "deep"], iconCode: Lucide.Cpu },
        { value: "claude-haiku-3.5", label: "Claude 3.5 Haiku", description: "Sub-second classification & edits", group: "Anthropic", keywords: ["haiku", "cheap", "quick"], iconCode: Lucide.Zap },
        { value: "gpt-4.1", label: "GPT-4.1", description: "Long-context instruction following", group: "OpenAI", keywords: ["openai", "coding"], iconCode: Lucide.Bot },
        { value: "o3", label: "o3", description: "Deliberative reasoning & math", group: "OpenAI", keywords: ["reasoning", "think"], iconCode: Lucide.Compass },
        { value: "gemini-2.5-pro", label: "Gemini 2.5 Pro", description: "1M context multimodal reasoning", group: "Google", keywords: ["google", "multimodal", "long"], iconCode: Lucide.Globe },
        { value: "gemini-2.5-flash", label: "Gemini 2.5 Flash", description: "High-throughput low-latency synthesis", group: "Google", keywords: ["fast", "flash"], iconCode: Lucide.Zap },
        { value: "qwen2.5-coder", label: "Qwen 2.5 Coder 32B", description: "Local Ollama localhost:11434", group: "Local", keywords: ["offline", "ollama"], iconCode: Lucide.Terminal },
        { value: "deepseek-r1", label: "DeepSeek R1 Distill", description: "Local reasoning checkpoint", group: "Local", keywords: ["offline", "reasoning"], iconCode: Lucide.Database },
        { value: "enterprise-private", label: "Private VPC Gateway", description: "Requires organization SSO token", group: "Enterprise", iconCode: Lucide.Lock, disabled: true }
    ]

    readonly property var toolCapabilities: [
        { value: "read_file", label: "read_file", description: "Inspect files & line ranges", group: "Workspace", iconCode: Lucide.BookOpen },
        { value: "search_text", label: "search_text", description: "Regex search across repository", group: "Workspace", iconCode: Lucide.Search },
        { value: "write_file", label: "write_file", description: "Create or patch source files", group: "Workspace", iconCode: Lucide.Code },
        { value: "run_command", label: "run_command", description: "Execute shell build & test tasks", group: "Execution", iconCode: Lucide.Terminal },
        { value: "manage_process", label: "manage_process", description: "Monitor background daemons", group: "Execution", iconCode: Lucide.Layers },
        { value: "web_search", label: "web_search", description: "Query live documentation", group: "Network", iconCode: Lucide.Globe }
    ]

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Popover — Anchored Interactive Surfaces")
        description: qsTr("Click-triggered floating panels for forms, sliders, quick profiles, and 4-side viewport-aware placement")

        headerExtra: [
            N.Badge {
                text: qsTr("T %1 · P %2").arg(root.temperature.toFixed(1)).arg(root.topP.toFixed(2))
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            N.Button {
                id: paramsBtn

                text: qsTr("Model Parameters")
                iconCode: Lucide.SlidersHorizontal
                variant: paramsPopover.popoverOpen ? N.Button.Primary : N.Button.Secondary
                onClicked: paramsPopover.toggleAt(paramsBtn)
            }

            N.Button {
                id: profileBtn

                text: qsTr("Workspace")
                iconCode: Lucide.Folder
                variant: N.Button.Outline
                onClicked: profilePopover.toggleAt(profileBtn)
            }

            Item {
                Layout.fillWidth: true
            }

            Row {
                spacing: Theme.spacingXS

                N.Button {
                    id: topBtn

                    text: qsTr("Top")
                    size: N.Button.SM
                    variant: N.Button.Ghost
                    onClicked: {
                        root.placementNote = qsTr("Anchored above trigger (auto-flips near window edge)");
                        placementPopover.toggleAt(topBtn, N.Popover.Top, N.Popover.Center);
                    }
                }

                N.Button {
                    id: bottomBtn

                    text: qsTr("Bottom")
                    size: N.Button.SM
                    variant: N.Button.Ghost
                    onClicked: {
                        root.placementNote = qsTr("Anchored below trigger with center alignment");
                        placementPopover.toggleAt(bottomBtn, N.Popover.Bottom, N.Popover.Center);
                    }
                }

                N.Button {
                    id: leftBtn

                    text: qsTr("Left")
                    size: N.Button.SM
                    variant: N.Button.Ghost
                    onClicked: {
                        root.placementNote = qsTr("Anchored on the left edge of the trigger");
                        placementPopover.toggleAt(leftBtn, N.Popover.Left, N.Popover.Center);
                    }
                }

                N.Button {
                    id: rightBtn

                    text: qsTr("End Align")
                    size: N.Button.SM
                    variant: N.Button.Outline
                    onClicked: {
                        root.placementNote = qsTr("Right edge aligned flush with the trigger control");
                        placementPopover.toggleAt(rightBtn, N.Popover.Bottom, N.Popover.End);
                    }
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Combobox — Searchable Grouped Single & Creatable Multi-Select")
        description: qsTr("Multi-token filtering across label, description, group, and keywords; type while focused to open immediately")

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Active Model")
                    required: true
                    target: modelCombobox
                }

                N.Combobox {
                    id: modelCombobox

                    objectName: "modelCombobox"
                    Layout.fillWidth: true
                    model: root.modelCatalog
                    currentValue: "claude-sonnet-4"
                    placeholderText: qsTr("Choose a model...")
                    searchPlaceholderText: qsTr("Filter by name, provider, or keyword...")
                    clearable: true
                    maxPopupHeight: 276
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Session Tags (Creatable)")
                    target: createCombobox
                }

                N.Combobox {
                    id: createCombobox

                    objectName: "createCombobox"
                    Layout.fillWidth: true
                    multiple: true
                    creatable: true
                    clearable: true
                    model: root.tagOptions
                    selectedValues: ["qml", "gpui"]
                    placeholderText: qsTr("Select or create tags...")
                    searchPlaceholderText: qsTr("Search or type new tag...")
                    leadingIconCode: Lucide.Tag
                    onCreated: text => {
                        const slug = text.toLowerCase().replace(/\s+/g, "-");
                        root.tagOptions = root.tagOptions.concat([{ value: slug, label: text, group: "Custom" }]);
                        createCombobox.toggleValue(slug);
                        N.Toasts.success(qsTr("Tag created"), qsTr("Added \"%1\" to session tags").arg(text));
                    }
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Combobox — Multi-Select Chips, Variants, States & Loading")

        headerExtra: [
            Row {
                spacing: Theme.spacingSmall

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Loading")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    checked: root.asyncLoading
                    size: N.Toggle.SM
                    onToggled: root.asyncLoading = checked
                }
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Enabled Agent Tools (Max 4, overflow chip after 2)")
                    target: multiCombobox
                }

                N.Combobox {
                    id: multiCombobox

                    objectName: "multiCombobox"
                    Layout.fillWidth: true
                    variant: N.Combobox.Outline
                    multiple: true
                    clearable: true
                    maxVisibleTags: 2
                    maxSelections: 4
                    maxPopupHeight: 312
                    loading: root.asyncLoading
                    leadingIconCode: Lucide.Wrench
                    model: root.toolCapabilities
                    selectedValues: ["read_file", "search_text", "run_command"]
                    placeholderText: qsTr("Grant workspace tools...")
                    searchPlaceholderText: qsTr("Filter tools...")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Small Pill")
                        target: smPillCombo
                    }

                    N.Combobox {
                        id: smPillCombo

                        Layout.fillWidth: true
                        size: N.Combobox.SM
                        pill: true
                        model: ["Auto", "Balanced", "Fast", "Deep Think"]
                        currentIndex: 1
                        minPopupWidth: 200
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Validation Error")
                        required: true
                        invalid: true
                        target: invalidCombo
                    }

                    N.Combobox {
                        id: invalidCombo

                        Layout.fillWidth: true
                        variant: N.Combobox.Outline
                        invalid: true
                        model: root.modelCatalog
                        placeholderText: qsTr("Select required fallback...")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Disabled")
                        target: disabledCombo
                    }

                    N.Combobox {
                        id: disabledCombo

                        Layout.fillWidth: true
                        enabled: false
                        model: ["Locked policy"]
                        currentIndex: 0
                    }
                }
            }
        }
    }

    N.Popover {
        id: paramsPopover

        objectName: "paramsPopover"
        anchorTarget: paramsBtn
        preferredWidth: 316
        title: qsTr("Sampling Parameters")
        description: qsTr("Tune model creativity and response streaming")
        closable: true
        showHeaderDivider: true

        headerExtra: [
            N.Badge {
                text: qsTr("Live")
                tone: N.Badge.Accent
                size: N.Badge.SM
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: qsTr("Temperature")
                    color: Theme.textColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.temperature.toFixed(1)
                    color: Theme.mutedTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            N.Slider {
                Layout.fillWidth: true
                from: 0.0
                to: 2.0
                stepSize: 0.1
                value: root.temperature
                size: N.Slider.SM
                onMoved: v => root.temperature = Math.round(v * 10) / 10
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: qsTr("Top-P Nucleus")
                    color: Theme.textColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.topP.toFixed(2)
                    color: Theme.mutedTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            N.Slider {
                Layout.fillWidth: true
                from: 0.1
                to: 1.0
                stepSize: 0.05
                value: root.topP
                size: N.Slider.SM
                onMoved: v => root.topP = Math.round(v * 20) / 20
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2

            Text {
                Layout.fillWidth: true
                text: qsTr("Stream response tokens")
                color: Theme.textColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
            }

            N.Toggle {
                checked: root.streamTokens
                size: N.Toggle.SM
                onToggled: root.streamTokens = checked
            }
        }

        footer: [
            N.Button {
                text: qsTr("Reset")
                size: N.Button.SM
                variant: N.Button.Ghost
                onClicked: {
                    root.temperature = 0.7;
                    root.topP = 0.9;
                    root.streamTokens = true;
                }
            },
            Item { Layout.fillWidth: true },
            N.Button {
                text: qsTr("Done")
                size: N.Button.SM
                variant: N.Button.Primary
                onClicked: paramsPopover.dismiss()
            }
        ]
    }

    N.Popover {
        id: profilePopover

        objectName: "profilePopover"
        anchorTarget: profileBtn
        preferredWidth: 276
        title: qsTr("Workspace Identity")
        description: qsTr("Quickly rename the active local project")

        N.Input {
            Layout.fillWidth: true
            size: N.Input.SM
            leadingIconCode: Lucide.Folder
            text: root.workspaceAlias
            onTextEdited: t => root.workspaceAlias = t
        }

        RowLayout {
            Layout.fillWidth: true

            N.Badge {
                text: qsTr("Git clean")
                tone: N.Badge.Success
                size: N.Badge.SM
                dot: true
            }

            Item { Layout.fillWidth: true }

            Text {
                text: qsTr("SQLite WAL")
                color: Theme.faintTextColor
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeMicro
            }
        }
    }

    N.Popover {
        id: placementPopover

        preferredWidth: 248
        title: qsTr("Popover Placement")

        Text {
            Layout.fillWidth: true
            text: root.placementNote
            color: Theme.mutedTextColor
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            renderType: Text.QtRendering
        }
    }
}
