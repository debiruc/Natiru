pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N

ColumnLayout {
    id: root

    property string bioText: "Natiru shares neutral design tokens across Qt Quick and GPUI while keeping each renderer fully native."

    spacing: Theme.spacingMedium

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

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.TextArea {
                    objectName: "filledTextArea"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    variant: N.TextArea.Filled
                    minRows: 3
                    placeholderText: qsTr("Filled (default) — drag corner to resize")
                }

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    variant: N.TextArea.Outline
                    minRows: 3
                    placeholderText: qsTr("Outline multiline field...")
                }

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    variant: N.TextArea.Ghost
                    minRows: 3
                    placeholderText: qsTr("Ghost inline note...")
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: resizeCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: resizeCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            RowLayout {
                width: parent.width

                Text {
                    text: qsTr("Auto-Resize, Counter, Clearable & Free ResizeBoth")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: qsTr("Double-click grip to reset size")
                    color: Theme.faintTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    autoResize: true
                    minRows: 2
                    maxRows: 6
                    clearable: true
                    showCount: true
                    maximumLength: 180
                    text: root.bioText
                    placeholderText: qsTr("Auto-grows from 2 to 6 rows...")
                    onTextEdited: value => root.bioText = value
                }

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    mono: true
                    wrapMode: TextEdit.NoWrap
                    tabChangesFocus: false
                    minRows: 4
                    maxHeight: 220
                    text: "{\n  \"library\": \"Natiru\",\n  \"backends\": [\"Qt Quick 6.8+\", \"GPUI (Rust)\"],\n  \"scroll\": \"ScrollRail + SmoothWheelHandler (try Shift+Wheel on long horizontal lines like this one)\",\n  \"tab\": \"inserts indentation when tabChangesFocus is false\"\n}"
                }
            }

            Item {
                width: parent.width
                height: Math.max(freeArea.implicitHeight, 84)

                N.TextArea {
                    id: freeArea

                    resize: N.TextArea.ResizeBoth
                    minRows: 3
                    minWidth: 200
                    maxWidth: parent.width
                    maxHeight: 220
                    showCount: true
                    clearable: true
                    placeholderText: qsTr("ResizeBoth — drag bottom-right corner horizontally & vertically...")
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

            Text {
                text: qsTr("States & Fixed Height Scroll")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    minRows: 3
                    invalid: true
                    showCount: true
                    maximumLength: 80
                    clearable: true
                    text: qsTr("Validation failed: description requires a valid summary.")
                }

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    minRows: 3
                    resize: N.TextArea.ResizeNone
                    readOnly: true
                    mono: true
                    text: "Line 01: Read-only scrollable log\nLine 02: SmoothWheelHandler enabled\nLine 03: ScrollRail auto-hides\nLine 04: Text remains selectable\nLine 05: Chains to outer page at bounds"
                }

                N.TextArea {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    minRows: 3
                    resize: N.TextArea.ResizeNone
                    enabled: false
                    text: qsTr("Disabled multiline field")
                }
            }
        }
    }
}
