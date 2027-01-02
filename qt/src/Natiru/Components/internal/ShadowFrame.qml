pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Analytical rounded-rect elevation shadow from the frost_shadow.frag shader: Gaussian falloff computed
 * in the fragment shader and masked outside the card silhouette, so no solid core band appears under the plate */
Item {
    id: root

    property real radius: Theme.radiusCard
    property int elevation: 1
    // Contact ring along the perimeter; opaque plates draw their own border so it stays off by default
    property real moat: 0.0
    // Per-caller multiplier over the elevation default; stacked cards dial it down so neighbouring halos do not pile up
    property real strength: 1.0
    property bool shadowVisible: true

    readonly property real _sigma: root.elevation >= 2 ? Theme.components.shadowHighSigma : Theme.components.shadowSigma
    readonly property real _pad: Math.ceil(root._sigma * 3.2)
    readonly property real _offsetY: root.elevation >= 2 ? Theme.components.shadowHighOffsetY : Theme.components.shadowOffsetY
    readonly property real _opacity: root.strength * (root.elevation >= 2
        ? Theme.components.shadowHighOpacity : Theme.components.shadowOpacity)

    readonly property real _dpr: Math.max(1.0, Screen.devicePixelRatio)

    ShaderEffect {
        id: shadow

        x: -root._pad
        y: -root._pad - Math.max(0, -root._offsetY)
        width: root.width + root._pad * 2
        height: root.height + root._pad * 2 + Math.abs(root._offsetY)
        visible: root.shadowVisible && root.width > 0 && root.height > 0
        fragmentShader: "qrc:/qt/qml/Natiru/Components/shaders/shadow.frag.qsb"

        property real u_w: root.width
        property real u_h: root.height
        property real u_pad: root._pad
        property real u_offsetY: root._offsetY
        property real u_radius: root.radius
        property real u_sigma: root._sigma
        property real u_opacity: root._opacity
        property real u_px: 1.0 / root._dpr
        property real u_moat: root.moat
    }
}
