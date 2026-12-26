pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    spacing: Theme.spacingMedium

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: horizCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: horizCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Horizontal Variants — Segmented, Line & Ghost")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingLarge

                N.TabBar {
                    variant: N.TabBar.Segmented
                    currentValue: "overview"

                    N.Tab { value: "overview"; text: qsTr("Overview"); iconCode: Lucide.LayoutGrid }
                    N.Tab { value: "activity"; text: qsTr("Activity"); iconCode: Lucide.Activity; badge: "4" }
                    N.Tab { value: "settings"; text: qsTr("Settings"); iconCode: Lucide.Settings }
                    N.Tab { value: "audit"; text: qsTr("Audit"); enabled: false }
                }

                Item {
                    Layout.fillWidth: true
                }

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    accentIndicator: true
                    currentIndex: 0

                    N.Tab { iconCode: Lucide.AlignLeft; Accessible.name: qsTr("Align left") }
                    N.Tab { iconCode: Lucide.AlignCenter; Accessible.name: qsTr("Align center") }
                    N.Tab { iconCode: Lucide.AlignRight; Accessible.name: qsTr("Align right") }
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingXL

                N.TabBar {
                    Layout.fillWidth: true
                    variant: N.TabBar.Line
                    showLineRail: true
                    currentIndex: 0

                    N.Tab { text: qsTr("Messages"); iconCode: Lucide.MessageSquare; badge: "12" }
                    N.Tab { text: qsTr("Tools"); iconCode: Lucide.Wrench }
                    N.Tab { text: qsTr("Files"); iconCode: Lucide.FolderOpen }
                    N.Tab { text: qsTr("Logs"); iconCode: Lucide.Terminal }
                }

                N.TabBar {
                    variant: N.TabBar.Ghost
                    size: N.TabBar.SM
                    currentIndex: 1

                    N.Tab { text: qsTr("Day") }
                    N.Tab { text: qsTr("Week") }
                    N.Tab { text: qsTr("Month") }
                }
            }

            N.TabBar {
                width: parent.width
                variant: N.TabBar.Segmented
                size: N.TabBar.MD
                equalWidth: true
                currentIndex: 1

                N.Tab { text: qsTr("OpenAI Compatible"); iconCode: Lucide.Sparkles }
                N.Tab { text: qsTr("Anthropic"); iconCode: Lucide.Cpu }
                N.Tab { text: qsTr("Local Ollama"); iconCode: Lucide.HardDrive }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: vertCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: vertCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            RowLayout {
                width: parent.width

                Text {
                    text: qsTr("Vertical Orientation — Segmented, Line (Leading / Trailing) & Ghost")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: qsTr("Active: ") + String(settingsTabs.currentValue)
                    color: Theme.accentTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingLarge

                N.TabBar {
                    id: settingsTabs

                    Layout.preferredWidth: 184
                    Layout.alignment: Qt.AlignTop
                    orientation: Qt.Vertical
                    variant: N.TabBar.Line
                    showLineRail: true
                    indicatorSide: N.TabBar.Leading
                    size: N.TabBar.MD
                    currentValue: "general"

                    N.Tab { value: "general"; text: qsTr("General"); iconCode: Lucide.SlidersHorizontal }
                    N.Tab { value: "models"; text: qsTr("Models"); iconCode: Lucide.Cpu; badge: "3" }
                    N.Tab { value: "approval"; text: qsTr("Approvals"); iconCode: Lucide.ShieldCheck }
                    N.Tab { value: "shortcuts"; text: qsTr("Shortcuts"); iconCode: Lucide.Keyboard; enabled: false }
                }

                N.Surface {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: Math.max(settingsTabs.implicitHeight, 144)
                    material: N.Surface.Solid
                    radius: Theme.radiusMedium
                    padding: Theme.spacingLarge
                    fillColor: Theme.fillFaint
                    clipContent: true

                    StackLayout {
                        anchors.fill: parent
                        currentIndex: settingsTabs.currentIndex

                        Column {
                            spacing: Theme.spacingSmall

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("General Preferences")
                                color: Theme.textColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeBase
                                font.weight: Font.Medium
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("Vertical TabBar pairs directly with StackLayout via currentIndex or currentValue, with Up/Down arrow navigation.")
                                color: Theme.mutedTextColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }

                        Column {
                            spacing: Theme.spacingSmall

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("Model Providers (3 configured)")
                                color: Theme.textColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeBase
                                font.weight: Font.Medium
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("Badges right-align automatically in vertical orientation so labels stay cleanly aligned along the left edge.")
                                color: Theme.mutedTextColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }

                        Column {
                            spacing: Theme.spacingSmall

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("Tool Approval Rules")
                                color: Theme.textColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeBase
                                font.weight: Font.Medium
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: qsTr("Disabled tabs are automatically skipped when navigating with Up/Down, Home, or End keys.")
                                color: Theme.mutedTextColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }
                }

                N.TabBar {
                    Layout.preferredWidth: 152
                    Layout.alignment: Qt.AlignTop
                    orientation: Qt.Vertical
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    currentIndex: 1

                    N.Tab { text: qsTr("Preview"); iconCode: Lucide.Eye }
                    N.Tab { text: qsTr("Inspector"); iconCode: Lucide.Layers; badge: "2" }
                    N.Tab { text: qsTr("Console"); iconCode: Lucide.Terminal }
                }

                N.TabBar {
                    Layout.preferredWidth: 148
                    Layout.alignment: Qt.AlignTop
                    orientation: Qt.Vertical
                    variant: N.TabBar.Ghost
                    size: N.TabBar.SM
                    currentIndex: 0

                    N.Tab { text: qsTr("Workspace"); iconCode: Lucide.Folder }
                    N.Tab { text: qsTr("Search"); iconCode: Lucide.Search }
                    N.Tab { text: qsTr("Branches"); iconCode: Lucide.GitBranch; badge: "5" }
                }
            }
        }
    }
}
