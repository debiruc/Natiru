pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

// Vector loading spinner with optional track ring, tone presets, and trailing or bottom label
Item {
    id: root

    enum Size {
        XS,
        SM,
        MD,
        LG
    }

    enum Tone {
        Accent,
        Neutral,
        Muted
    }

    enum LabelPosition {
        Trailing,
        Bottom
    }

    property int size: Spinner.MD
    property real customSize: -1
    property int tone: Spinner.Accent
    property color color: "transparent"
    property real strokeWidth: -1
    property bool showTrack: true
    property bool running: true
    property string text: ""
    property int labelPosition: Spinner.Trailing

    readonly property real _diameter: root.customSize > 0
        ? root.customSize
        : Theme.components.spinnerDiameter(root.size)
    readonly property real _stroke: root.strokeWidth > 0
        ? root.strokeWidth
        : Math.max(Theme.components.spinnerMinStroke, root._diameter * Theme.components.spinnerStroke)
    readonly property color _resolvedColor: {
        if (root.color.a > 0)
            return root.color;
        if (root.tone === Spinner.Neutral)
            return Theme.textColor;
        if (root.tone === Spinner.Muted)
            return Theme.mutedTextColor;
        return Theme.accentColor;
    }
    readonly property bool _vertical: root.labelPosition === Spinner.Bottom && root.text.length > 0
    readonly property int _gap: Theme.components.spinnerGap(root.size)
    readonly property int _fontSize: root.size === Spinner.LG ? Theme.fontSizeBase
        : (root.size === Spinner.XS ? Theme.fontSizeMicro : Theme.fontSizeSmall)

    implicitWidth: root._vertical
        ? Math.max(root._diameter, labelText.implicitWidth)
        : (root._diameter + (root.text.length > 0 ? root._gap + labelText.implicitWidth : 0))
    implicitHeight: root._vertical
        ? (root._diameter + root._gap + labelText.implicitHeight)
        : Math.max(root._diameter, root.text.length > 0 ? labelText.implicitHeight : 0)
    Accessible.role: Accessible.ProgressBar
    Accessible.name: root.text.length > 0 ? root.text : qsTr("Loading")

    Item {
        id: ringBox

        width: root._diameter
        height: root._diameter
        x: root._vertical ? Math.round((root.width - width) * 0.5) : 0
        y: root._vertical ? 0 : Math.round((root.height - height) * 0.5)

        Shape {
            anchors.fill: parent
            visible: root.showTrack
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Theme.withAlpha(root._resolvedColor, Theme.components.spinnerTrackAlpha)
                strokeWidth: root._stroke
                fillColor: "transparent"

                PathAngleArc {
                    centerX: ringBox.width * 0.5
                    centerY: ringBox.height * 0.5
                    radiusX: Math.max(1, (ringBox.width - root._stroke) * 0.5)
                    radiusY: Math.max(1, (ringBox.height - root._stroke) * 0.5)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        SpinnerArc {
            size: root._diameter
            color: root._resolvedColor
            strokeWidth: root._stroke
            sweepAngle: Theme.components.spinnerSweep
            duration: Theme.components.spinnerDuration
            running: root.running && root.visible
        }
    }

    Text {
        id: labelText

        visible: root.text.length > 0
        text: root.text
        color: Theme.mutedTextColor
        x: root._vertical ? Math.round((root.width - width) * 0.5) : (root._diameter + root._gap)
        y: root._vertical ? (root._diameter + root._gap) : Math.round((root.height - height) * 0.5)
        font.family: Theme.fontFamily
        font.pixelSize: root._fontSize
        renderType: Text.QtRendering
    }
}
