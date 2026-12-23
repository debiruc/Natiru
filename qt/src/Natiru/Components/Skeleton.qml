pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Geometrically clipped shimmer placeholder using Rectangle vertex gradients so Circle, Pill,
 * Rounded, and multi-line shapes clip cleanly without Shape CurveRenderer re-tessellation */
Item {
    id: root

    enum Shape {
        Rounded,
        Text,
        Circle,
        Pill
    }

    property int shape: Skeleton.Rounded
    property real radius: -1
    property bool animated: true
    property int lines: 1
    property real lineHeight: 12
    property real lineSpacing: 8
    property real lastLineWidth: 0.68

    readonly property bool _multiLine: root.lines > 1
    readonly property color _baseColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.065)
        : Theme.withAlpha(Theme.overlayTint, 0.088)
    readonly property color _peakColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.175)
        : Theme.withAlpha(Theme.overlayTint, 0.015)
    readonly property real _singleRadius: {
        if (root.radius >= 0)
            return root.radius;
        if (root.shape === Skeleton.Circle || root.shape === Skeleton.Pill)
            return Math.min(root.width, root.height) * 0.5;
        if (root.shape === Skeleton.Text)
            return 4;
        return Theme.radiusMedium;
    }

    property real _shimmerPhase: -0.35

    function _waveMix(t: real, center: real, hw: real): color {
        if (!root.animated || hw <= 0)
            return root._baseColor;
        const dist = Math.abs(t - center) / hw;
        if (dist >= 1.0)
            return root._baseColor;
        const u = 1.0 - dist;
        return Theme.mix(root._baseColor, root._peakColor, u * u * (3.0 - 2.0 * u));
    }

    NumberAnimation {
        target: root
        property: "_shimmerPhase"
        from: -0.35
        to: 1.35
        duration: 1550
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
        running: root.animated && root.visible
    }

    implicitWidth: root.shape === Skeleton.Circle ? 40 : 180
    implicitHeight: root._multiLine
        ? (root.lines * root.lineHeight + Math.max(0, root.lines - 1) * root.lineSpacing)
        : (root.shape === Skeleton.Circle ? 40 : (root.shape === Skeleton.Text ? root.lineHeight : 32))
    Accessible.ignored: true

    Rectangle {
        id: singleBar

        readonly property real _hw: 0.30
        readonly property real _c: root._shimmerPhase
        readonly property real _p1: Math.max(0.001, Math.min(0.997, _c - _hw))
        readonly property real _p2: Math.max(_p1 + 0.001, Math.min(0.998, _c))
        readonly property real _p3: Math.max(_p2 + 0.001, Math.min(0.999, _c + _hw))

        anchors.fill: parent
        visible: !root._multiLine
        antialiasing: true
        radius: root._singleRadius

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0.0; color: root._waveMix(0.0, singleBar._c, singleBar._hw) }
            GradientStop { position: singleBar._p1; color: root._waveMix(singleBar._p1, singleBar._c, singleBar._hw) }
            GradientStop { position: singleBar._p2; color: root._waveMix(singleBar._p2, singleBar._c, singleBar._hw) }
            GradientStop { position: singleBar._p3; color: root._waveMix(singleBar._p3, singleBar._c, singleBar._hw) }
            GradientStop { position: 1.0; color: root._waveMix(1.0, singleBar._c, singleBar._hw) }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        visible: root._multiLine
        spacing: root.lineSpacing

        Repeater {
            model: root._multiLine ? root.lines : 0

            Rectangle {
                id: lineBar

                required property int index

                readonly property bool isLast: index === root.lines - 1
                readonly property real _scale: width > 0 ? (root.width / width) : 1.0
                readonly property real _hw: 0.30 * _scale
                readonly property real _c: root._shimmerPhase * _scale
                readonly property real _p1: Math.max(0.001, Math.min(0.997, _c - _hw))
                readonly property real _p2: Math.max(_p1 + 0.001, Math.min(0.998, _c))
                readonly property real _p3: Math.max(_p2 + 0.001, Math.min(0.999, _c + _hw))

                width: Math.max(24, root.width * (isLast ? Math.max(0.15, Math.min(1.0, root.lastLineWidth)) : 1.0))
                height: root.lineHeight
                antialiasing: true
                radius: root.radius >= 0 ? root.radius : 4

                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop { position: 0.0; color: root._waveMix(0.0, lineBar._c, lineBar._hw) }
                    GradientStop { position: lineBar._p1; color: root._waveMix(lineBar._p1, lineBar._c, lineBar._hw) }
                    GradientStop { position: lineBar._p2; color: root._waveMix(lineBar._p2, lineBar._c, lineBar._hw) }
                    GradientStop { position: lineBar._p3; color: root._waveMix(lineBar._p3, lineBar._c, lineBar._hw) }
                    GradientStop { position: 1.0; color: root._waveMix(1.0, lineBar._c, lineBar._hw) }
                }
            }
        }
    }
}
