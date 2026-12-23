pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Photo slot clipped to a rounded rectangle or circle by an analytical SDF fragment shader.
 * Mirrors Image's source/fillMode/sourceSize/asynchronous/status surface so callers swap Canvas
 * clipping for a single GPU pass that stays crisp on fractional DPI and re-clips live when radius changes.
 * On the software scene graph (which does not draw ShaderEffect) the unclipped photo is shown instead */
Item {
    id: root

    property url source
    property real radius: Theme.radiusMedium
    property int fillMode: Image.PreserveAspectCrop
    property size sourceSize: Qt.size(0, 0)
    property bool asynchronous: false
    property bool imageSmooth: true
    property bool mipmap: false

    readonly property bool _software: GraphicsInfo.api === GraphicsInfo.Software
    readonly property int status: photoImage.status
    readonly property int implicitSourceWidth: photoImage.implicitWidth
    readonly property int implicitSourceHeight: photoImage.implicitHeight

    readonly property int _mode: root.fillMode === Image.Stretch ? 0
        : (root.fillMode === Image.PreserveAspectCrop ? 1
           : (root.fillMode === Image.PreserveAspectFit ? 2 : 3))
    readonly property real _clampRadius: Math.max(0, Math.min(root.radius, Math.min(width, height) * 0.5))

    Image {
        id: photoImage

        anchors.fill: parent
        visible: root._software
        asynchronous: root.asynchronous
        cache: true
        smooth: root.imageSmooth
        mipmap: root.mipmap
        fillMode: root.fillMode
        source: root.source
        sourceSize: root.sourceSize
    }

    ShaderEffect {
        anchors.fill: parent
        visible: !root._software && photoImage.status === Image.Ready
        fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/rounded_image.frag.qsb"

        // Property names must match the uniform names in rounded_image.frag
        property variant u_source: photoImage
        property real u_sizeW: root.width
        property real u_sizeH: root.height
        property real u_radius: root._clampRadius
        property real u_srcW: root.implicitSourceWidth
        property real u_srcH: root.implicitSourceHeight
        property int u_fillMode: root._mode
        property int u_hasSource: photoImage.status === Image.Ready
            && root.implicitSourceWidth > 0 && root.implicitSourceHeight > 0 ? 1 : 0
    }
}
