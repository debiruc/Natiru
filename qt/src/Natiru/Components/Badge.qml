pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Item {
    id: root

    enum Variant {
        Soft,
        Solid,
        Outline
    }

    enum Tone {
        Neutral,
        Accent,
        Success,
        Warn,
        Danger,
        Info
    }

    enum Size {
        SM,
        MD
    }

    property string text: ""
    property int variant: Badge.Soft
    property int tone: Badge.Neutral
    property int size: Badge.MD
    property bool pill: true
    property bool dot: false
    property bool mono: false
    property int iconCode: 0
    property url iconSource

    readonly property bool _isSoft: root.variant === Badge.Soft
    readonly property bool _isSolid: root.variant === Badge.Solid
    readonly property bool _isOutline: root.variant === Badge.Outline
    readonly property bool _isNeutral: root.tone === Badge.Neutral
    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _hasText: root.text.length > 0

    property int targetHeight: Theme.components.badgeHeight(root.size)
    property int fontSize: root.size === Badge.SM ? Theme.fontSizeMicro : Theme.fontSizeSmall
    property int iconSize: Theme.components.badgeIconSize(root.size)
    property int hPad: Theme.components.badgePadding(root.size)
    property real radius: root.pill ? root.targetHeight * 0.5 : Theme.radiusSmall

    readonly property color _toneAnchor: {
        if (root.tone === Badge.Accent)
            return Theme.accentColor;
        if (root.tone === Badge.Success)
            return Theme.successColor;
        if (root.tone === Badge.Warn)
            return Theme.warnColor;
        if (root.tone === Badge.Danger)
            return Theme.dangerColor;
        if (root.tone === Badge.Info)
            return Theme.infoColor;
        return Theme.textColor;
    }

    property color fillColor: {
        if (root._isOutline)
            return "transparent";
        if (root._isSolid)
            return root._isNeutral ? Theme.textColor : root._toneAnchor;
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.badgeFillMix);
    }

    property color borderColor: {
        if (root._isSolid)
            return Theme.isDark && !root._isNeutral ? Theme.topHighlight : "transparent";
        if (root._isOutline)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.badgeOutlineMix);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.badgeBorderMix);
    }

    property color textColor: {
        if (root._isSolid)
            return root._isNeutral ? Theme.canvasColor : Theme.brightTextColor;
        if (root._isNeutral)
            return Theme.mutedTextColor;
        if (root.tone === Badge.Accent)
            return Theme.accentTextColor;
        return Theme.isDark
            ? Theme.mix(root._toneAnchor, Theme.brightTextColor, Theme.components.badgeTextMix)
            : Theme.mix(root._toneAnchor, Theme.overlayTint, Theme.components.badgeTextMix);
    }

    property color dotColor: {
        if (root._isSolid)
            return root._isNeutral ? Theme.canvasColor : Theme.brightTextColor;
        return root._isNeutral ? Theme.mutedTextColor : root._toneAnchor;
    }

    implicitHeight: root.targetHeight
    implicitWidth: Math.max(root.targetHeight, contentRow.implicitWidth + root.hPad * 2)
    Accessible.role: Accessible.StaticText
    Accessible.name: root.text

    SurfacePlate {
        id: plate

        anchors.fill: parent
        fillColor: root.fillColor
        borderColor: root.borderColor
        radius: root.radius
    }

    Row {
        id: contentRow

        anchors.centerIn: parent
        spacing: Theme.components.badgeGap(root.size)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.dot
            width: Theme.components.badgeDotSize
            height: width
            radius: width * 0.5
            antialiasing: true
            color: root.dotColor
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root._hasIcon
            code: root.iconCode
            source: root.iconSource
            size: root.iconSize
            color: root.textColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root._hasText
            text: root.text
            color: root.textColor
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Font.Medium
            renderType: Text.QtRendering
        }
    }
}
