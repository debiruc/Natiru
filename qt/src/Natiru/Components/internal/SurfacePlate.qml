pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Lightweight Rectangle plate shared by containers and chrome that animate height, y or scale.
 * Deliberately avoids Shape(CurveRenderer) so re-layout never re-tessellates SVG paths per frame;
 * covers fill, hairline border and the dark-mode top highlight with shared color transitions */
Rectangle {
    id: root

    property color fillColor: Theme.surfaceColor
    property color borderColor: Theme.hairline
    property real borderWidth: Theme.hairlineWidth
    property bool showBorder: true
    property bool topSheen: Theme.isDark
    property bool flatLeft: false
    property bool flatRight: false
    // Reserve the top-highlight catchlight band inside the rounded corner span
    readonly property real _radius: radius
    readonly property bool _sheenVisible: root.topSheen
        && !root.flatLeft && !root.flatRight
        && root.width > root._radius * 2 + 4

    antialiasing: true
    color: root.fillColor
    border.width: root.showBorder && root.borderColor.a > 0 ? root.borderWidth : 0
    border.color: root.borderColor

    Behavior on color {
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on border.color {
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: sheen

        visible: root._sheenVisible
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root._radius
        anchors.rightMargin: root._radius
        anchors.topMargin: root.border.width > 0 ? root.borderWidth : 0
        height: Theme.hairlineWidth
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.2; color: Theme.topHighlight }
            GradientStop { position: 0.8; color: Theme.topHighlight }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
