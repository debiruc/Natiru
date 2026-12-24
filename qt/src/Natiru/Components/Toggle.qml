pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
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

    property int size: Toggle.MD
    property int labelPosition: Toggle.Trailing
    property int checkedIconCode: 0
    property int uncheckedIconCode: 0
    property bool loading: false
    property bool controlled: false
    property Item triggerTarget: null

    readonly property bool targetHovered: d.effectiveHovered
    readonly property bool targetPressed: d.effectivePressed

    readonly property bool interactive: root.enabled && !root.loading
    readonly property bool focused: root.activeFocus

    property int trackWidth: root.size === Toggle.LG ? 44 : (root.size === Toggle.SM ? 30 : 36)
    property int trackHeight: root.size === Toggle.LG ? 24 : (root.size === Toggle.SM ? 17 : 20)
    property int iconSize: root.size === Toggle.LG ? 12 : (root.size === Toggle.SM ? 9 : 10)
    property int fontSize: root.size === Toggle.LG ? Theme.fontSizeBase
        : (root.size === Toggle.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)

    property color trackFill: {
        if (root.checked) {
            if (d.effectivePressed)
                return Theme.accentPressedColor;
            return d.effectiveHovered ? Theme.accentHoverColor : Theme.accentColor;
        }
        if (Theme.isDark) {
            if (d.effectivePressed)
                return Theme.withAlpha(Theme.overlayTint, 0.16);
            return d.effectiveHovered ? Theme.withAlpha(Theme.overlayTint, 0.13) : Theme.fillPressed;
        }
        if (d.effectivePressed)
            return Theme.withAlpha(Theme.overlayTint, 0.22);
        return d.effectiveHovered ? Theme.withAlpha(Theme.overlayTint, 0.18) : Theme.withAlpha(Theme.overlayTint, 0.14);
    }

    property color trackBorder: {
        if (root.checked)
            return Theme.isDark ? Theme.topHighlight : "transparent";
        return d.effectiveHovered || d.effectivePressed ? Theme.hairlineStrong : Theme.hairline;
    }

    property color knobFill: {
        if (root.checked || !Theme.isDark)
            return Theme.brightTextColor;
        return d.effectiveHovered || d.effectivePressed ? Theme.textColor : Theme.mutedTextColor;
    }

    property color glyphColor: root.checked
        ? Theme.accentColor
        : (Theme.isDark ? Theme.canvasColor : Theme.mutedTextColor)

    checkable: !root.controlled
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: root.checked
    implicitWidth: root.implicitContentWidth
    implicitHeight: Math.max(root.trackHeight, root.implicitContentHeight)
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: !root.enabled ? Theme.disabledOpacity : (root.loading ? 0.88 : 1.0)

    onClicked: {
        if (root.controlled)
            root.toggled();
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
        property real stretchOriginX: 0

        readonly property bool effectiveHovered: root.interactive && (root.hovered || d.targetHovered)
        readonly property bool effectivePressed: root.interactive && (root.pressed || d.targetPressed)
        readonly property bool hasLabel: root.text.length > 0
        readonly property bool leadingLabel: d.hasLabel && root.labelPosition === Toggle.Leading

        readonly property int inset: 2
        readonly property int knobBase: root.trackHeight - d.inset * 2
        readonly property real knobTargetX: root.checked ? root.trackWidth - d.knobBase - d.inset : d.inset
        readonly property real knobStretchScale: root.size === Toggle.LG ? 1.18 : 1.15
        readonly property int activeIconCode: root.checked ? root.checkedIconCode : root.uncheckedIconCode

        onEffectivePressedChanged: {
            if (d.effectivePressed)
                d.stretchOriginX = root.checked ? d.knobBase : 0;
        }
    }

    HoverHandler {
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
    }

    // Intercepts pointer clicks during loading without dimming the control into a disabled state
    MouseArea {
        anchors.fill: parent
        enabled: root.loading
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.ArrowCursor
        z: 10
    }

    Keys.onReturnPressed: event => {
        if (!root.interactive)
            return;
        root.click();
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.interactive)
            return;
        root.click();
        event.accepted = true;
    }

    Keys.onSpacePressed: event => {
        if (root.loading)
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

                    enabled: root.interactive
                }

                MouseArea {
                    id: proxyArea

                    anchors.fill: parent
                    enabled: root.interactive
                    cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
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
            id: trackFrame

            anchors.verticalCenter: parent.verticalCenter
            width: root.trackWidth
            height: root.trackHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                antialiasing: true
                color: "transparent"
                border.width: 2
                border.color: Theme.accentBorderColor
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

            Rectangle {
                anchors.fill: parent
                antialiasing: true
                color: root.trackFill
                radius: height * 0.5

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.trackBorder.a > 0
                antialiasing: true
                color: "transparent"
                border.width: 1
                border.color: root.trackBorder
                radius: height * 0.5

                Behavior on border.color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Item {
                id: knob

                anchors.verticalCenter: parent.verticalCenter
                x: d.knobTargetX
                width: d.knobBase
                height: d.knobBase

                Behavior on x {
                    XAnimator {
                        duration: Theme.durationNormal
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    anchors.fill: parent
                    transform: Scale {
                        origin.x: d.stretchOriginX
                        origin.y: knob.height * 0.5
                        xScale: d.effectivePressed ? d.knobStretchScale : 1.0

                        Behavior on xScale {
                            NumberAnimation {
                                duration: Theme.durationPress
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        radius: height * 0.5
                        color: root.knobFill

                        Behavior on color {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: !Theme.isDark && !root.checked
                        antialiasing: true
                        radius: height * 0.5
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.withAlpha(Theme.overlayTint, 0.08)
                    }
                }

                Loader {
                    anchors.centerIn: parent
                    active: root.loading
                    visible: active
                    width: Math.max(8, d.knobBase - 4)
                    height: width
                    sourceComponent: Component {
                        SpinnerArc {
                            size: Math.max(8, d.knobBase - 4)
                            strokeWidth: 1.5
                            color: root.glyphColor
                        }
                    }
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !root.loading && d.activeIconCode > 0
                    code: d.activeIconCode
                    size: root.iconSize
                    color: root.glyphColor
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: d.hasLabel
            text: root.text
            color: d.effectiveHovered ? Theme.textColor : Theme.mutedTextColor
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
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
