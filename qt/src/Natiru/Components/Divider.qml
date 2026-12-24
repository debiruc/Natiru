pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Rectangle {
    id: root

    enum Orientation {
        Horizontal,
        Vertical
    }

    property int orientation: Divider.Horizontal

    color: Theme.hairline
    implicitWidth: root.orientation === Divider.Vertical ? Theme.hairlineWidth : 16
    implicitHeight: root.orientation === Divider.Horizontal ? Theme.hairlineWidth : 16
    Accessible.ignored: true

    Behavior on color {
        enabled: !Theme.paletteTransitioning
        ColorAnimation {
            duration: Theme.durationFast
            easing.type: Easing.OutCubic
        }
    }
}
