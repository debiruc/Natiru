pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Single-pass SDF skeleton placeholder: the fragment shader clips Rounded, Text, Circle and Pill
 * silhouettes analytically (no layer FBO, no per-frame JS gradients) and sweeps one tilted highlight
 * wave whose crest stays synchronized across multi-line bars via a width-scaled phase coordinate
 * On the software scene graph the ShaderEffect is hidden and a static tinted Rectangle stands in */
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
    property color baseColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.065)
        : Theme.withAlpha(Theme.overlayTint, 0.088)
    property color peakColor: Theme.isDark
        ? Theme.withAlpha(Theme.overlayTint, 0.175)
        : Theme.withAlpha(Theme.overlayTint, 0.015)

    readonly property bool _software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property bool _multiLine: root.lines > 1
    readonly property real _singleRadius: {
        if (root.radius >= 0)
            return root.radius;
        if (root.shape === Skeleton.Circle || root.shape === Skeleton.Pill)
            return Math.min(root.width, root.height) * 0.5;
        if (root.shape === Skeleton.Text)
            return 4;
        return Theme.radiusMedium;
    }

    property real _phase: 0.0

    readonly property real _phaseSpan: 1.0
    readonly property real _bandWidth: 0.30
    readonly property real _tilt: 0.22

    NumberAnimation {
        target: root
        property: "_phase"
        from: 0.0
        to: 1.0
        duration: 1550
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
        running: root.animated && root.visible && !root._software
    }

    implicitWidth: root.shape === Skeleton.Circle ? 40 : 180
    implicitHeight: root._multiLine
        ? (root.lines * root.lineHeight + Math.max(0, root.lines - 1) * root.lineSpacing)
        : (root.shape === Skeleton.Circle ? 40 : (root.shape === Skeleton.Text ? root.lineHeight : 32))
    Accessible.ignored: true

    ShaderEffect {
        anchors.fill: parent
        visible: !root._multiLine && !root._software
        fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/skeleton_shimmer.frag.qsb"

        // Property names must match the uniform names in skeleton_shimmer.frag
        property size u_size: Qt.size(root.width, root.height)
        property color u_baseColor: root.baseColor
        property color u_peakColor: root.animated ? root.peakColor : root.baseColor
        property real u_radius: root._singleRadius
        property real u_phase: root._phase
        property real u_phaseSpan: root._phaseSpan
        property real u_phaseOffset: 0.0
        property real u_tilt: root._tilt
        property real u_bandWidth: root._bandWidth
        property real u_widthScale: 1.0
    }

    Rectangle {
        anchors.fill: parent
        visible: !root._multiLine && root._software
        antialiasing: true
        radius: root._singleRadius
        color: root.baseColor
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        visible: root._multiLine
        spacing: root.lineSpacing

        Repeater {
            model: root._multiLine ? root.lines : 0

            Item {
                id: lineBar

                required property int index

                readonly property bool isLast: index === root.lines - 1
                readonly property real barWidth: Math.max(24, root.width * (isLast ? Math.max(0.15, Math.min(1.0, root.lastLineWidth)) : 1.0))
                readonly property real lineRadius: root.radius >= 0 ? root.radius : 4
                // Maps the bar-local texture coordinate onto the root-width wave so every line crests in lockstep
                readonly property real waveScale: root.width > 0 ? root.width / Math.max(1, barWidth) : 1.0

                width: barWidth
                height: root.lineHeight

                ShaderEffect {
                    anchors.fill: parent
                    visible: !root._software
                    fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/skeleton_shimmer.frag.qsb"

                    property size u_size: Qt.size(lineBar.width, lineBar.height)
                    property color u_baseColor: root.baseColor
                    property color u_peakColor: root.animated ? root.peakColor : root.baseColor
                    property real u_radius: lineBar.lineRadius
                    property real u_phase: root._phase
                    property real u_phaseSpan: root._phaseSpan
                    property real u_phaseOffset: 0.0
                    property real u_tilt: root._tilt
                    property real u_bandWidth: root._bandWidth
                    property real u_widthScale: lineBar.waveScale
                }

                Rectangle {
                    anchors.fill: parent
                    visible: root._software
                    antialiasing: true
                    radius: lineBar.lineRadius
                    color: root.baseColor
                }
            }
        }
    }
}
