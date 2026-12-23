pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Text whose glyphs carry a tilted highlight sweep rendered by a layer effect shader
 * The shader masks the band with the glyph coverage, so empty cells stay fully transparent
 * Layering and animation only run while sweeping on a non-software scene graph, keeping static text zero-FBO */
Item {
    id: root

    property string text: ""
    property bool running: true
    property color color: Theme.textColor
    property color shimmerColor: Theme.isDark ? Theme.brightTextColor : Theme.accentColor
    property int duration: 1400
    property real bandWidth: 0.28
    property real tilt: 0.22
    property font font: Qt.font({
        family: Theme.fontFamily,
        pixelSize: Theme.fontSizeMedium
    })
    property int renderType: Text.QtRendering
    property int elide: Text.ElideNone
    property int wrapMode: Text.NoWrap
    property int horizontalAlignment: Text.AlignLeft
    property int verticalAlignment: Text.AlignTop
    property int maximumLineCount: 0
    property int textFormat: Text.PlainText

    readonly property bool _software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property bool _sweeping: root.running && root.visible && root.text.length > 0 && !root._software
    property real _phase: 0.0

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight

    Text {
        id: label

        x: 0
        y: 0
        width: root.width
        height: root.height
        text: root.text
        color: root.color
        font: root.font
        renderType: root.renderType
        elide: root.elide
        wrapMode: root.wrapMode
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        maximumLineCount: root.maximumLineCount
        textFormat: root.textFormat

        layer.enabled: root._sweeping
        layer.smooth: true
        layer.effect: ShaderEffect {
            // Property names must match the uniform names in text_shimmer.frag
            property size u_size: Qt.size(label.width, label.height)
            property color u_shimmerColor: root.shimmerColor
            property real u_phase: root._phase
            property real u_bandWidth: root.bandWidth
            property real u_tilt: root.tilt
            fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/text_shimmer.frag.qsb"
        }
    }

    NumberAnimation {
        target: root
        property: "_phase"
        from: 0.0
        to: 1.0
        duration: Math.max(1, root.duration)
        loops: Animation.Infinite
        running: root._sweeping
    }
}
