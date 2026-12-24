pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Item {
    id: root

    property string text: ""
    property int size: Button.SM
    property int iconCode: 0
    property url iconSource
    property bool pill: false
    property real radius: -1

    readonly property string natiruGroupSlot: "text"
    property bool _flatLeft: false
    property bool _flatRight: false
    property bool _flatTop: false
    property bool _flatBottom: false
    property bool _hideLeftBorder: false
    property bool _hideRightBorder: false
    property bool _hideTopBorder: false
    property bool _hideBottomBorder: false

    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property int _targetHeight: root.size === Button.LG ? 40
        : (root.size === Button.MD ? 34 : (root.size === Button.XS ? 24 : 28))
    readonly property int _iconSize: root.size === Button.LG ? 16
        : (root.size === Button.MD ? 15 : (root.size === Button.XS ? 12 : 14))
    readonly property int _fontSize: root.size === Button.LG ? Theme.fontSizeBase
        : (root.size === Button.MD ? Theme.fontSizeMedium
           : (root.size === Button.XS ? Theme.fontSizeMicro : Theme.fontSizeSmall))
    readonly property int _hPad: root.size === Button.LG ? 14
        : (root.size === Button.MD ? 12 : (root.size === Button.XS ? 8 : 10))
    readonly property real _baseRadius: root.pill
        ? root.height * 0.5
        : (root.radius >= 0 ? root.radius
           : (root.size === Button.MD || root.size === Button.LG ? Theme.radiusMedium : Theme.radiusSmall))
    readonly property color _borderColor: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.13 : 0.15)

    implicitHeight: root._targetHeight
    implicitWidth: contentRow.implicitWidth + root._hPad * 2
    Accessible.role: Accessible.StaticText
    Accessible.name: root.text

    SurfacePlate {
        anchors.fill: parent
        fillColor: Theme.fillFaint
        borderColor: root._borderColor
        radius: root._baseRadius
        flatLeft: root._flatLeft
        flatRight: root._flatRight
        flatTop: root._flatTop
        flatBottom: root._flatBottom
        drawLeft: !root._hideLeftBorder
        drawRight: !root._hideRightBorder
        drawTop: !root._hideTopBorder
        drawBottom: !root._hideBottomBorder
    }

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theme.spacingSmall

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root._hasIcon
            code: root.iconCode
            source: root.iconSource
            size: root._iconSize
            color: Theme.mutedTextColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text.length > 0
            text: root.text
            color: Theme.mutedTextColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            font.weight: Font.Medium
            renderType: Text.QtRendering

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }
}
