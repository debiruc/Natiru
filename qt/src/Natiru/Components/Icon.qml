pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Item {
    id: root

    property int code: 0
    property string glyph: ""
    property string fontFamily: Theme.iconFontFamily
    property url source
    property int size: Theme.components.iconSize
    property color color: Theme.textColor

    readonly property string _effectiveGlyph: root.glyph.length > 0
        ? root.glyph
        : (root.code > 0 ? String.fromCharCode(root.code) : "")
    readonly property bool _useGlyph: root._effectiveGlyph.length > 0 && root.fontFamily.length > 0
    readonly property bool _useImage: !root._useGlyph && root.source.toString().length > 0

    implicitWidth: root.size
    implicitHeight: root.size
    Accessible.ignored: true

    Text {
        anchors.centerIn: parent
        visible: root._useGlyph
        text: root._effectiveGlyph
        color: root.color
        font.family: root.fontFamily
        font.pixelSize: root.size
        renderType: Text.QtRendering

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root._useImage
        sourceComponent: Component {
            Image {
                readonly property real dpr: Math.max(1.0, Screen.devicePixelRatio)

                source: root.source
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                sourceSize.width: Math.max(1, Math.round(root.size * dpr))
                sourceSize.height: Math.max(1, Math.round(root.size * dpr))
            }
        }
    }
}
