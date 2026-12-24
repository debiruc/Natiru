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

    property int size: Radio.MD
    property int labelPosition: Radio.Trailing
    property string description: ""
    property bool invalid: false
    property var value: undefined
    property RadioGroup group: null
    property bool controlled: false
    property Item triggerTarget: null

    readonly property bool targetHovered: d.effectiveHovered
    readonly property bool targetPressed: d.effectivePressed

    readonly property bool interactive: root.enabled
    readonly property bool focused: root.activeFocus

    property int ringSize: root.size === Radio.LG ? 20 : (root.size === Radio.SM ? 15 : 17)
    property real dotSize: root.size === Radio.LG ? 8 : (root.size === Radio.SM ? 5.5 : 6.5)
    property int fontSize: root.size === Radio.LG ? Theme.fontSizeBase
        : (root.size === Radio.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    property int descFontSize: root.size === Radio.LG ? Theme.fontSizeSmall : Theme.fontSizeMicro

    property color ringFill: {
        if (root.checked) {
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

    property color ringBorder: {
        if (root.checked)
            return Theme.isDark ? Theme.topHighlight : "transparent";
        if (root.invalid)
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, d.effectiveHovered ? 0.78 : 0.62);
        if (d.effectivePressed)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.30 : 0.34);
        if (d.effectiveHovered)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.26 : 0.30);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.16 : 0.20);
    }

    function _moveFocus(step: int) {
        if (root.group) {
            root.group._moveSelection(root, step);
            return;
        }
        if (!root.parent)
            return;
        const siblings = root.parent.children;
        const radios = [];
        for (let i = 0; i < siblings.length; ++i) {
            const item = siblings[i];
            if (item && item instanceof Radio && item.enabled && item.visible && item.group === null)
                radios.push(item);
        }
        if (radios.length <= 1)
            return;
        const idx = radios.indexOf(root);
        if (idx < 0)
            return;
        const target = radios[(idx + step + radios.length) % radios.length];
        target.checked = true;
        target.forceActiveFocus(Qt.TabFocusReason);
    }

    checkable: !root.controlled
    autoExclusive: !root.controlled && root.group === null
    Basic.ButtonGroup.group: !root.controlled && root.group ? root.group._buttonGroup : null
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.name: root.text
    implicitWidth: root.implicitContentWidth
    implicitHeight: Math.max(root.ringSize, root.implicitContentHeight)
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    onClicked: {
        if (root.controlled)
            root.toggled();
    }

    Component.onCompleted: {
        if (root.group)
            root.group._registerRadio(root);
    }

    onGroupChanged: {
        if (root.group)
            root.group._registerRadio(root);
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
        readonly property bool hasText: root.text.length > 0
        readonly property bool hasDescription: root.description.length > 0
        readonly property bool hasLabelBlock: d.hasText || d.hasDescription
        readonly property bool leadingLabel: d.hasLabelBlock && root.labelPosition === Radio.Leading
        readonly property real px: 1.0 / Math.max(1.0, Screen.devicePixelRatio)
    }

    HoverHandler {
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onReturnPressed: event => {
        if (!root.enabled)
            return;
        if (root.controlled)
            root.toggled();
        else
            root.checked = true;
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.enabled)
            return;
        if (root.controlled)
            root.toggled();
        else
            root.checked = true;
        event.accepted = true;
    }

    Keys.onDownPressed: event => {
        root._moveFocus(1);
        event.accepted = true;
    }

    Keys.onRightPressed: event => {
        root._moveFocus(1);
        event.accepted = true;
    }

    Keys.onUpPressed: event => {
        root._moveFocus(-1);
        event.accepted = true;
    }

    Keys.onLeftPressed: event => {
        root._moveFocus(-1);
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

        Item {
            id: ringSlot

            y: d.hasDescription
                ? Math.max(0, Math.round((labelMetrics.height - root.ringSize) * 0.5))
                : Math.round((contentRow.height - root.ringSize) * 0.5)
            width: root.ringSize
            height: root.ringSize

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
                radius: height * 0.5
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

                // Analytical CurveRenderer circle avoids Rectangle's flat-chord polygons on small diameters at fractional DPI
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: root.ringFill
                        strokeColor: root.ringBorder
                        strokeWidth: root.ringBorder.a > 0 ? d.px : -1

                        Behavior on fillColor {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }

                        Behavior on strokeColor {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }

                        PathAngleArc {
                            centerX: root.ringSize * 0.5
                            centerY: root.ringSize * 0.5
                            radiusX: root.ringSize * 0.5 - (root.ringBorder.a > 0 ? d.px * 0.5 : 0)
                            radiusY: root.ringSize * 0.5 - (root.ringBorder.a > 0 ? d.px * 0.5 : 0)
                            startAngle: 0
                            sweepAngle: 360
                        }
                    }
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    opacity: root.checked ? 1.0 : 0.0
                    scale: root.checked ? 1.0 : 0.35
                    visible: root.checked || opacity > 0.001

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

                    ShapePath {
                        fillColor: Theme.brightTextColor
                        strokeColor: "transparent"
                        strokeWidth: -1

                        PathAngleArc {
                            centerX: root.ringSize * 0.5
                            centerY: root.ringSize * 0.5
                            radiusX: root.dotSize * 0.5
                            radiusY: root.dotSize * 0.5
                            startAngle: 0
                            sweepAngle: 360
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
                    : (d.effectiveHovered || root.checked ? Theme.textColor : Theme.mutedTextColor)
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
