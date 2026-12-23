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
    property Item triggerTarget: null

    readonly property bool targetHovered: root._effectiveHovered
    readonly property bool targetPressed: root._effectivePressed

    property bool _keyboardFocus: false
    property bool _targetHovered: false
    property bool _targetPressed: false

    readonly property bool interactive: root.enabled
    readonly property bool focused: root.activeFocus
    readonly property bool _effectiveHovered: root.enabled && (root.hovered || root._targetHovered)
    readonly property bool _effectivePressed: root.enabled && (root.pressed || root._targetPressed)
    readonly property bool _filled: root.checked || root.indeterminate
    // Checked wins over indeterminate so transient mixed states never flash a dash over a check
    readonly property bool _showDash: root.indeterminate && !root.checked
    readonly property bool _hasText: root.text.length > 0
    readonly property bool _hasDescription: root.description.length > 0
    readonly property bool _hasLabelBlock: root._hasText || root._hasDescription
    readonly property bool _leadingLabel: root._hasLabelBlock && root.labelPosition === Checkbox.Leading

    property int boxSize: root.size === Checkbox.LG ? 20 : (root.size === Checkbox.SM ? 15 : 17)
    property real boxRadius: root.size === Checkbox.LG ? 5.5 : (root.size === Checkbox.SM ? 4 : 4.5)
    property int fontSize: root.size === Checkbox.LG ? Theme.fontSizeBase
        : (root.size === Checkbox.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    property int descFontSize: root.size === Checkbox.LG ? Theme.fontSizeSmall : Theme.fontSizeMicro
    readonly property real _glyphScale: root.boxSize / 24.0
    readonly property real _glyphStroke: root.size === Checkbox.SM ? 1.85 : 2.05

    property color boxFill: {
        if (root._filled) {
            if (root.invalid) {
                if (root._effectivePressed)
                    return Theme.dangerPressedColor;
                return root._effectiveHovered ? Theme.dangerHoverColor : Theme.dangerColor;
            }
            if (root._effectivePressed)
                return Theme.accentPressedColor;
            return root._effectiveHovered ? Theme.accentHoverColor : Theme.accentColor;
        }
        if (Theme.isDark) {
            if (root._effectivePressed)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.10);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, root._effectiveHovered ? 0.075 : 0.042);
        }
        if (root._effectivePressed)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.085);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, root._effectiveHovered ? 0.058 : 0.032);
    }

    property color boxBorder: {
        if (root._filled)
            return Theme.isDark ? Theme.topHighlight : "transparent";
        if (root.invalid)
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, root._effectiveHovered ? 0.78 : 0.62);
        if (root._effectivePressed)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.30 : 0.34);
        if (root._effectiveHovered)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.26 : 0.30);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.16 : 0.20);
    }

    checkable: true
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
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
        if (root.indeterminate) {
            root.indeterminate = false;
            root.checked = true;
        }
    }

    onActiveFocusChanged: {
        if (!activeFocus) {
            root._keyboardFocus = false;
        } else {
            root._keyboardFocus = focusReason === Qt.TabFocusReason
                || focusReason === Qt.BacktabFocusReason
                || focusReason === Qt.ShortcutFocusReason;
        }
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
                root._targetHovered = false;
                root._targetPressed = false;
            }
        }
        sourceComponent: Component {
            Item {
                parent: root.triggerTarget
                anchors.fill: parent
                z: -1

                Binding {
                    target: root
                    property: "_targetHovered"
                    value: proxyHover.hovered
                }

                Binding {
                    target: root
                    property: "_targetPressed"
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
        layoutDirection: root._leadingLabel ? Qt.RightToLeft : Qt.LeftToRight

        // Optically aligns box with the first label line when description adds a second line
        Item {
            id: boxSlot

            y: root._hasDescription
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
                opacity: root._keyboardFocus ? 1.0 : 0.0
                visible: root._keyboardFocus || opacity > 0.001

                Behavior on opacity {
                    OpacityAnimator {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Item {
                anchors.fill: parent
                scale: root._effectivePressed ? 0.92 : 1.0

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
                    opacity: root._filled ? 1.0 : 0.0
                    scale: root._filled ? 1.0 : 0.65
                    visible: root._filled || opacity > 0.001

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
                        visible: !root._showDash
                        kind: MicroGlyph.Check
                        size: root.boxSize
                        color: Theme.brightTextColor
                        strokeWidth: root._glyphStroke
                    }

                    Shape {
                        anchors.fill: parent
                        visible: root._showDash
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: Theme.brightTextColor
                            strokeWidth: root._glyphStroke
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathMove { x: 6.2 * root._glyphScale; y: 12.0 * root._glyphScale }
                            PathLine { x: 17.8 * root._glyphScale; y: 12.0 * root._glyphScale }
                        }
                    }
                }
            }
        }

        Column {
            visible: root._hasLabelBlock
            spacing: 2

            Text {
                visible: root._hasText
                text: root.text
                color: root.invalid
                    ? Theme.dangerColor
                    : (root._effectiveHovered || root._filled ? Theme.textColor : Theme.mutedTextColor)
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                font.weight: root._hasDescription ? Font.Medium : Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Text {
                visible: root._hasDescription
                text: root.description
                color: Theme.placeholderTextColor
                font.family: Theme.fontFamily
                font.pixelSize: root.descFontSize
                renderType: Text.QtRendering
            }
        }
    }
}
