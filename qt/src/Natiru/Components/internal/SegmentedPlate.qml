pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Joined-button plate for Button and ButtonGroupText: uniform-radius surfaces clipped on flat
 * inner edges so spliced siblings stay flush without Qt's per-corner tessellation seams at fractional DPI.
 * Fill and border live in separate clipped layers so the fill can extend under a hidden shared seam */
Item {
    id: root

    property color fillColor: "transparent"
    property color borderColor: "transparent"
    property real radius: Theme.radiusMedium
    property bool flatLeft: false
    property bool flatRight: false
    property bool flatTop: false
    property bool flatBottom: false
    property bool hideLeftBorder: false
    property bool hideRightBorder: false
    property bool hideTopBorder: false
    property bool hideBottomBorder: false
    // Checked group items keep their left seam visible as a separator
    property bool showLeftSeam: false
    property bool showTopSeam: false
    property bool showBorder: true

    readonly property bool _allFlat: (root.flatLeft && root.flatRight) || (root.flatTop && root.flatBottom)
    readonly property real _effectiveRadius: root._allFlat ? 0 : root.radius
    readonly property bool _clipPlate: root.flatLeft || root.flatRight || root.flatTop || root.flatBottom
    readonly property bool _clipStroke: root._clipPlate || root.hideLeftBorder || root.hideRightBorder
        || root.hideTopBorder || root.hideBottomBorder
    readonly property real _fillExtendL: root.flatLeft && !root._allFlat ? root.radius : 0
    readonly property real _fillExtendR: root.flatRight && !root._allFlat ? root.radius : 0
    readonly property real _fillExtendT: root.flatTop && !root._allFlat ? root.radius : 0
    readonly property real _fillExtendB: root.flatBottom && !root._allFlat ? root.radius : 0

    Item {
        anchors.fill: parent
        clip: root._clipPlate

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -root._fillExtendL
            anchors.rightMargin: -root._fillExtendR
            anchors.topMargin: -root._fillExtendT
            anchors.bottomMargin: -root._fillExtendB
            antialiasing: true
            color: root.fillColor
            radius: root._effectiveRadius

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.showBorder && root.borderColor.a > 0
        clip: root._clipStroke

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -(root._fillExtendL > 0 ? root._fillExtendL : (root.hideLeftBorder && !root.showLeftSeam ? 1 : 0))
            anchors.rightMargin: -(root._fillExtendR > 0 ? root._fillExtendR : (root.hideRightBorder ? 1 : 0))
            anchors.topMargin: -(root._fillExtendT > 0 ? root._fillExtendT : (root.hideTopBorder && !root.showTopSeam ? 1 : 0))
            anchors.bottomMargin: -(root._fillExtendB > 0 ? root._fillExtendB : (root.hideBottomBorder ? 1 : 0))
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: root.borderColor
            radius: root._effectiveRadius

            Behavior on border.color {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Straight hairline rules restore visible seams on edges flattened by uniform-radius clipping
        Rectangle {
            visible: root._fillExtendR > 0 && !root.hideRightBorder
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: Theme.hairlineWidth
            anchors.bottomMargin: Theme.hairlineWidth
            width: Theme.hairlineWidth
            color: root.borderColor
        }

        Rectangle {
            visible: root._fillExtendL > 0 && (!root.hideLeftBorder || root.showLeftSeam)
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: Theme.hairlineWidth
            anchors.bottomMargin: Theme.hairlineWidth
            width: Theme.hairlineWidth
            color: root.borderColor
        }

        Rectangle {
            visible: root._fillExtendB > 0 && !root.hideBottomBorder
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.hairlineWidth
            anchors.rightMargin: Theme.hairlineWidth
            height: Theme.hairlineWidth
            color: root.borderColor
        }

        Rectangle {
            visible: root._fillExtendT > 0 && (!root.hideTopBorder || root.showTopSeam)
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.hairlineWidth
            anchors.rightMargin: Theme.hairlineWidth
            height: Theme.hairlineWidth
            color: root.borderColor
        }
    }
}
