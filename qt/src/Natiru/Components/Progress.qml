pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Natiru.Core

// Determinate and indeterminate progress indicator supporting both linear Bar and circular Ring variants
Item {
    id: root

    enum Variant {
        Bar,
        Ring
    }

    enum Size {
        SM,
        MD,
        LG
    }

    enum Tone {
        Accent,
        Success,
        Warn,
        Danger,
        Info,
        Neutral
    }

    property real value: 0.0
    property real from: 0.0
    property real to: 100.0
    property bool indeterminate: false
    property int variant: Progress.Bar
    property int size: Progress.MD
    property int tone: Progress.Accent
    property string label: ""
    property bool showValue: false
    property var valueFormatter: null
    property bool animated: true

    readonly property bool _isRing: root.variant === Progress.Ring
    readonly property real _span: Math.max(1e-9, root.to - root.from)
    readonly property real _fraction: Math.max(0.0, Math.min(1.0, (root.value - root.from) / root._span))
    readonly property real _barHeight: Theme.components.progressBarHeight(root.size)
    readonly property real _ringSize: Theme.components.progressRingSize(root.size)
    readonly property real _ringStroke: Theme.components.progressRingStroke(root.size)
    readonly property bool _showBarHeader: !root._isRing && (root.label.length > 0 || (root.showValue && !root.indeterminate))

    readonly property string _formattedValue: {
        if (typeof root.valueFormatter === "function")
            return String(root.valueFormatter.call(root, root.value));
        return Math.round(root._fraction * 100) + "%";
    }

    readonly property color _trackColor: Theme.withAlpha(Theme.overlayTint, Theme.components.progressTrackAlpha)
    readonly property color _fillColor: {
        if (root.tone === Progress.Success)
            return Theme.successColor;
        if (root.tone === Progress.Warn)
            return Theme.warnColor;
        if (root.tone === Progress.Danger)
            return Theme.dangerColor;
        if (root.tone === Progress.Info)
            return Theme.infoColor;
        if (root.tone === Progress.Neutral)
            return Theme.textColor;
        return Theme.accentColor;
    }

    property real _displayFraction: root._fraction
    property real _indetPhase: -0.34

    Behavior on _displayFraction {
        enabled: root.animated
        NumberAnimation {
            duration: Theme.components.progressValueDuration
            easing.type: Easing.OutCubic
        }
    }

    NumberAnimation {
        target: root
        property: "_indetPhase"
        from: -0.34
        to: 1.0
        duration: Theme.components.progressIndeterminateDuration
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
        running: !root._isRing && root.indeterminate && root.visible
    }

    implicitWidth: root._isRing ? root._ringSize : Theme.components.progressMinWidth
    implicitHeight: root._isRing ? root._ringSize : barCol.implicitHeight
    Accessible.role: Accessible.ProgressBar
    Accessible.name: root.label.length > 0 ? root.label : root._formattedValue

    ColumnLayout {
        id: barCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !root._isRing
        spacing: Theme.components.progressColumnGap

        RowLayout {
            visible: root._showBarHeader
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            Text {
                Layout.fillWidth: true
                visible: root.label.length > 0
                text: root.label
                color: Theme.textColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                renderType: Text.QtRendering
            }

            Text {
                visible: root.showValue && !root.indeterminate
                text: root._formattedValue
                color: Theme.mutedTextColor
                font.family: Theme.monoFontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }

        Rectangle {
            id: barTrack

            Layout.fillWidth: true
            Layout.preferredHeight: root._barHeight
            antialiasing: true
            clip: true
            radius: root._barHeight * 0.5
            color: root._trackColor

            Rectangle {
                visible: !root.indeterminate
                x: 0
                y: 0
                width: Math.max(root._displayFraction > 0.001 ? root._barHeight : 0, barTrack.width * root._displayFraction)
                height: barTrack.height
                antialiasing: true
                radius: root._barHeight * 0.5
                color: root._fillColor
            }

            Rectangle {
                readonly property real _rawStart: root._indetPhase * barTrack.width
                readonly property real _rawEnd: _rawStart + Math.max(24, barTrack.width * 0.36)
                readonly property real _clampedStart: Math.max(0, _rawStart)
                readonly property real _clampedEnd: Math.min(barTrack.width, _rawEnd)

                visible: root.indeterminate && _clampedEnd > _clampedStart
                x: _clampedStart
                y: 0
                width: Math.max(0, _clampedEnd - _clampedStart)
                height: barTrack.height
                antialiasing: true
                radius: Math.min(width, height) * 0.5
                color: root._fillColor
            }
        }
    }

    Item {
        id: ringRoot

        anchors.centerIn: parent
        visible: root._isRing
        width: root._ringSize
        height: root._ringSize

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: root._trackColor
                strokeWidth: root._ringStroke
                fillColor: "transparent"

                PathAngleArc {
                    centerX: ringRoot.width * 0.5
                    centerY: ringRoot.height * 0.5
                    radiusX: Math.max(1, (ringRoot.width - root._ringStroke) * 0.5)
                    radiusY: Math.max(1, (ringRoot.height - root._ringStroke) * 0.5)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        SpinnerArc {
            anchors.fill: parent
            color: root._fillColor
            strokeWidth: root._ringStroke
            sweepAngle: root.indeterminate ? Theme.components.progressRingIndeterminateSweep : Math.max(0, Math.min(360, root._displayFraction * 360))
            duration: Theme.components.progressRingIndeterminateDuration
            running: root._isRing && root.indeterminate && root.visible
        }

        Text {
            anchors.centerIn: parent
            visible: root.showValue && !root.indeterminate && root.size !== Progress.SM
            text: root._formattedValue
            color: Theme.textColor
            font.family: Theme.monoFontFamily
            font.pixelSize: root.size === Progress.LG ? Theme.fontSizeSmall : Theme.fontSizeMicro
            font.weight: Font.Medium
            renderType: Text.QtRendering
        }
    }
}
