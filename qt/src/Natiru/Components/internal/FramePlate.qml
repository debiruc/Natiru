pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

/* Shared pixel-snapped CurveRenderer rounded frame for Input, TextArea, and future form controls.
 * Snaps 1-physical-pixel strokes onto window pixel centers so borders stay sharp and uniform at 125%/150% DPI */
Item {
    id: root

    property color fillColor: "transparent"
    property color borderColor: "transparent"
    property real radius: Theme.radiusMedium
    property bool topSheen: false
    property color sheenColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.055)
        : Theme.withAlpha(Theme.overlayTint, 0.028)
    property bool flatLeft: false
    property bool flatRight: false
    property bool flatTop: false
    property bool flatBottom: false
    property bool drawTop: true
    property bool drawRight: true
    property bool drawBottom: true
    property bool drawLeft: true

    property real _winX: 0
    property real _winY: 0

    readonly property real _dpr: Math.max(1.0, Screen.devicePixelRatio)
    readonly property real _px: 1.0 / root._dpr
    readonly property bool _hasStroke: root.borderColor.a > 0

    function syncWindowOrigin() {
        if (!root.Window.window)
            return;
        const origin = root.mapToItem(null, 0, 0);
        if (Math.abs(origin.x - root._winX) > 1e-4)
            root._winX = origin.x;
        if (Math.abs(origin.y - root._winY) > 1e-4)
            root._winY = origin.y;
    }

    function _snappedBounds(w: real, h: real, ox: real, oy: real, dpr: real,
                            insetT: bool, insetR: bool, insetB: bool, insetL: bool): var {
        const x0 = (Math.round(ox * dpr) + (insetL ? 0.5 : 0)) / dpr - ox;
        const y0 = (Math.round(oy * dpr) + (insetT ? 0.5 : 0)) / dpr - oy;
        const x1 = (Math.round((ox + w) * dpr) - (insetR ? 0.5 : 0)) / dpr - ox;
        const y1 = (Math.round((oy + h) * dpr) - (insetB ? 0.5 : 0)) / dpr - oy;
        return { x0: x0, y0: y0, x1: x1, y1: y1 };
    }

    function _buildFillPath(w: real, h: real, ox: real, oy: real, dpr: real, r: real, hasStroke: bool,
                            dT: bool, dR: bool, dB: bool, dL: bool,
                            fL: bool, fR: bool, fT: bool, fB: bool): string {
        if (w <= 0 || h <= 0)
            return "";
        const b = root._snappedBounds(w, h, ox, oy, dpr, hasStroke && dT, hasStroke && dR, hasStroke && dB, hasStroke && dL);
        if (b.x1 <= b.x0 || b.y1 <= b.y0)
            return "";
        const half = hasStroke ? 0.5 / dpr : 0;
        const maxR = Math.max(0, Math.min((b.x1 - b.x0) * 0.5, (b.y1 - b.y0) * 0.5));
        const rBase = Math.max(0, r - half);
        const rTL = (fL || fT) ? 0 : Math.min(rBase, maxR);
        const rTR = (fR || fT) ? 0 : Math.min(rBase, maxR);
        const rBR = (fR || fB) ? 0 : Math.min(rBase, maxR);
        const rBL = (fL || fB) ? 0 : Math.min(rBase, maxR);
        let d = "M " + (b.x0 + rTL) + " " + b.y0 + " L " + (b.x1 - rTR) + " " + b.y0;
        if (rTR > 0)
            d += " A " + rTR + " " + rTR + " 0 0 1 " + b.x1 + " " + (b.y0 + rTR);
        d += " L " + b.x1 + " " + (b.y1 - rBR);
        if (rBR > 0)
            d += " A " + rBR + " " + rBR + " 0 0 1 " + (b.x1 - rBR) + " " + b.y1;
        d += " L " + (b.x0 + rBL) + " " + b.y1;
        if (rBL > 0)
            d += " A " + rBL + " " + rBL + " 0 0 1 " + b.x0 + " " + (b.y1 - rBL);
        d += " L " + b.x0 + " " + (b.y0 + rTL);
        if (rTL > 0)
            d += " A " + rTL + " " + rTL + " 0 0 1 " + (b.x0 + rTL) + " " + b.y0;
        return d + " Z";
    }

    function _buildStrokePath(w: real, h: real, ox: real, oy: real, dpr: real, r: real,
                              dT: bool, dR: bool, dB: bool, dL: bool,
                              fL: bool, fR: bool, fT: bool, fB: bool): string {
        if (w <= 0 || h <= 0 || (!dT && !dR && !dB && !dL))
            return "";
        const b = root._snappedBounds(w, h, ox, oy, dpr, dT, dR, dB, dL);
        if (b.x1 <= b.x0 || b.y1 <= b.y0)
            return "";
        const half = 0.5 / dpr;
        const maxR = Math.max(0, Math.min((b.x1 - b.x0) * 0.5, (b.y1 - b.y0) * 0.5));
        const rBase = Math.max(0, r - half);
        const rTL = (fL || fT) ? 0 : Math.min(rBase, maxR);
        const rTR = (fR || fT) ? 0 : Math.min(rBase, maxR);
        const rBR = (fR || fB) ? 0 : Math.min(rBase, maxR);
        const rBL = (fL || fB) ? 0 : Math.min(rBase, maxR);

        if (dT && dR && dB && dL) {
            let closed = "M " + (b.x0 + rTL) + " " + b.y0 + " L " + (b.x1 - rTR) + " " + b.y0;
            if (rTR > 0)
                closed += " A " + rTR + " " + rTR + " 0 0 1 " + b.x1 + " " + (b.y0 + rTR);
            closed += " L " + b.x1 + " " + (b.y1 - rBR);
            if (rBR > 0)
                closed += " A " + rBR + " " + rBR + " 0 0 1 " + (b.x1 - rBR) + " " + b.y1;
            closed += " L " + (b.x0 + rBL) + " " + b.y1;
            if (rBL > 0)
                closed += " A " + rBL + " " + rBL + " 0 0 1 " + b.x0 + " " + (b.y1 - rBL);
            closed += " L " + b.x0 + " " + (b.y0 + rTL);
            if (rTL > 0)
                closed += " A " + rTL + " " + rTL + " 0 0 1 " + (b.x0 + rTL) + " " + b.y0;
            return closed + " Z";
        }

        const edges = [
            { on: dT, sx: b.x0 + rTL, sy: b.y0, ex: b.x1 - rTR, ey: b.y0, cr: rTR, ax: b.x1, ay: b.y0 + rTR },
            { on: dR, sx: b.x1, sy: b.y0 + rTR, ex: b.x1, ey: b.y1 - rBR, cr: rBR, ax: b.x1 - rBR, ay: b.y1 },
            { on: dB, sx: b.x1 - rBR, sy: b.y1, ex: b.x0 + rBL, ey: b.y1, cr: rBL, ax: b.x0, ay: b.y1 - rBL },
            { on: dL, sx: b.x0, sy: b.y1 - rBL, ex: b.x0, ey: b.y0 + rTL, cr: rTL, ax: b.x0 + rTL, ay: b.y0 }
        ];

        let start = 0;
        for (let i = 0; i < 4; ++i) {
            if (edges[i].on && !edges[(i + 3) % 4].on) {
                start = i;
                break;
            }
        }

        let d = "";
        let penDown = false;
        for (let k = 0; k < 4; ++k) {
            const idx = (start + k) % 4;
            const e = edges[idx];
            if (!e.on) {
                penDown = false;
                continue;
            }
            if (!penDown) {
                d += (d.length > 0 ? " " : "") + "M " + e.sx + " " + e.sy;
                penDown = true;
            }
            d += " L " + e.ex + " " + e.ey;
            if (e.cr > 0 && edges[(idx + 1) % 4].on)
                d += " A " + e.cr + " " + e.cr + " 0 0 1 " + e.ax + " " + e.ay;
        }
        return d;
    }

    Accessible.ignored: true

    Component.onCompleted: Qt.callLater(root.syncWindowOrigin)
    onXChanged: root.syncWindowOrigin()
    onYChanged: root.syncWindowOrigin()
    onWidthChanged: root.syncWindowOrigin()
    onHeightChanged: root.syncWindowOrigin()
    onVisibleChanged: {
        if (visible)
            Qt.callLater(root.syncWindowOrigin);
    }
    Window.onWindowChanged: Qt.callLater(root.syncWindowOrigin)
    Window.onVisibilityChanged: Qt.callLater(root.syncWindowOrigin)

    Connections {
        target: root.Window.window

        function onWidthChanged() {
            Qt.callLater(root.syncWindowOrigin);
        }

        function onHeightChanged() {
            Qt.callLater(root.syncWindowOrigin);
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fillColor
            strokeColor: "transparent"
            strokeWidth: -1

            Behavior on fillColor {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }

            PathSvg {
                path: root._buildFillPath(
                    root.width, root.height, root._winX, root._winY, root._dpr, root.radius, root._hasStroke,
                    root.drawTop, root.drawRight, root.drawBottom, root.drawLeft,
                    root.flatLeft, root.flatRight, root.flatTop, root.flatBottom)
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.borderColor
            strokeWidth: root._hasStroke ? root._px : -1
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin

            Behavior on strokeColor {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }

            PathSvg {
                path: root._buildStrokePath(
                    root.width, root.height, root._winX, root._winY, root._dpr, root.radius,
                    root.drawTop, root.drawRight, root.drawBottom, root.drawLeft,
                    root.flatLeft, root.flatRight, root.flatTop, root.flatBottom)
            }
        }
    }

    Rectangle {
        visible: root.topSheen && root.width > root.radius * 2 + 4
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root.flatLeft ? 0 : root.radius
        anchors.rightMargin: root.flatRight ? 0 : root.radius
        anchors.topMargin: root._px
        height: root._px
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.16; color: root.sheenColor }
            GradientStop { position: 0.84; color: root.sheenColor }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
