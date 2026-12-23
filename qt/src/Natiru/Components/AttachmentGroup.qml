pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Horizontally scrollable, snapping row of Attachment cards with edge fade masks */
FocusScope {
    id: root

    default property alias content: contentRow.data

    property real spacing: Theme.spacingSmall + 2
    property real fadeWidth: 24
    property color fadeColor: Theme.canvasColor
    property bool snap: true

    property bool _scrolling: flick.moving || flick.flicking
    property real _snapTarget: 0

    readonly property bool _canFadeLeft: flick.contentX > 0.5
    readonly property bool _canFadeRight: flick.contentWidth - flick.width - flick.contentX > 0.5

    implicitWidth: Math.min(360, contentRow.implicitWidth)
    implicitHeight: contentRow.implicitHeight
    Accessible.role: Accessible.Grouping

    function _contentWidth(): real {
        return contentRow.implicitWidth;
    }

    function _maxContentX(): real {
        return Math.max(0, contentRow.implicitWidth - flick.width);
    }

    function _childStops(): var {
        const stops = [0];
        const children = contentRow.children;
        for (let i = 0; i < children.length; ++i) {
            const child = children[i];
            if (!child || child.visible === false)
                continue;
            const stop = Math.max(0, Math.min(root._maxContentX(), child.x));
            if (stop > stops[stops.length - 1] + 0.5)
                stops.push(stop);
        }
        return stops;
    }

    function _nearestStop(pos: real): real {
        const stops = root._childStops();
        let best = stops[0];
        let bestDist = Math.abs(pos - best);
        for (let i = 1; i < stops.length; ++i) {
            const dist = Math.abs(pos - stops[i]);
            if (dist < bestDist) {
                best = stops[i];
                bestDist = dist;
            }
        }
        return best;
    }

    Flickable {
        id: flick

        anchors.fill: parent
        clip: true
        interactive: contentWidth > width
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        contentWidth: contentRow.implicitWidth
        contentHeight: height

        onMovementEnded: {
            if (!root.snap)
                return;
            root._snapTarget = root._nearestStop(flick.contentX);
            snapAnim.from = flick.contentX;
            snapAnim.to = root._snapTarget;
            snapAnim.restart();
        }

        SmoothWheelHandler {
            id: wheel

            flickable: flick
            orientation: Qt.Horizontal
            chainToParent: false
        }

        Row {
            id: contentRow

            spacing: root.spacing
        }
    }

    NumberAnimation {
        id: snapAnim

        target: flick
        property: "contentX"
        duration: Theme.durationNormal
        easing.type: Easing.OutCubic
    }

    // Left edge fade
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.fadeWidth
        visible: root._canFadeLeft
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0.0; color: Theme.withAlpha(root.fadeColor, 0.9) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }

    // Right edge fade
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.fadeWidth
        visible: root._canFadeRight
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Theme.withAlpha(root.fadeColor, 0.9) }
        }
    }
}
