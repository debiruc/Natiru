pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

Item {
    id: root

    property int size: Theme.components.iconSize
    property color color: Theme.textColor
    property real strokeWidth: Math.max(Theme.components.spinnerInlineMinStroke, size * Theme.components.spinnerInlineStroke)
    property real sweepAngle: Theme.components.spinnerInlineSweep
    // Indeterminate spin speed; 0 disables rotation for determinate rings driven by sweepAngle
    property int duration: Theme.components.spinnerInlineDuration
    property bool running: true

    implicitWidth: root.size
    implicitHeight: root.size
    Accessible.ignored: true

    Shape {
        id: arc

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            // A zero-length arc still draws a round cap dot, so an empty sweep hides the path instead
            strokeColor: root.sweepAngle > 0.1 ? root.color : "transparent"
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width * 0.5
                centerY: root.height * 0.5
                radiusX: Math.max(1, (root.width - root.strokeWidth) * 0.5)
                radiusY: Math.max(1, (root.height - root.strokeWidth) * 0.5)
                startAngle: -90
                sweepAngle: root.sweepAngle
            }
        }

        RotationAnimator on rotation {
            from: 0
            to: 360
            duration: Math.max(1, root.duration)
            loops: Animation.Infinite
            running: root.running && root.visible && root.duration > 0
        }
    }

    // Determinate rings drive sweepAngle from the start position, so a stale spin offset would shift the arc
    onRunningChanged: {
        if (!root.running)
            arc.rotation = 0;
    }
    onDurationChanged: {
        if (root.duration <= 0)
            arc.rotation = 0;
    }
}
