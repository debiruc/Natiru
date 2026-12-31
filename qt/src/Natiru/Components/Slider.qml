pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

/* Single-value and dual-thumb range slider with horizontal/vertical orientation,
 * step snapping, optional tick marks, floating value pill, and keyboard navigation */
Item {
    id: root

    enum Size {
        SM,
        MD,
        LG
    }

    enum ValueTip {
        Off,
        OnDrag,
        Always
    }

    property real from: 0.0
    property real to: 100.0
    property real value: 0.0
    property real secondValue: 100.0
    property real stepSize: 0.0
    property bool range: false
    property int orientation: Qt.Horizontal
    property int size: Slider.MD
    property bool showTicks: false
    property int valueTip: Slider.OnDrag
    property var valueFormatter: null
    property bool wheelEnabled: false

    readonly property bool horizontal: root.orientation === Qt.Horizontal
    readonly property bool dragging: root._activeThumb >= 0
    readonly property real position: root._toFraction(root.value)
    readonly property real secondPosition: root._toFraction(root.secondValue)

    signal moved(real value)
    signal rangeMoved(real start, real end)
    signal editingFinished()

    property int _activeThumb: -1
    property int _focusedThumb: 0
    property bool _keyboardFocus: false
    property bool _mousePressed: false

    readonly property int _tipOff: Slider.Off
    readonly property int _tipOnDrag: Slider.OnDrag
    readonly property int _tipAlways: Slider.Always

    readonly property real _span: Math.max(1e-9, root.to - root.from)
    readonly property real _trackThick: root.size === Slider.LG ? 6 : (root.size === Slider.SM ? 4 : 5)
    readonly property real _thumbSize: root.size === Slider.LG ? 18 : (root.size === Slider.SM ? 14 : 16)
    readonly property real _pad: Math.ceil(root._thumbSize * 0.5) + 3
    readonly property real _travel: Math.max(1, (root.horizontal ? root.width : root.height) - root._pad * 2)

    readonly property real _lowFrac: root.range ? Math.min(root.position, root.secondPosition) : 0.0
    readonly property real _highFrac: root.range ? Math.max(root.position, root.secondPosition) : root.position

    readonly property int _tickCount: {
        if (!root.showTicks || root.stepSize <= 0)
            return 0;
        const n = Math.round(root._span / root.stepSize) + 1;
        return (n >= 2 && n <= 41) ? n : 0;
    }

    readonly property color _trackColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.12)
        : Theme.withAlpha(Theme.overlayTint, 0.11)
    readonly property color _fillColor: Theme.accentColor

    function _clamp(v: real): real {
        return Math.max(root.from, Math.min(root.to, v));
    }

    function _snap(v: real): real {
        const c = root._clamp(v);
        if (root.stepSize <= 0)
            return c;
        const steps = Math.round((c - root.from) / root.stepSize);
        const snapped = root.from + steps * root.stepSize;
        // Trim IEEE-754 decimal drift on fractional steps like 0.05 or 0.1
        const decimals = String(root.stepSize).indexOf(".") >= 0
            ? String(root.stepSize).split(".")[1].length
            : 0;
        const fixed = decimals > 0 ? Number(snapped.toFixed(Math.min(6, decimals))) : snapped;
        return root._clamp(fixed);
    }

    function _toFraction(v: real): real {
        return Math.max(0.0, Math.min(1.0, (v - root.from) / root._span));
    }

    function _fromCoord(px: real): real {
        const raw = (px - root._pad) / root._travel;
        const frac = root.horizontal ? raw : (1.0 - raw);
        return root._snap(root.from + Math.max(0.0, Math.min(1.0, frac)) * root._span);
    }

    function _thumbCenter(frac: real): real {
        return root.horizontal
            ? (root._pad + frac * root._travel)
            : (root._pad + (1.0 - frac) * root._travel);
    }

    function _formatValue(v: real): string {
        if (typeof root.valueFormatter === "function")
            return String(root.valueFormatter.call(root, v));
        if (root.stepSize > 0 && String(root.stepSize).indexOf(".") >= 0) {
            const dec = Math.min(4, String(root.stepSize).split(".")[1].length);
            return v.toFixed(dec);
        }
        return String(Math.round(v * 100) / 100);
    }

    function _applyThumbValue(thumbIdx: int, nextVal: real) {
        if (!root.range) {
            if (Math.abs(nextVal - root.value) > 1e-9) {
                root.value = nextVal;
                root.moved(nextVal);
            }
            return;
        }
        if (thumbIdx === 0) {
            const clamped = Math.min(nextVal, root.secondValue);
            if (Math.abs(clamped - root.value) > 1e-9) {
                root.value = clamped;
                root.moved(clamped);
                root.rangeMoved(root.value, root.secondValue);
            }
        } else {
            const clamped = Math.max(nextVal, root.value);
            if (Math.abs(clamped - root.secondValue) > 1e-9) {
                root.secondValue = clamped;
                root.rangeMoved(root.value, root.secondValue);
            }
        }
    }

    function _stepKeyboard(deltaSteps: real) {
        const step = root.stepSize > 0 ? root.stepSize : root._span / 20.0;
        const idx = root.range ? root._focusedThumb : 0;
        const cur = idx === 1 ? root.secondValue : root.value;
        root._applyThumbValue(idx, root._snap(cur + deltaSteps * step));
        root.editingFinished();
    }

    activeFocusOnTab: root.enabled
    implicitWidth: root.horizontal ? 220 : Math.max(28, root._thumbSize + 10)
    implicitHeight: root.horizontal ? Math.max(28, root._thumbSize + 10) : 160
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.Slider
    Accessible.name: root._formatValue(root.value)

    onActiveFocusChanged: {
        if (!activeFocus) {
            root._keyboardFocus = false;
            root._mousePressed = false;
        } else {
            root._keyboardFocus = !root._mousePressed;
        }
    }

    Keys.onLeftPressed: event => {
        if (!root.enabled)
            return;
        root._stepKeyboard(-1);
        event.accepted = true;
    }

    Keys.onRightPressed: event => {
        if (!root.enabled)
            return;
        root._stepKeyboard(1);
        event.accepted = true;
    }

    Keys.onUpPressed: event => {
        if (!root.enabled)
            return;
        root._stepKeyboard(1);
        event.accepted = true;
    }

    Keys.onDownPressed: event => {
        if (!root.enabled)
            return;
        root._stepKeyboard(-1);
        event.accepted = true;
    }

    Keys.onPressed: event => {
        if (!root.enabled)
            return;
        if (event.key === Qt.Key_Home) {
            const idx = root.range ? root._focusedThumb : 0;
            root._applyThumbValue(idx, idx === 1 ? root.value : root.from);
            root.editingFinished();
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            const idx = root.range ? root._focusedThumb : 0;
            root._applyThumbValue(idx, idx === 0 && root.range ? root.secondValue : root.to);
            root.editingFinished();
            event.accepted = true;
        } else if (event.key === Qt.Key_PageUp) {
            root._stepKeyboard(root.stepSize > 0 ? Math.max(2, Math.round((root._span * 0.1) / root.stepSize)) : 2);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown) {
            root._stepKeyboard(root.stepSize > 0 ? -Math.max(2, Math.round((root._span * 0.1) / root.stepSize)) : -2);
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab && root.range && root._focusedThumb === 0 && !(event.modifiers & Qt.ShiftModifier)) {
            root._focusedThumb = 1;
            event.accepted = true;
        } else if (event.key === Qt.Key_Backtab && root.range && root._focusedThumb === 1) {
            root._focusedThumb = 0;
            event.accepted = true;
        }
    }

    Rectangle {
        id: track

        antialiasing: true
        x: root.horizontal ? root._pad : Math.round((root.width - root._trackThick) * 0.5)
        y: root.horizontal ? Math.round((root.height - root._trackThick) * 0.5) : root._pad
        width: root.horizontal ? root._travel : root._trackThick
        height: root.horizontal ? root._trackThick : root._travel
        radius: root._trackThick * 0.5
        color: root._trackColor

        Rectangle {
            antialiasing: true
            x: root.horizontal ? root._lowFrac * track.width : 0
            y: root.horizontal ? 0 : (1.0 - root._highFrac) * track.height
            width: root.horizontal ? Math.max(0, (root._highFrac - root._lowFrac) * track.width) : track.width
            height: root.horizontal ? track.height : Math.max(0, (root._highFrac - root._lowFrac) * track.height)
            radius: root._trackThick * 0.5
            color: root._fillColor
        }

        Repeater {
            model: root._tickCount

            Rectangle {
                required property int index

                readonly property real frac: root._tickCount > 1 ? index / (root._tickCount - 1) : 0
                readonly property bool covered: frac >= root._lowFrac - 1e-4 && frac <= root._highFrac + 1e-4

                antialiasing: true
                width: 3
                height: 3
                radius: 1.5
                x: root.horizontal
                    ? (frac * track.width - width * 0.5)
                    : (track.width + 5)
                y: root.horizontal
                    ? (track.height + 4)
                    : ((1.0 - frac) * track.height - height * 0.5)
                color: covered
                    ? Theme.withAlpha(Theme.accentColor, Theme.isDark ? 0.72 : 0.65)
                    : Theme.withAlpha(Theme.textColor, Theme.isDark ? 0.22 : 0.20)
            }
        }
    }

    Item {
        id: firstThumb

        readonly property bool active: root._activeThumb === 0
        readonly property bool hovered: root.enabled && (thumbHover0.hovered || active)
        readonly property bool showRing: root._keyboardFocus && (!root.range || root._focusedThumb === 0)
        readonly property bool showTip: root.valueTip === root._tipAlways
            || (root.valueTip === root._tipOnDrag && active)

        width: root._thumbSize
        height: root._thumbSize
        x: Math.round((root.horizontal ? root._thumbCenter(root.position) : root.width * 0.5) - width * 0.5)
        y: Math.round((root.horizontal ? root.height * 0.5 : root._thumbCenter(root.position)) - height * 0.5)
        z: active ? 3 : 2

        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            antialiasing: true
            radius: width * 0.5
            color: "transparent"
            border.width: 2
            border.color: Theme.accentBorderColor
            opacity: firstThumb.showRing ? 1.0 : 0.0
            visible: firstThumb.showRing || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            anchors.fill: parent
            scale: firstThumb.active ? 0.94 : (firstThumb.hovered ? 1.08 : 1.0)

            Behavior on scale {
                ScaleAnimator {
                    duration: Theme.durationPress
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 2
                anchors.bottomMargin: -2
                antialiasing: true
                radius: width * 0.5
                color: Theme.withAlpha(Theme.shadowColor, Theme.isDark ? 0.42 : 0.16)
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Theme.brightTextColor
                    strokeColor: Theme.accentColor
                    strokeWidth: 1.75

                    PathAngleArc {
                        centerX: firstThumb.width * 0.5
                        centerY: firstThumb.height * 0.5
                        radiusX: firstThumb.width * 0.5 - 1.0
                        radiusY: firstThumb.height * 0.5 - 1.0
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
            }
        }

        Rectangle {
            id: firstTip

            antialiasing: true
            width: firstTipText.implicitWidth + 12
            height: 22
            radius: Theme.radiusSmall
            x: root.horizontal
                ? Math.round((firstThumb.width - width) * 0.5)
                : Math.round(-width - 8)
            y: root.horizontal
                ? Math.round(-height - 7)
                : Math.round((firstThumb.height - height) * 0.5)
            color: Theme.isDark ? Theme.elevatedColor : Theme.inverseSurfaceColor
            border.width: Theme.hairlineWidth
            border.color: Theme.isDark ? Theme.hairlineStrong : Theme.inverseBorderColor
            opacity: firstThumb.showTip ? 1.0 : 0.0
            visible: firstThumb.showTip || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationPress
                    easing.type: Easing.OutCubic
                }
            }

            Text {
                id: firstTipText

                anchors.centerIn: parent
                text: root._formatValue(root.value)
                color: Theme.isDark ? Theme.textColor : Theme.inverseTextColor
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }

        HoverHandler {
            id: thumbHover0

            enabled: root.enabled
        }
    }

    Item {
        id: secondThumb

        readonly property bool active: root._activeThumb === 1
        readonly property bool hovered: root.enabled && (thumbHover1.hovered || active)
        readonly property bool showRing: root.range && root._keyboardFocus && root._focusedThumb === 1
        readonly property bool showTip: root.range && (root.valueTip === root._tipAlways
            || (root.valueTip === root._tipOnDrag && active))

        visible: root.range
        width: root._thumbSize
        height: root._thumbSize
        x: Math.round((root.horizontal ? root._thumbCenter(root.secondPosition) : root.width * 0.5) - width * 0.5)
        y: Math.round((root.horizontal ? root.height * 0.5 : root._thumbCenter(root.secondPosition)) - height * 0.5)
        z: active ? 3 : 2

        Rectangle {
            anchors.fill: parent
            anchors.margins: -4
            antialiasing: true
            radius: width * 0.5
            color: "transparent"
            border.width: 2
            border.color: Theme.accentBorderColor
            opacity: secondThumb.showRing ? 1.0 : 0.0
            visible: secondThumb.showRing || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            anchors.fill: parent
            scale: secondThumb.active ? 0.94 : (secondThumb.hovered ? 1.08 : 1.0)

            Behavior on scale {
                ScaleAnimator {
                    duration: Theme.durationPress
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 2
                anchors.bottomMargin: -2
                antialiasing: true
                radius: width * 0.5
                color: Theme.withAlpha(Theme.shadowColor, Theme.isDark ? 0.42 : 0.16)
            }

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Theme.brightTextColor
                    strokeColor: Theme.accentColor
                    strokeWidth: 1.75

                    PathAngleArc {
                        centerX: secondThumb.width * 0.5
                        centerY: secondThumb.height * 0.5
                        radiusX: secondThumb.width * 0.5 - 1.0
                        radiusY: secondThumb.height * 0.5 - 1.0
                        startAngle: 0
                        sweepAngle: 360
                    }
                }
            }
        }

        Rectangle {
            antialiasing: true
            width: secondTipText.implicitWidth + 12
            height: 22
            radius: Theme.radiusSmall
            x: root.horizontal
                ? Math.round((secondThumb.width - width) * 0.5)
                : Math.round(-width - 8)
            y: root.horizontal
                ? Math.round(-height - 7)
                : Math.round((secondThumb.height - height) * 0.5)
            color: Theme.isDark ? Theme.elevatedColor : Theme.inverseSurfaceColor
            border.width: Theme.hairlineWidth
            border.color: Theme.isDark ? Theme.hairlineStrong : Theme.inverseBorderColor
            opacity: secondThumb.showTip ? 1.0 : 0.0
            visible: secondThumb.showTip || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationPress
                    easing.type: Easing.OutCubic
                }
            }

            Text {
                id: secondTipText

                anchors.centerIn: parent
                text: root._formatValue(root.secondValue)
                color: Theme.isDark ? Theme.textColor : Theme.inverseTextColor
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }

        HoverHandler {
            id: thumbHover1

            enabled: root.enabled && root.range
        }
    }

    // Unified track + thumb pointer interaction with preventStealing so parent Flickables never hijack drags
    MouseArea {
        anchors.fill: parent
        visible: root.enabled
        enabled: root.enabled
        preventStealing: true
        hoverEnabled: true
        cursorShape: root.enabled ? (root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor) : Qt.ArrowCursor

        onPressed: mouse => {
            root._mousePressed = true;
            root.forceActiveFocus(Qt.MouseFocusReason);
            const coord = root.horizontal ? mouse.x : mouse.y;
            if (root.range) {
                const c0 = root._thumbCenter(root.position);
                const c1 = root._thumbCenter(root.secondPosition);
                const d0 = Math.abs(coord - c0);
                const d1 = Math.abs(coord - c1);
                if (Math.abs(d0 - d1) < 1e-3) {
                    const higherSide = root.horizontal ? (coord > c0) : (coord < c0);
                    root._activeThumb = higherSide ? 1 : 0;
                } else {
                    root._activeThumb = d0 <= d1 ? 0 : 1;
                }
                root._focusedThumb = root._activeThumb;
            } else {
                root._activeThumb = 0;
                root._focusedThumb = 0;
            }
            root._applyThumbValue(root._activeThumb, root._fromCoord(coord));
        }

        onPositionChanged: mouse => {
            if (!pressed || root._activeThumb < 0)
                return;
            root._applyThumbValue(root._activeThumb, root._fromCoord(root.horizontal ? mouse.x : mouse.y));
        }

        onReleased: {
            root._activeThumb = -1;
            root._mousePressed = false;
            root.editingFinished();
        }

        onCanceled: {
            root._activeThumb = -1;
            root._mousePressed = false;
        }
    }

    WheelHandler {
        enabled: root.enabled && root.wheelEnabled
        onWheel: wheel => {
            const delta = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            if (delta !== 0) {
                root._stepKeyboard(delta > 0 ? 1 : -1);
                wheel.accepted = true;
            }
        }
    }
}
