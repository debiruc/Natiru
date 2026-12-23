pragma ComponentBehavior: Bound

import QtQuick

/* Unified damped wheel handler for Flickable viewports: high-resolution trackpad pixel deltas land 1:1 while
 * discrete mouse ticks ease smoothly toward an accumulated target.
 *
 * Uses dedicated WheelHandlers for vertical, native horizontal, and Shift+vertical-to-horizontal gestures because
 * QQuickWheelHandler filters incoming events strictly by its single orientation property before emitting wheel().
 * When a viewport is already at its bound, remaining travel chains smoothly up to the nearest scrollable ancestor */
Item {
    id: root

    property Flickable flickable: null
    property int orientation: Qt.Vertical
    property real stepSize: 48
    property int duration: 165
    property bool chainToParent: true
    property real minOverride: NaN
    property real maxOverride: NaN

    readonly property bool horizontal: root.orientation === Qt.Horizontal
    readonly property bool scrolling: ease.running

    readonly property real _minPos: !isNaN(root.minOverride)
        ? root.minOverride
        : (root.flickable ? (root.horizontal ? root.flickable.originX : root.flickable.originY) : 0)
    readonly property real _maxPos: {
        if (!root.flickable)
            return root._minPos;
        if (!isNaN(root.maxOverride))
            return Math.max(root._minPos, root.maxOverride);
        const span = root.horizontal
            ? root.flickable.contentWidth - root.flickable.width
            : root.flickable.contentHeight - root.flickable.height;
        return Math.max(root._minPos, root._minPos + span);
    }
    readonly property bool _canScroll: root.flickable !== null && root._maxPos > root._minPos + 1

    signal scrolled(real target, real delta)

    function minPos(): real {
        return root._minPos;
    }

    function maxPos(): real {
        return root._maxPos;
    }

    function _attachToFlickable() {
        if (root.flickable && root.parent !== root.flickable)
            root.parent = root.flickable;
    }

    function _currentPos(): real {
        if (!root.flickable)
            return 0;
        return root.horizontal ? root.flickable.contentX : root.flickable.contentY;
    }

    function _writePos(value: real) {
        if (!root.flickable)
            return;
        if (root.horizontal)
            root.flickable.contentX = value;
        else
            root.flickable.contentY = value;
    }

    function stop() {
        ease.stop();
    }

    function scrollTo(target: real, animated: bool) {
        if (!root.flickable)
            return;
        const clamped = Math.max(root._minPos, Math.min(root._maxPos, target));
        const from = root._currentPos();
        root.stop();
        if (!animated || Math.abs(clamped - from) <= 0.1) {
            root._writePos(clamped);
            return;
        }
        ease.from = from;
        ease.to = clamped;
        ease.start();
    }

    function scrollBy(delta: real) {
        if (!root.flickable || delta === 0)
            return;
        const from = root._currentPos();
        const base = ease.running ? ease.to : from;
        const next = Math.max(root._minPos, Math.min(root._maxPos, base - delta));
        if (Math.abs(next - from) <= 0.1)
            return;
        root.stop();
        ease.from = from;
        ease.to = next;
        ease.start();
        root.scrolled(next, delta);
    }

    // Follows growing logs/streams without interrupting an ease already aimed at the tail
    function pinToEnd() {
        if (!root.flickable)
            return;
        const target = root._maxPos;
        if (!ease.running || Math.abs(ease.to - target) > 1) {
            root.stop();
            root._writePos(target);
        }
    }

    function _chainToAncestor(delta: real, pixel: bool) {
        if (!root.chainToParent)
            return;
        let item = root.flickable ? root.flickable.parent : root.parent;
        while (item) {
            if (item !== root.flickable && item instanceof Flickable) {
                const flick = item as Flickable;
                const lo = root.horizontal ? flick.originX : flick.originY;
                const span = root.horizontal ? flick.contentWidth - flick.width : flick.contentHeight - flick.height;
                const hi = Math.max(lo, lo + span);
                if (hi > lo + 1) {
                    const cur = root.horizontal ? flick.contentX : flick.contentY;
                    const next = Math.max(lo, Math.min(hi, cur - delta));
                    if (Math.abs(next - cur) > 0.1) {
                        root.stop();
                        for (let i = 0; i < flick.children.length; ++i) {
                            const child = flick.children[i];
                            if (child && child instanceof SmoothWheelHandler) {
                                const h = child as SmoothWheelHandler;
                                if (h.orientation === root.orientation && h.flickable === flick) {
                                    if (pixel) {
                                        h.stop();
                                        h._writePos(next);
                                        h.scrolled(next, delta);
                                    } else {
                                        h.scrollBy(delta);
                                    }
                                    return;
                                }
                            }
                        }
                        if (root.horizontal)
                            flick.contentX = next;
                        else
                            flick.contentY = next;
                        return;
                    }
                }
            }
            item = item.parent;
        }
    }

    function _applyWheel(event: WheelEvent, delta: real, pixel: bool) {
        if (delta === 0) {
            event.accepted = false;
            return;
        }
        const from = root._currentPos();
        const clampedStep = Math.max(root._minPos, Math.min(root._maxPos, from - delta));
        if (Math.abs(clampedStep - from) <= 0.1) {
            event.accepted = false;
            root._chainToAncestor(delta, pixel);
            return;
        }
        let target = clampedStep;
        if (pixel) {
            root.stop();
            root._writePos(clampedStep);
        } else {
            const base = ease.running ? ease.to : from;
            target = Math.max(root._minPos, Math.min(root._maxPos, base - delta));
            root.stop();
            ease.from = from;
            ease.to = target;
            ease.start();
        }
        root.scrolled(target, delta);
        event.accepted = true;
    }

    x: 0
    y: 0
    // Sits behind Flickable.contentItem (z: 0) so inner nested SmoothWheelHandlers receive wheel events first
    z: -1
    width: root.flickable ? root.flickable.width : (parent ? parent.width : 0)
    height: root.flickable ? root.flickable.height : (parent ? parent.height : 0)
    Accessible.ignored: true

    Component.onCompleted: root._attachToFlickable()
    onFlickableChanged: root._attachToFlickable()

    NumberAnimation {
        id: ease

        target: root.flickable
        property: root.horizontal ? "contentX" : "contentY"
        duration: root.duration
        easing.type: Easing.OutCubic
    }

    WheelHandler {
        target: null
        enabled: root._canScroll && !root.horizontal
        orientation: Qt.Vertical
        acceptedModifiers: Qt.NoModifier
        blocking: true
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        onWheel: event => {
            const pixel = event.pixelDelta.y !== 0;
            const delta = pixel ? event.pixelDelta.y : event.angleDelta.y / 120.0 * root.stepSize;
            root._applyWheel(event, delta, pixel);
        }
    }

    WheelHandler {
        target: null
        enabled: root._canScroll && root.horizontal
        orientation: Qt.Horizontal
        acceptedModifiers: Qt.KeyboardModifierMask
        blocking: true
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        onWheel: event => {
            const pixel = event.pixelDelta.x !== 0;
            const delta = pixel ? event.pixelDelta.x : event.angleDelta.x / 120.0 * root.stepSize;
            root._applyWheel(event, delta, pixel);
        }
    }

    // Standard Windows/Linux mice emit vertical angleDelta under ShiftModifier instead of horizontal angleDelta
    WheelHandler {
        target: null
        enabled: root._canScroll && root.horizontal
        orientation: Qt.Vertical
        acceptedModifiers: Qt.ShiftModifier
        blocking: true
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

        onWheel: event => {
            const pixel = event.pixelDelta.y !== 0;
            const delta = pixel ? event.pixelDelta.y : event.angleDelta.y / 120.0 * root.stepSize;
            root._applyWheel(event, delta, pixel);
        }
    }
}
