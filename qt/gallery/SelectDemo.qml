pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    readonly property var providerOptions: [
        { value: "anthropic", label: "Anthropic Claude", description: "Messages API with prompt caching", iconCode: Lucide.Cpu },
        { value: "openai", label: "OpenAI Compatible", description: "Chat Completions & Responses wire", iconCode: Lucide.Sparkles },
        { value: "gemini", label: "Google Gemini", description: "Long context multimodal reasoning", iconCode: Lucide.Globe },
        { value: "ollama", label: "Local Ollama", description: "Offline models on localhost:11434", iconCode: Lucide.HardDrive },
        { value: "bedrock", label: "AWS Bedrock", description: "Enterprise IAM gateway (coming soon)", iconCode: Lucide.Cloud, disabled: true }
    ]

    readonly property var longLanguageList: [
        "English (US)", "简体中文", "繁體中文", "日本語", "한국어",
        "Deutsch", "Français", "Español", "Português", "Русский",
        "Italiano", "Nederlands", "Polski"
    ]

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Label + Control Linkage")
        description: qsTr("Click any label to focus or trigger its bound target; disabled targets dim their label automatically")

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Workspace Name")
                    required: true
                    target: workspaceInput
                }

                N.Input {
                    id: workspaceInput

                    Layout.fillWidth: true
                    placeholderText: qsTr("e.g. debiru-agent")
                    leadingIconCode: Lucide.Folder
                    clearable: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Model Provider")
                    required: true
                    target: providerSelect
                }

                N.Select {
                    id: providerSelect

                    objectName: "providerSelect"
                    Layout.fillWidth: true
                    model: root.providerOptions
                    currentValue: "anthropic"
                    clearable: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Locked Endpoint")
                    target: lockedInput
                }

                N.Input {
                    id: lockedInput

                    Layout.fillWidth: true
                    text: "https://api.internal"
                    mono: true
                    enabled: false
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Select — Variants, Sizes, States & Scrollable List")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.Select {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    variant: N.Select.Filled
                    size: N.Select.SM
                    placeholderText: qsTr("Small Filled (28px)")
                    model: ["Auto", "Bash", "PowerShell", "Zsh"]
                    currentIndex: 0
                }

                N.Select {
                    objectName: "languageSelect"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    variant: N.Select.Outline
                    size: N.Select.MD
                    placeholderText: qsTr("Medium Outline (34px)")
                    leadingIconCode: Lucide.Globe
                    model: root.longLanguageList
                    currentValue: "简体中文"
                    maxPopupHeight: 196
                }

                N.Select {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    variant: N.Select.Ghost
                    size: N.Select.LG
                    placeholderText: qsTr("Large Ghost (40px)")
                    model: ["Low Latency", "Balanced", "Deep Thinking"]
                    currentIndex: 1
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
                        text: qsTr("Region")
                        required: true
                        invalid: true
                        target: invalidSelect
                    }

                    N.Select {
                        id: invalidSelect

                        Layout.fillWidth: true
                        invalid: true
                        placeholderText: qsTr("Select a region...")
                        leadingIconCode: Lucide.MapPin
                        model: ["us-east-1", "eu-west-1", "ap-northeast-1"]
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Pill Selector")
                        target: pillSelect
                    }

                    N.Select {
                        id: pillSelect

                        Layout.fillWidth: true
                        pill: true
                        clearable: true
                        leadingIconCode: Lucide.Sparkles
                        model: ["Fast", "Standard", "Thorough"]
                        currentIndex: 1
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Disabled")
                        target: disabledSelect
                    }

                    N.Select {
                        id: disabledSelect

                        Layout.fillWidth: true
                        enabled: false
                        model: ["Read-only policy"]
                        currentIndex: 0
                    }
                }
            }
        }
    }
}
