pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Minimal overlay scroll rail replacing QtQuick.Controls ScrollBar. Works either bound directly to a Flickable
 * (with optional SmoothWheelHandler cancellation on drag) or in decoupled manual mode via position/size + moved() */
Item {
    id: root

    property Flickable flickable: null
    property SmoothWheelHandler wheelHandler: null
    property int orientation: Qt.Vertical
    // Manual inputs used when flickable is null; position is the 0..1 travel fraction
    property real position: 0
    property real size: 1
    property int minHandleLength: 24
    property int handleWidth: 4
    property int hoveredHandleWidth: 6
    property int railThickness: 10
    // Callers gate visibility via active, never visible, so the draggable overflow guard stays intact
    property bool active: true
    property bool autoHide: false
    property int hideDelay: 900
    property real idleOpacity: 0.65

    signal moved(real position)

    function reveal() {
        if (!root.autoHide)
            return;
        root._revealed = true;
        hideTimer.restart();
    }

    property bool _revealed: false

    readonly property bool horizontal: root.orientation === Qt.Horizontal
    readonly property bool hovered: grab.containsMouse || grab.pressed
    readonly property bool pressed: grab.pressed

    readonly property real _flickableOrigin: root.flickable
        ? (root.horizontal ? root.flickable.originX : root.flickable.originY) : 0
    readonly property real _flickableContent: root.flickable
        ? (root.horizontal ? root.flickable.contentWidth : root.flickable.contentHeight) : 0
    readonly property real _flickableViewport: root.flickable
        ? (root.horizontal ? root.flickable.width : root.flickable.height) : 0
    readonly property real _flickableCurrent: root.flickable
        ? (root.horizontal ? root.flickable.contentX : root.flickable.contentY) : 0
    readonly property real _flickableMaxScroll: Math.max(0, root._flickableContent - root._flickableViewport)

    readonly property real _effectiveSize: root.flickable
        ? (root._flickableContent > 0 ? Math.min(1, root._flickableViewport / root._flickableContent) : 1)
        : Math.max(0, Math.min(1, root.size))
    readonly property real _effectivePosition: root.flickable
        ? (root._flickableMaxScroll > 0
           ? Math.max(0, Math.min(1, (root._flickableCurrent - root._flickableOrigin) / root._flickableMaxScroll))
           : 0)
        : Math.max(0, Math.min(1, root.position))

    readonly property real trackLength: root.horizontal ? root.width : root.height
    readonly property real overflow: root.flickable
        ? root._flickableMaxScroll
        : (root._effectiveSize > 0 && root._effectiveSize < 1
           ? root.trackLength * (1 - root._effectiveSize) / root._effectiveSize : 0)
    readonly property bool draggable: root.overflow > 2
    readonly property real handleLength: Math.max(
        root.minHandleLength,
        Math.min(root.trackLength, root._effectiveSize * root.trackLength))
    readonly property real travel: Math.max(0, root.trackLength - root.handleLength)
    readonly property real _currentHandleWidth: root.hovered ? root.hoveredHandleWidth : root.handleWidth
    readonly property bool _shouldShow: root.active && root.draggable
        && (!root.autoHide || root.hovered || root._revealed)

    readonly property color _thumbColor: {
        if (root.pressed)
            return Theme.withAlpha(Theme.textColor, Theme.isDark ? 0.48 : 0.44);
        if (root.hovered)
            return Theme.withAlpha(Theme.textColor, Theme.isDark ? 0.34 : 0.30);
        return Theme.withAlpha(Theme.textColor, Theme.isDark ? 0.18 : 0.18);
    }

    function _applyPosition(pos: real) {
        const clamped = Math.max(0, Math.min(1, pos));
        if (root.wheelHandler)
            root.wheelHandler.stop();
        if (root.flickable && root._flickableMaxScroll > 0) {
            const target = root._flickableOrigin + clamped * root._flickableMaxScroll;
            if (root.horizontal)
                root.flickable.contentX = target;
            else
                root.flickable.contentY = target;
        }
        root.moved(clamped);
    }

    implicitWidth: root.horizontal ? 100 : root.railThickness
    implicitHeight: root.horizontal ? root.railThickness : 100
    visible: root.active && root.draggable
    opacity: root._shouldShow ? (root.hovered ? 1.0 : root.idleOpacity) : 0.0

    on_EffectivePositionChanged: {
        if (root.autoHide && root.draggable)
            root.reveal();
    }

    onHoveredChanged: {
        if (root.hovered)
            hideTimer.stop();
        else if (root.autoHide && root._revealed)
            hideTimer.restart();
    }

    Behavior on opacity {
        OpacityAnimator {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: hideTimer

        interval: root.hideDelay
        onTriggered: {
            if (!root.hovered)
                root._revealed = false;
        }
    }

    Rectangle {
        id: handle

        antialiasing: true
        width: root.horizontal ? root.handleLength : root._currentHandleWidth
        height: root.horizontal ? root._currentHandleWidth : root.handleLength
        x: root.horizontal ? root.travel * root._effectivePosition : root.width - width - 2
        y: root.horizontal ? root.height - height - 2 : root.travel * root._effectivePosition
        radius: Math.min(width, height) * 0.5
        color: root._thumbColor

        Behavior on width {
            enabled: !root.horizontal
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            enabled: root.horizontal
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    // MouseArea with preventStealing stops a sibling Flickable from hijacking the drag
    MouseArea {
        id: grab

        property real startPos: 0
        property real pressX: 0
        property real pressY: 0
        property bool onHandle: false

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        preventStealing: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: mouse => {
            if (!root.draggable || root.travel <= 0) {
                mouse.accepted = false;
                return;
            }
            const handleStart = root.horizontal ? handle.x : handle.y;
            const handleExtent = root.horizontal ? handle.width : handle.height;
            const pointer = root.horizontal ? mouse.x : mouse.y;
            grab.onHandle = pointer >= handleStart && pointer <= handleStart + handleExtent;
            grab.startPos = root._effectivePosition;
            grab.pressX = mouse.x;
            grab.pressY = mouse.y;
            if (!grab.onHandle) {
                const step = Math.max(0.1, root.handleLength / root.travel * 0.8);
                const next = pointer < handleStart ? root._effectivePosition - step : root._effectivePosition + step;
                root._applyPosition(next);
            }
        }

        onPositionChanged: mouse => {
            if (!grab.onHandle || !grab.pressed || root.travel <= 0)
                return;
            const delta = root.horizontal ? mouse.x - grab.pressX : mouse.y - grab.pressY;
            root._applyPosition(grab.startPos + delta / root.travel);
        }
    }
}
