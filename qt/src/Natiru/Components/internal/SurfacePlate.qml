pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Unified single-pass SDF plate shared by containers, form triggers, overlays, and segmented groups.
 * Supports per-corner radii, per-edge borders, and an optional top highlight without CPU tessellation;
 * falls back to native Qt 6.7+ per-corner Rectangle on the software scene graph backend */
Item {
    id: root

    property color fillColor: Theme.surfaceColor
    /* Interaction tint composited source-over on top of fillColor inside the same SDF pass; alpha 0 disables it */
    property color overlayColor: Theme.withAlpha(Theme.textColor, 0)
    property color borderColor: Theme.hairline
    property real borderWidth: Theme.hairlineWidth
    property bool showBorder: true
    property real radius: Theme.radiusMedium
    property real topLeftRadius: -1
    property real topRightRadius: -1
    property real bottomRightRadius: -1
    property real bottomLeftRadius: -1
    property bool topSheen: false
    property color sheenColor: Theme.topHighlight
    property bool flatLeft: false
    property bool flatRight: false
    property bool flatTop: false
    property bool flatBottom: false
    property bool drawTop: true
    property bool drawRight: true
    property bool drawBottom: true
    property bool drawLeft: true

    property color _animFill: root.fillColor
    property color _animOverlay: root.overlayColor
    property color _animBorder: root.borderColor

    Behavior on _animFill {
        enabled: !Theme.paletteTransitioning
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _animOverlay {
        enabled: !Theme.paletteTransitioning
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on _animBorder {
        enabled: !Theme.paletteTransitioning
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }

    readonly property bool _software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property real _dpr: Math.max(1.0, Screen.devicePixelRatio)
    readonly property real _px: 1.0 / root._dpr
    readonly property real _rTL: root.topLeftRadius >= 0 ? root.topLeftRadius
        : ((root.flatLeft || root.flatTop) ? 0 : root.radius)
    readonly property real _rTR: root.topRightRadius >= 0 ? root.topRightRadius
        : ((root.flatRight || root.flatTop) ? 0 : root.radius)
    readonly property real _rBR: root.bottomRightRadius >= 0 ? root.bottomRightRadius
        : ((root.flatRight || root.flatBottom) ? 0 : root.radius)
    readonly property real _rBL: root.bottomLeftRadius >= 0 ? root.bottomLeftRadius
        : ((root.flatLeft || root.flatBottom) ? 0 : root.radius)
    readonly property bool _hasBorder: root.showBorder && root.borderWidth > 0 && root._animBorder.a > 0.001
    // Rounded SDF strokes below 1 logical px split 50/50 across 2 rows at fractional DPI (e.g. 125%), dimming straight edges vs corners
    readonly property real _bw: root._hasBorder ? Math.max(root.borderWidth, 1.0) : 0
    readonly property bool _sheenActive: root.topSheen
        && !root.flatLeft && !root.flatRight && !root.flatTop
        && root.width > root._rTL + root._rTR + 4

    Accessible.ignored: true

    ShaderEffect {
        anchors.fill: parent
        visible: !root._software && root.width > 0 && root.height > 0
        fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/surface_plate.frag.qsb"

        property size u_size: Qt.size(root.width, root.height)
        property vector4d u_radii: Qt.vector4d(root._rBR, root._rTR, root._rBL, root._rTL)
        property vector4d u_borderWidths: Qt.vector4d(
            root.drawLeft ? root._bw : 0,
            root.drawTop ? root._bw : 0,
            root.drawRight ? root._bw : 0,
            root.drawBottom ? root._bw : 0
        )
        property color u_fillColor: root._animFill
        property color u_overlayColor: root._animOverlay
        property color u_borderColor: root._animBorder
        property color u_sheenColor: root._sheenActive ? root.sheenColor : "transparent"
        property real u_dpr: root._dpr
    }

    Rectangle {
        anchors.fill: parent
        visible: root._software
        antialiasing: true
        color: root._animFill
        topLeftRadius: root._rTL
        topRightRadius: root._rTR
        bottomRightRadius: root._rBR
        bottomLeftRadius: root._rBL
        border.width: root._hasBorder ? root.borderWidth : 0
        border.color: root._animBorder

        Rectangle {
            anchors.fill: parent
            visible: root._animOverlay.a > 0.001
            antialiasing: true
            color: root._animOverlay
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomRightRadius: parent.bottomRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
        }
    }
}
