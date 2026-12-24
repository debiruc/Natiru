pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Natiru.Core

/* Standalone collapse toggle button bound to a Sidebar. Without an icon font it renders the inline
 * panel micro-glyph so it stays functional in minimal builds */
Basic.AbstractButton {
    id: root

    property Sidebar sidebar: null
    property int iconCode: 0
    property int size: 28
    property real radius: Theme.radiusSmall
    property color fillColor: "transparent"
    property color hoverFill: Theme.fillFaint
    property color iconColor: Theme.mutedTextColor
    property string tooltipText: ""

    readonly property bool active: root.sidebar ? root.sidebar.collapsed : false
    readonly property bool useGlyph: root.iconCode <= 0
    readonly property color _currentFill: !root.enabled ? "transparent"
        : (root.pressed ? Theme.fillPressed : (root.hovered ? root.hoverFill : root.fillColor))

    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.tooltipText.length > 0 ? root.tooltipText : qsTr("Toggle sidebar")
    checkable: false
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    implicitWidth: root.size
    implicitHeight: root.size
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    function trigger() {
        tooltip.hideNow();
        if (root.sidebar)
            root.sidebar.toggle();
    }

    onClicked: root.trigger()

    Keys.onReturnPressed: event => {
        if (!root.enabled)
            return;
        root.click();
        event.accepted = true;
    }
    Keys.onEnterPressed: event => {
        if (!root.enabled)
            return;
        root.click();
        event.accepted = true;
    }

    HoverHandler {
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
    }

    background: Item {
        Rectangle {
            anchors.fill: parent
            antialiasing: true
            radius: root.radius
            color: root._currentFill

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            antialiasing: true
            color: "transparent"
            border.width: 2
            border.color: Theme.accentBorderColor
            radius: root.radius + 2
            opacity: root.visualFocus ? 1.0 : 0.0
            visible: root.visualFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    contentItem: Item {
        MicroGlyph {
            anchors.centerIn: parent
            visible: root.useGlyph
            kind: MicroGlyph.Panel
            size: 15
            color: root.hovered || root.active ? Theme.textColor : root.iconColor
        }

        Icon {
            anchors.centerIn: parent
            visible: !root.useGlyph
            code: root.iconCode
            size: 15
            color: root.hovered || root.active ? Theme.textColor : root.iconColor
        }
    }

    Tooltip {
        id: tooltip

        target: root
        enabled: root.tooltipText.length > 0
        text: root.tooltipText
        placement: Tooltip.Bottom
    }
}
