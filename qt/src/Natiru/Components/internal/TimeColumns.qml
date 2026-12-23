pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import ".."

// Scrollable Hour and Minute picker columns backed by SmoothWheelHandler and ScrollRail
Item {
    id: root

    property int hour: 0
    property int minute: 0
    property bool allowEndOfDay: false
    property int minuteStep: 5
    property string headerText: ""

    signal timePicked(int hour, int minute)

    property bool _keyboardFocus: false

    readonly property int _hourCount: root.allowEndOfDay ? 25 : 24
    readonly property int _safeStep: {
        const s = Math.max(1, root.minuteStep);
        return (60 % s === 0) ? s : 5;
    }
    readonly property int _minuteCount: 60 / root._safeStep
    readonly property bool _isEndOfDay: root.allowEndOfDay && root.hour === 24
    readonly property int _rowH: 26

    function scrollToSelection() {
        hourWheel.stop();
        minWheel.stop();
        const maxHY = Math.max(0, hourFlick.contentHeight - hourFlick.height);
        const targetHY = root.hour * (root._rowH + 2) - (hourFlick.height - root._rowH) * 0.5;
        hourFlick.contentY = Math.max(0, Math.min(maxHY, targetHY));

        const minIdx = Math.floor(root.minute / root._safeStep);
        const maxMY = Math.max(0, minFlick.contentHeight - minFlick.height);
        const targetMY = minIdx * (root._rowH + 2) - (minFlick.height - root._rowH) * 0.5;
        minFlick.contentY = Math.max(0, Math.min(maxMY, targetMY));
    }

    function _stepHour(delta: int) {
        const next = ((root.hour + delta) % root._hourCount + root._hourCount) % root._hourCount;
        const nextMin = (root.allowEndOfDay && next === 24) ? 0 : root.minute;
        root.timePicked(next, nextMin);
        root.scrollToSelection();
    }

    function _stepMinute(delta: int) {
        if (root._isEndOfDay)
            return;
        const count = root._minuteCount;
        const curIdx = Math.round(root.minute / root._safeStep);
        const nextIdx = ((curIdx + delta) % count + count) % count;
        root.timePicked(root.hour, nextIdx * root._safeStep);
        root.scrollToSelection();
    }

    implicitWidth: 124
    implicitHeight: 240
    focus: true
    activeFocusOnTab: true
    Accessible.role: Accessible.Grouping
    Accessible.name: root.headerText.length > 0 ? root.headerText : qsTr("Time")

    onActiveFocusChanged: root._keyboardFocus = activeFocus

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Up) {
            root._stepHour(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root._stepHour(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            root._stepMinute(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            root._stepMinute(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageUp) {
            root._stepHour(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown) {
            root._stepHour(1);
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            visible: root.headerText.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: visible ? 32 : 0

            Text {
                anchors.centerIn: parent
                text: root.headerText
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                renderType: Text.QtRendering
            }
        }

        Row {
            Layout.fillWidth: true
            Layout.preferredHeight: 22

            Text {
                width: parent.width * 0.5
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: qsTr("Hr")
                color: Theme.placeholderTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }

            Text {
                width: parent.width * 0.5
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: qsTr("Min")
                color: Theme.placeholderTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.bottomMargin: 8
            spacing: 4

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1

                Flickable {
                    id: hourFlick

                    anchors.fill: parent
                    clip: true
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: hourCol.width
                    contentHeight: hourCol.implicitHeight

                    SmoothWheelHandler {
                        id: hourWheel

                        flickable: hourFlick
                        chainToParent: false
                    }

                    Column {
                        id: hourCol

                        width: hourFlick.width - (hourRail.draggable ? 10 : 0)
                        spacing: 2

                        Repeater {
                            model: root._hourCount

                            Item {
                                id: hourCell

                                required property int index

                                readonly property bool selected: index === root.hour

                                width: hourCol.width
                                height: root._rowH

                                Rectangle {
                                    anchors.fill: parent
                                    antialiasing: true
                                    radius: Theme.radiusSmall
                                    color: hourCell.selected
                                        ? Theme.accentColor
                                        : (hourArea.containsMouse ? Theme.fillHover : "transparent")
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(hourCell.index).padStart(2, "0")
                                    color: hourCell.selected ? Theme.brightTextColor : Theme.textColor
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: hourCell.selected ? Font.DemiBold : Font.Normal
                                    renderType: Text.QtRendering
                                }

                                MouseArea {
                                    id: hourArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const nextMin = (root.allowEndOfDay && hourCell.index === 24) ? 0 : root.minute;
                                        root.timePicked(hourCell.index, nextMin);
                                    }
                                }
                            }
                        }
                    }
                }

                ScrollRail {
                    id: hourRail

                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    railThickness: 8
                    handleWidth: 3
                    hoveredHandleWidth: 5
                    flickable: hourFlick
                    wheelHandler: hourWheel
                    idleOpacity: 0.45
                }
            }

            Divider {
                Layout.fillHeight: true
                orientation: Divider.Vertical
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1

                Flickable {
                    id: minFlick

                    anchors.fill: parent
                    clip: true
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: minCol.width
                    contentHeight: minCol.implicitHeight

                    SmoothWheelHandler {
                        id: minWheel

                        flickable: minFlick
                        chainToParent: false
                    }

                    Column {
                        id: minCol

                        width: minFlick.width - (minRail.draggable ? 10 : 0)
                        spacing: 2

                        Repeater {
                            model: root._minuteCount

                            Item {
                                id: minCell

                                required property int index

                                readonly property int minuteVal: index * root._safeStep
                                readonly property bool disabled: root._isEndOfDay && minuteVal > 0
                                readonly property bool selected: minuteVal === root.minute && !disabled

                                width: minCol.width
                                height: root._rowH
                                opacity: disabled ? Theme.disabledOpacity : 1.0

                                Rectangle {
                                    anchors.fill: parent
                                    antialiasing: true
                                    radius: Theme.radiusSmall
                                    color: minCell.selected
                                        ? Theme.accentColor
                                        : (!minCell.disabled && minArea.containsMouse ? Theme.fillHover : "transparent")
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(minCell.minuteVal).padStart(2, "0")
                                    color: minCell.selected ? Theme.brightTextColor : Theme.textColor
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: minCell.selected ? Font.DemiBold : Font.Normal
                                    renderType: Text.QtRendering
                                }

                                MouseArea {
                                    id: minArea

                                    anchors.fill: parent
                                    visible: !minCell.disabled
                                    enabled: !minCell.disabled
                                    hoverEnabled: true
                                    cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.timePicked(root.hour, minCell.minuteVal)
                                }
                            }
                        }
                    }
                }

                ScrollRail {
                    id: minRail

                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    railThickness: 8
                    handleWidth: 3
                    hoveredHandleWidth: 5
                    flickable: minFlick
                    wheelHandler: minWheel
                    idleOpacity: 0.45
                }
            }
        }
    }
}
