pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Shapes
import Natiru.Core

Basic.AbstractButton {
    id: root

    enum Size {
        SM,
        MD,
        LG
    }

    enum LabelPosition {
        Trailing,
        Leading
    }

    property int size: Checkbox.MD
    property int labelPosition: Checkbox.Trailing
    property string description: ""
    property bool indeterminate: false
    property bool invalid: false
    property bool controlled: false
    property Item triggerTarget: null

    readonly property bool targetHovered: d.effectiveHovered
    readonly property bool targetPressed: d.effectivePressed

    readonly property bool interactive: root.enabled
    readonly property bool focused: root.activeFocus

    property int boxSize: root.size === Checkbox.LG ? 20 : (root.size === Checkbox.SM ? 15 : 17)
    property real boxRadius: root.size === Checkbox.LG ? 5.5 : (root.size === Checkbox.SM ? 4 : 4.5)
    property int fontSize: root.size === Checkbox.LG ? Theme.fontSizeBase
        : (root.size === Checkbox.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    property int descFontSize: root.size === Checkbox.LG ? Theme.fontSizeSmall : Theme.fontSizeMicro

    property color boxFill: {
        if (d.filled) {
            if (root.invalid) {
                if (d.effectivePressed)
                    return Theme.dangerPressedColor;
                return d.effectiveHovered ? Theme.dangerHoverColor : Theme.dangerColor;
            }
            if (d.effectivePressed)
                return Theme.accentPressedColor;
            return d.effectiveHovered ? Theme.accentHoverColor : Theme.accentColor;
        }
        if (Theme.isDark) {
            if (d.effectivePressed)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.10);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, d.effectiveHovered ? 0.075 : 0.042);
        }
        if (d.effectivePressed)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.085);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, d.effectiveHovered ? 0.058 : 0.032);
    }

    property color boxBorder: {
        if (d.filled)
            return Theme.isDark ? Theme.topHighlight : "transparent";
        if (root.invalid)
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, d.effectiveHovered ? 0.78 : 0.62);
        if (d.effectivePressed)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.30 : 0.34);
        if (d.effectiveHovered)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.26 : 0.30);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.16 : 0.20);
    }

    checkable: !root.controlled
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.name: root.text
    implicitWidth: root.implicitContentWidth
    implicitHeight: Math.max(root.boxSize, root.implicitContentHeight)
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    // Clicking an indeterminate tri-state checkbox promotes cleanly to checked
    onClicked: {
        if (root.controlled) {
            root.toggled();
            return;
        }
        if (root.indeterminate) {
            root.indeterminate = false;
            root.checked = true;
        }
    }

    onActiveFocusChanged: {
        if (!activeFocus) {
            d.keyboardFocus = false;
        } else {
            d.keyboardFocus = focusReason === Qt.TabFocusReason
                || focusReason === Qt.BacktabFocusReason
                || focusReason === Qt.ShortcutFocusReason;
        }
    }

    QtObject {
        id: d

        property bool keyboardFocus: false
        property bool targetHovered: false
        property bool targetPressed: false

        readonly property bool effectiveHovered: root.enabled && (root.hovered || d.targetHovered)
        readonly property bool effectivePressed: root.enabled && (root.pressed || d.targetPressed)
        readonly property bool filled: root.checked || root.indeterminate
        // Checked wins over indeterminate so transient mixed states never flash a dash over a check
        readonly property bool showDash: root.indeterminate && !root.checked
        readonly property bool hasText: root.text.length > 0
        readonly property bool hasDescription: root.description.length > 0
        readonly property bool hasLabelBlock: d.hasText || d.hasDescription
        readonly property bool leadingLabel: d.hasLabelBlock && root.labelPosition === Checkbox.Leading
        readonly property real glyphScale: root.boxSize / 24.0
        readonly property real glyphStroke: root.size === Checkbox.SM ? 1.85 : 2.05
    }

    HoverHandler {
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onReturnPressed: event => {
        if (!root.enabled)
            return;
        root.click();
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.enabled)
            return;
        root.click();
        event.accepted = true;
    }

    // Mounts a passive interaction layer behind triggerTarget children so sibling controls keep priority
    Loader {
        active: root.triggerTarget !== null
        onActiveChanged: {
            if (!active) {
                d.targetHovered = false;
                d.targetPressed = false;
            }
        }
        sourceComponent: Component {
            Item {
                parent: root.triggerTarget
                anchors.fill: parent
                z: -1

                Binding {
                    target: d
                    property: "targetHovered"
                    value: proxyHover.hovered
                }

                Binding {
                    target: d
                    property: "targetPressed"
                    value: proxyArea.pressed
                }

                HoverHandler {
                    id: proxyHover

                    enabled: root.enabled
                }

                MouseArea {
                    id: proxyArea

                    anchors.fill: parent
                    enabled: root.enabled
                    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.click()
                }
            }
        }
    }

    contentItem: Row {
        id: contentRow

        spacing: Theme.spacingMedium
        layoutDirection: d.leadingLabel ? Qt.RightToLeft : Qt.LeftToRight

        // Optically aligns box with the first label line when description adds a second line
        Item {
            id: boxSlot

            y: d.hasDescription
                ? Math.max(0, Math.round((labelMetrics.height - root.boxSize) * 0.5))
                : Math.round((contentRow.height - root.boxSize) * 0.5)
            width: root.boxSize
            height: root.boxSize

            FontMetrics {
                id: labelMetrics

                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                antialiasing: true
                color: "transparent"
                border.width: 2
                border.color: root.invalid ? Theme.withAlpha(Theme.dangerColor, 0.55) : Theme.accentBorderColor
                radius: root.boxRadius + 2.5
                opacity: d.keyboardFocus ? 1.0 : 0.0
                visible: d.keyboardFocus || opacity > 0.001

                Behavior on opacity {
                    OpacityAnimator {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Item {
                anchors.fill: parent
                scale: d.effectivePressed ? 0.92 : 1.0

                Behavior on scale {
                    ScaleAnimator {
                        duration: Theme.durationPress
                        easing.type: Easing.OutCubic
                    }
                }

                SurfacePlate {
                    id: boxPlate

                    anchors.fill: parent
                    fillColor: root.boxFill
                    borderColor: root.boxBorder
                    radius: root.boxRadius
                }

                Item {
                    anchors.fill: parent
                    opacity: d.filled ? 1.0 : 0.0
                    scale: d.filled ? 1.0 : 0.65
                    visible: d.filled || opacity > 0.001

                    Behavior on opacity {
                        OpacityAnimator {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on scale {
                        ScaleAnimator {
                            duration: 160
                            easing.type: Easing.OutBack
                        }
                    }

                    MicroGlyph {
                        anchors.centerIn: parent
                        visible: !d.showDash
                        kind: MicroGlyph.Check
                        size: root.boxSize
                        color: Theme.brightTextColor
                        strokeWidth: d.glyphStroke
                    }

                    Shape {
                        anchors.fill: parent
                        visible: d.showDash
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: Theme.brightTextColor
                            strokeWidth: d.glyphStroke
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathMove { x: 6.2 * d.glyphScale; y: 12.0 * d.glyphScale }
                            PathLine { x: 17.8 * d.glyphScale; y: 12.0 * d.glyphScale }
                        }
                    }
                }
            }
        }

        Column {
            visible: d.hasLabelBlock
            spacing: 2

            Text {
                visible: d.hasText
                text: root.text
                color: root.invalid
                    ? Theme.dangerColor
                    : (d.effectiveHovered || d.filled ? Theme.textColor : Theme.mutedTextColor)
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                font.weight: d.hasDescription ? Font.Medium : Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Text {
                visible: d.hasDescription
                text: root.description
                color: Theme.placeholderTextColor
                font.family: Theme.fontFamily
                font.pixelSize: root.descFontSize
                renderType: Text.QtRendering
            }
        }
    }
}
