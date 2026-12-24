pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Item {
    id: root

    enum Orientation {
        Auto,
        Vertical,
        Horizontal
    }

    property int orientation: ButtonGroupSeparator.Auto
    property color color: Theme.hairlineStrong

    readonly property string natiruGroupSlot: "separator"
    property int _groupOrientation: ButtonGroupSeparator.Vertical

    readonly property bool _isVertical: (root.orientation === ButtonGroupSeparator.Auto
        ? root._groupOrientation : root.orientation) === ButtonGroupSeparator.Vertical
    readonly property real _lineThickness: 1.0 / Math.max(1.0, Screen.devicePixelRatio)

    // Zero layout footprint keeps adjacent buttons flush while the 1-physical-pixel rule floats over the seam
    implicitWidth: root._isVertical ? 0 : 16
    implicitHeight: root._isVertical ? 16 : 0
    z: 2.5
    Accessible.ignored: true

    Rectangle {
        anchors.centerIn: parent
        width: root._isVertical ? root._lineThickness : root.width
        height: root._isVertical ? root.height : root._lineThickness
        color: root.color

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }
}
