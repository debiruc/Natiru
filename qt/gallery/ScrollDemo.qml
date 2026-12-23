pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property int logCount: 28

    spacing: Theme.spacingMedium

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingMedium

        N.Surface {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 300
            material: N.Surface.Solid
            padding: Theme.spacingLarge

            ColumnLayout {
                anchors.fill: parent
                spacing: Theme.spacingMedium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS

                    Text {
                        text: qsTr("Vertical & Stream Tail")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    N.Button {
                        text: qsTr("Append")
                        iconCode: Lucide.Plus
                        size: N.Button.XS
                        variant: N.Button.Secondary
                        onClicked: {
                            root.logCount += 1;
                            Qt.callLater(streamWheel.pinToEnd);
                        }
                    }

                    N.Button {
                        text: qsTr("Top")
                        size: N.Button.XS
                        variant: N.Button.Ghost
                        onClicked: streamWheel.scrollTo(0, true)
                    }

                    N.Button {
                        text: qsTr("End")
                        size: N.Button.XS
                        variant: N.Button.Ghost
                        onClicked: streamWheel.scrollTo(streamWheel.maxPos(), true)
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Flickable {
                        id: streamFlick

                        anchors.fill: parent
                        clip: true
                        interactive: false
                        contentWidth: width
                        contentHeight: streamCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        N.SmoothWheelHandler {
                            id: streamWheel

                            flickable: streamFlick
                        }

                        Column {
                            id: streamCol

                            width: streamFlick.width - 14
                            spacing: Theme.spacingXS

                            Repeater {
                                model: root.logCount

                                Rectangle {
                                    id: logRow

                                    required property int index

                                    width: streamCol.width
                                    height: 28
                                    radius: Theme.radiusSmall
                                    color: logRow.index % 2 === 0 ? Theme.fillFaint : "transparent"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Theme.spacingMedium
                                        anchors.rightMargin: Theme.spacingMedium
                                        spacing: Theme.spacingMedium

                                        Text {
                                            text: "#" + String(logRow.index + 1).padStart(2, "0")
                                            color: Theme.faintTextColor
                                            font.family: Theme.monoFontFamily
                                            font.pixelSize: Theme.fontSizeMicro
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: qsTr("Event log entry %1 — damped mouse wheel & 1:1 trackpad").arg(logRow.index + 1)
                                            color: Theme.textColor
                                            elide: Text.ElideRight
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeSmall
                                        }
                                    }
                                }
                            }
                        }
                    }

                    N.ScrollRail {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        flickable: streamFlick
                        wheelHandler: streamWheel
                    }
                }
            }
        }

        N.Surface {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.preferredHeight: 300
            material: N.Surface.Solid
            padding: Theme.spacingLarge

            ColumnLayout {
                anchors.fill: parent
                spacing: Theme.spacingMedium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSmall

                    Text {
                        text: qsTr("Auto-Hide & Chaining")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Text {
                        text: qsTr("Hover edge or scroll")
                        color: Theme.faintTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMicro
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Flickable {
                        id: nestedFlick

                        anchors.fill: parent
                        clip: true
                        interactive: false
                        contentWidth: width
                        contentHeight: nestedCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds

                        N.SmoothWheelHandler {
                            id: nestedWheel

                            flickable: nestedFlick
                        }

                        Column {
                            id: nestedCol

                            width: nestedFlick.width - 14
                            spacing: Theme.spacingSmall

                            Repeater {
                                model: 16

                                Rectangle {
                                    id: nestedRow

                                    required property int index

                                    width: nestedCol.width
                                    height: 34
                                    radius: Theme.radiusSmall
                                    color: Theme.fillFaint

                                    Text {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: Theme.spacingMedium
                                        anchors.rightMargin: Theme.spacingMedium
                                        text: qsTr("Nested row %1 — scroll past top/bottom to chain outer page").arg(nestedRow.index + 1)
                                        color: Theme.mutedTextColor
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                }
                            }
                        }
                    }

                    N.ScrollRail {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        flickable: nestedFlick
                        wheelHandler: nestedWheel
                        autoHide: true
                    }
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: 196
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        ColumnLayout {
            anchors.fill: parent
            spacing: Theme.spacingMedium

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: qsTr("Horizontal ScrollRail & Shift + Wheel")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: qsTr("Shift + Wheel or trackpad sideways")
                    color: Theme.faintTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Flickable {
                    id: hFlick

                    anchors.fill: parent
                    anchors.bottomMargin: 12
                    clip: true
                    interactive: false
                    contentWidth: hRow.implicitWidth
                    contentHeight: height
                    boundsBehavior: Flickable.StopAtBounds

                    N.SmoothWheelHandler {
                        id: hWheel

                        flickable: hFlick
                        orientation: Qt.Horizontal
                    }

                    Row {
                        id: hRow

                        height: hFlick.height
                        spacing: Theme.spacingSmall

                        Repeater {
                            model: 12

                            Rectangle {
                                id: tile

                                required property int index

                                width: 132
                                height: hRow.height
                                radius: Theme.radiusMedium
                                color: Theme.fillFaint
                                border.width: Theme.hairlineWidth
                                border.color: Theme.hairline

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 4

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: qsTr("Tile %1").arg(tile.index + 1)
                                        color: Theme.textColor
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeMedium
                                        font.weight: Font.Medium
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: qsTr("Horizontal item")
                                        color: Theme.placeholderTextColor
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeMicro
                                    }
                                }
                            }
                        }
                    }
                }

                N.ScrollRail {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    orientation: Qt.Horizontal
                    flickable: hFlick
                    wheelHandler: hWheel
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: manualCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        ColumnLayout {
            id: manualCol

            property real manualPos: 0.35

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: qsTr("Decoupled Manual Mode (Non-Flickable Viewport)")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: Math.round(manualCol.manualPos * 100) + "%"
                    color: Theme.mutedTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            N.ScrollRail {
                Layout.fillWidth: true
                orientation: Qt.Horizontal
                size: 0.25
                position: manualCol.manualPos
                onMoved: pos => manualCol.manualPos = pos
            }
        }
    }
}
