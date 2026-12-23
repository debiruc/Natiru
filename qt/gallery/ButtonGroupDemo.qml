pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool showFirstAction: true

    spacing: Theme.spacingMedium

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: basicCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: basicCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingMedium

                Text {
                    text: qsTr("Outline, Pill & Mixed Variants")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Text {
                    text: qsTr("Use ← / → arrows inside a focused group")
                    color: Theme.faintTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                spacing: Theme.spacingMedium

                N.ButtonGroup {
                    N.Button { text: qsTr("Archive"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Report"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Snooze"); variant: N.Button.Outline }
                }

                N.ButtonGroup {
                    N.Button { iconCode: Lucide.AlignLeft; variant: N.Button.Outline; Accessible.name: qsTr("Align left") }
                    N.Button { iconCode: Lucide.AlignCenter; variant: N.Button.Outline; Accessible.name: qsTr("Align center") }
                    N.Button { iconCode: Lucide.AlignRight; variant: N.Button.Outline; Accessible.name: qsTr("Align right") }
                    N.Button { iconCode: Lucide.AlignJustify; variant: N.Button.Outline; Accessible.name: qsTr("Justify") }
                }

                N.ButtonGroup {
                    N.Button { text: qsTr("Edit"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Duplicate"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Delete"); iconCode: Lucide.Trash2; variant: N.Button.Danger }
                }
            }

            Row {
                spacing: Theme.spacingMedium

                N.ButtonGroup {
                    N.Button { iconCode: Lucide.ChevronLeft; variant: N.Button.Outline; pill: true; Accessible.name: qsTr("Previous") }
                    N.Button { text: "1"; variant: N.Button.Outline; pill: true }
                    N.Button { text: "2"; variant: N.Button.Outline; pill: true }
                    N.Button { text: "3"; variant: N.Button.Outline; pill: true }
                    N.Button { iconCode: Lucide.ChevronRight; variant: N.Button.Outline; pill: true; Accessible.name: qsTr("Next") }
                }

                N.ButtonGroup {
                    N.Button { iconCode: Lucide.Bold; variant: N.Button.Outline; checkable: true; checked: true; Accessible.name: qsTr("Bold") }
                    N.Button { iconCode: Lucide.Italic; variant: N.Button.Outline; checkable: true; Accessible.name: qsTr("Italic") }
                    N.Button { iconCode: Lucide.Underline; variant: N.Button.Outline; checkable: true; Accessible.name: qsTr("Underline") }
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: splitCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: splitCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Split Buttons & ButtonGroupSeparator")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingMedium

                N.ButtonGroup {
                    N.Button { text: qsTr("Deploy"); iconCode: Lucide.Rocket; variant: N.Button.Primary }
                    N.ButtonGroupSeparator {}
                    N.Button { iconCode: Lucide.ChevronDown; variant: N.Button.Primary; Accessible.name: qsTr("Deploy options") }
                }

                N.ButtonGroup {
                    N.Button { text: qsTr("Copy"); iconCode: Lucide.Copy; variant: N.Button.Secondary }
                    N.ButtonGroupSeparator {}
                    N.Button { text: qsTr("Cut"); iconCode: Lucide.Scissors; variant: N.Button.Secondary }
                    N.ButtonGroupSeparator {}
                    N.Button { text: qsTr("Paste"); iconCode: Lucide.ClipboardPaste; variant: N.Button.Secondary }
                }

                N.ButtonGroup {
                    N.Button { text: qsTr("Delete"); iconCode: Lucide.Trash2; variant: N.Button.Danger }
                    N.ButtonGroupSeparator {}
                    N.Button { iconCode: Lucide.ChevronDown; variant: N.Button.Danger; Accessible.name: qsTr("Delete options") }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: false
        spacing: Theme.spacingMedium

        N.Surface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: textCol.implicitHeight + padding * 2
            material: N.Surface.Solid
            padding: Theme.spacingLarge

            Column {
                id: textCol

                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Theme.spacingMedium

                Text {
                    text: qsTr("ButtonGroupText & Dynamic Visibility")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Row {
                    spacing: Theme.spacingMedium

                    N.ButtonGroup {
                        N.ButtonGroupText { text: "https://"; iconCode: Lucide.Globe }
                        N.Button { text: "natiru.dev"; variant: N.Button.Outline }
                        N.Button { iconCode: Lucide.Copy; variant: N.Button.Outline; Accessible.name: qsTr("Copy URL") }
                    }
                }

                Row {
                    spacing: Theme.spacingMedium

                    N.ButtonGroup {
                        N.Button {
                            visible: root.showFirstAction
                            text: qsTr("First")
                            variant: N.Button.Outline
                        }
                        N.Button { text: qsTr("Second"); variant: N.Button.Outline }
                        N.Button { text: qsTr("Third"); variant: N.Button.Outline }
                    }

                    N.Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        size: N.Toggle.SM
                        text: qsTr("Show First")
                        checked: root.showFirstAction
                        onToggled: root.showFirstAction = checked
                    }
                }

                N.ButtonGroup {
                    width: parent.width
                    equalWidth: true

                    N.Button { text: qsTr("Overview"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Analytics"); variant: N.Button.Outline }
                    N.Button { text: qsTr("Reports"); variant: N.Button.Outline }
                }
            }
        }

        N.Surface {
            Layout.preferredWidth: 180
            Layout.fillHeight: true
            Layout.preferredHeight: verticalCol.implicitHeight + padding * 2
            material: N.Surface.Solid
            padding: Theme.spacingLarge

            Column {
                id: verticalCol

                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Theme.spacingMedium

                Text {
                    text: qsTr("Vertical")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Row {
                    spacing: Theme.spacingMedium

                    N.ButtonGroup {
                        orientation: N.ButtonGroup.Vertical

                        N.Button { iconCode: Lucide.Plus; variant: N.Button.Outline; Accessible.name: qsTr("Zoom in") }
                        N.ButtonGroupText { text: "100%" }
                        N.Button { iconCode: Lucide.Minus; variant: N.Button.Outline; Accessible.name: qsTr("Zoom out") }
                    }

                    N.ButtonGroup {
                        orientation: N.ButtonGroup.Vertical

                        N.Button { text: qsTr("Top"); variant: N.Button.Secondary }
                        N.ButtonGroupSeparator {}
                        N.Button { text: qsTr("Mid"); variant: N.Button.Secondary }
                        N.ButtonGroupSeparator {}
                        N.Button { text: qsTr("Bot"); variant: N.Button.Secondary }
                    }
                }
            }
        }
    }
}
