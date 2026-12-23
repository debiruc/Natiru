pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Circular or rounded-square identity badge showing a photo or generated initials.
 * Photo sources are clipped to the silhouette by an SDF fragment shader so radius and shape changes re-clip live */
Item {
    id: root

    enum Shape {
        Circle,
        Rounded
    }

    enum Size {
        XS,
        SM,
        MD,
        LG
    }

    enum Status {
        None,
        Online,
        Busy,
        Away,
        Offline
    }

    property string name: ""
    property string initials: ""
    property url source
    property int size: Avatar.MD
    property int shape: Avatar.Circle
    property int status: Avatar.None
    property color tint: "transparent"
    property bool autoColor: true
    property bool showRing: false
    property color ringColor: Theme.surfaceColor

    readonly property string _initialsText: root.initials.length > 0 ? root.initials : root._initialsFromName()
    readonly property int _diameter: root.size === Avatar.XS ? 20
        : (root.size === Avatar.SM ? 24 : (root.size === Avatar.LG ? 48 : 32))
    readonly property real _radius: root.shape === Avatar.Circle ? root._diameter * 0.5 : root._diameter * 0.28
    readonly property int _fontSize: root.size === Avatar.XS ? 9
        : (root.size === Avatar.SM ? 10 : (root.size === Avatar.LG ? Theme.fontSizeBase : Theme.fontSizeSmall))
    readonly property bool _hasImage: root.source.toString().length > 0

    readonly property color _resolvedTint: {
        if (root.tint.a > 0)
            return root.tint;
        if (!root.autoColor)
            return Theme.accentColor;
        const palette = [Theme.accentColor, Theme.infoColor, Theme.successColor, Theme.warnColor, Theme.auraColor];
        let hash = 0;
        for (let i = 0; i < root.name.length; ++i)
            hash = (hash * 31 + root.name.charCodeAt(i)) % 9973;
        return palette[hash % palette.length];
    }
    readonly property color _fillColor: root._hasImage
        ? Theme.fillFaint
        : Theme.mix(Theme.surfaceColor, root._resolvedTint, Theme.isDark ? 0.24 : 0.17)
    readonly property color _borderColor: root._hasImage
        ? Theme.hairline
        : Theme.mix(Theme.surfaceColor, root._resolvedTint, Theme.isDark ? 0.42 : 0.34)
    readonly property color _inkColor: Theme.isDark
        ? Theme.mix(root._resolvedTint, Theme.brightTextColor, 0.58)
        : Theme.mix(root._resolvedTint, Theme.overlayTint, 0.42)

    readonly property color _statusColor: {
        if (root.status === Avatar.Online)
            return Theme.successColor;
        if (root.status === Avatar.Busy)
            return Theme.dangerColor;
        if (root.status === Avatar.Away)
            return Theme.warnColor;
        if (root.status === Avatar.Offline)
            return Theme.placeholderTextColor;
        return "transparent";
    }
    readonly property real _dotSize: Math.max(7, Math.round(root._diameter * 0.28))

    function _initialsFromName(): string {
        const parts = String(root.name).trim().split(/\s+/);
        if (parts.length === 0 || parts[0].length === 0)
            return "?";
        if (parts.length === 1)
            return parts[0].substring(0, root._diameter <= 24 ? 1 : 2).toUpperCase();
        return String(parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();
    }

    implicitWidth: root._diameter
    implicitHeight: root._diameter
    Accessible.role: Accessible.Graphic
    Accessible.name: root.name

    Rectangle {
        visible: root.showRing
        anchors.fill: parent
        anchors.margins: -Math.max(1.5, root._diameter * 0.055)
        radius: width * 0.5
        color: root.ringColor
    }

    SurfacePlate {
        anchors.fill: parent
        fillColor: root._fillColor
        borderColor: root._borderColor
        radius: root._radius
    }

    RoundedImage {
        visible: root._hasImage
        anchors.fill: parent
        radius: root._radius
        source: root._hasImage ? root.source : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(1, Math.round(root._diameter * 2))
        sourceSize.height: Math.max(1, Math.round(root._diameter * 2))
    }

    Text {
        anchors.centerIn: parent
        visible: !root._hasImage
        text: root._initialsText
        color: root._inkColor
        font.family: Theme.fontFamily
        font.pixelSize: root._fontSize
        font.weight: Font.Medium
        font.letterSpacing: root._initialsText.length > 1 ? 0.2 : 0
        renderType: Text.QtRendering
    }

    Rectangle {
        visible: root.status !== Avatar.None
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: root._dotSize
        height: root._dotSize
        radius: width * 0.5
        antialiasing: true
        color: root._statusColor
        border.width: Math.max(1.5, root._diameter * 0.055)
        border.color: Theme.surfaceColor
    }
}
