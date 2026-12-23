pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool compactToolbar: false
    property bool saving: false

    spacing: Theme.spacingMedium

    Timer {
        id: saveTimer

        interval: 1800
        onTriggered: root.saving = false
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: variantsCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: variantsCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Variants")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    text: qsTr("Primary")
                    variant: N.Button.Primary
                }

                N.Button {
                    text: qsTr("Secondary")
                    variant: N.Button.Secondary
                }

                N.Button {
                    text: qsTr("Outline")
                    variant: N.Button.Outline
                }

                N.Button {
                    text: qsTr("Ghost")
                    variant: N.Button.Ghost
                }

                N.Button {
                    text: qsTr("Link")
                    variant: N.Button.Link
                }

                N.Button {
                    text: qsTr("Danger")
                    variant: N.Button.Danger
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: sizesCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: sizesCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Sizes & Shapes")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("XS")
                    variant: N.Button.Primary
                    size: N.Button.XS
                }

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("SM")
                    variant: N.Button.Primary
                    size: N.Button.SM
                }

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("MD")
                    variant: N.Button.Primary
                    size: N.Button.MD
                }

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("LG")
                    variant: N.Button.Primary
                    size: N.Button.LG
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 22
                }

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Pill")
                    iconCode: Lucide.Sparkles
                    variant: N.Button.Outline
                    size: N.Button.MD
                    pill: true
                }

                N.Button {
                    anchors.verticalCenter: parent.verticalCenter
                    iconCode: Lucide.Plus
                    variant: N.Button.Primary
                    size: N.Button.MD
                    pill: true
                    Accessible.name: qsTr("Add")
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: contentCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: contentCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Icons & Content Modes")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    text: qsTr("Save Changes")
                    variant: N.Button.Primary
                }

                N.Button {
                    text: qsTr("Create")
                    iconCode: Lucide.Plus
                    variant: N.Button.Secondary
                }

                N.Button {
                    text: qsTr("Continue")
                    trailingIconCode: Lucide.ArrowRight
                    variant: N.Button.Outline
                }

                N.Button {
                    text: qsTr("Export")
                    iconCode: Lucide.Download
                    trailingIconCode: Lucide.ChevronDown
                    variant: N.Button.Secondary
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Button {
                    iconCode: Lucide.Copy
                    variant: N.Button.Secondary
                    Accessible.name: qsTr("Copy")
                }

                N.Button {
                    iconCode: Lucide.Search
                    variant: N.Button.Outline
                    Accessible.name: qsTr("Search")
                }

                N.Button {
                    iconCode: Lucide.Settings
                    variant: N.Button.Ghost
                    Accessible.name: qsTr("Settings")
                }

                N.Button {
                    text: root.compactToolbar ? qsTr("Expand") : qsTr("Collapse")
                    iconCode: Lucide.PanelLeft
                    iconOnly: root.compactToolbar
                    variant: N.Button.Outline
                    onClicked: root.compactToolbar = !root.compactToolbar
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: statesCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: statesCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingMedium

                Text {
                    text: qsTr("States")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Text {
                    text: qsTr("Press Tab to inspect focus-visible rings")
                    color: Theme.faintTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    text: qsTr("Click to Save")
                    loadingText: qsTr("Saving...")
                    iconCode: Lucide.Save
                    variant: N.Button.Primary
                    loading: root.saving
                    onClicked: {
                        root.saving = true;
                        saveTimer.restart();
                    }
                }

                N.Button {
                    text: qsTr("Loading")
                    variant: N.Button.Secondary
                    loading: true
                }

                N.Button {
                    iconCode: Lucide.RefreshCw
                    variant: N.Button.Outline
                    loading: true
                    Accessible.name: qsTr("Refreshing")
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Button {
                    iconCode: Lucide.Bold
                    variant: N.Button.Secondary
                    checkable: true
                    checked: true
                    Accessible.name: qsTr("Bold")
                }

                N.Button {
                    iconCode: Lucide.Italic
                    variant: N.Button.Secondary
                    checkable: true
                    Accessible.name: qsTr("Italic")
                }

                N.Button {
                    text: qsTr("Pinned")
                    iconCode: Lucide.Pin
                    variant: N.Button.Outline
                    checkable: true
                    checked: true
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Button {
                    text: qsTr("Disabled")
                    iconCode: Lucide.Lock
                    variant: N.Button.Primary
                    enabled: false
                }

                N.Button {
                    text: qsTr("Disabled")
                    variant: N.Button.Outline
                    enabled: false
                }
            }
        }
    }
}
