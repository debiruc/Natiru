pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import Natiru.Core

Basic.Button {
    id: root

    enum Variant {
        Primary,
        Secondary,
        Outline,
        Ghost,
        Link,
        Danger
    }

    enum Size {
        XS,
        SM,
        MD,
        LG
    }

    property int variant: Button.Secondary
    property int size: Button.SM
    property bool pill: false
    property real radius: -1
    property int iconCode: 0
    property url iconSource
    property int trailingIconCode: 0
    property url trailingIconSource
    property bool iconOnly: false
    property bool loading: false
    property string loadingText: ""
    property bool pressScaleEnabled: true
    property real pressScaleAmount: Theme.components.buttonPressScale

    // Group-splicing contract shared with ButtonGroupText and future form controls
    readonly property string natiruGroupSlot: "button"

    readonly property bool interactive: root.enabled && !root.loading
    readonly property bool focused: root.activeFocus

    property int targetHeight: Theme.components.buttonHeight(root.size)
    property int iconSize: Theme.components.buttonIconSize(root.size)
    property int fontSize: root.size === Button.LG ? Theme.fontSizeBase
        : (root.size === Button.MD ? Theme.fontSizeMedium
           : (root.size === Button.XS ? Theme.fontSizeMicro : Theme.fontSizeSmall))
    property int baseHPad: Theme.components.buttonPadding(root.size)
    property int contentGap: Theme.components.buttonGap(root.size)

    property real baseRadius: root.pill
        ? root.height * 0.5
        : (root.radius >= 0 ? root.radius
           : (root.size === Button.MD || root.size === Button.LG ? Theme.radiusMedium : Theme.radiusSmall))

    // Resting surface only; interaction feedback layers through overlayColor over the same plate
    property color fillColor: {
        if (d.isLink || d.isOutline || d.isGhost)
            return Theme.withAlpha(Theme.surfaceColor, 0);
        if (d.isPrimary)
            return Theme.accentColor;
        if (d.isDanger)
            return Theme.dangerColor;
        if (d.activeChecked)
            return Theme.fillHover;
        return Theme.fillFaint;
    }

    // Interaction tint composited over fillColor; transparent endpoints share the target hue so color animations never flash grey
    property color overlayColor: {
        if (d.isLink || !root.interactive)
            return Theme.withAlpha(Theme.textColor, 0);
        if (d.isPrimary || d.isDanger) {
            if (root.pressed)
                return Theme.withAlpha("#000000", Theme.components.buttonPressedAlpha);
            if (root.hovered)
                return Theme.withAlpha("#FFFFFF", Theme.components.buttonHoverAlpha);
            return Theme.withAlpha("#FFFFFF", 0);
        }
        if (root.pressed)
            return Theme.fillPressed;
        if (root.hovered)
            return Theme.fillHover;
        return Theme.withAlpha(Theme.textColor, 0);
    }

    property color borderColor: {
        if (d.isLink || d.isGhost)
            return Theme.withAlpha(Theme.hairline, 0);
        if (d.isPrimary || d.isDanger)
            return Theme.isDark ? Theme.topHighlight : Theme.withAlpha(Theme.hairline, 0);
        if (d.isOutline)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.buttonOutlineMix);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.buttonBorderMix);
    }

    property color labelColor: {
        if (d.isPrimary || d.isDanger)
            return Theme.brightTextColor;
        if (d.isLink) {
            if (root.interactive && root.pressed)
                return Theme.accentPressedColor;
            return root.interactive && root.hovered ? Theme.accentHoverColor : Theme.accentTextColor;
        }
        if (d.activeChecked)
            return Theme.accentTextColor;
        if (d.isOutline)
            return Theme.textColor;
        return root.interactive && (root.hovered || root.pressed) ? Theme.textColor : Theme.mutedTextColor;
    }

    function _setGroupEdges(inGroup: bool, flatLeft: bool, flatRight: bool, flatTop: bool, flatBottom: bool,
                            hideLeft: bool, hideRight: bool, hideTop: bool, hideBottom: bool) {
        d.inGroup = inGroup;
        d.flatLeft = flatLeft;
        d.flatRight = flatRight;
        d.flatTop = flatTop;
        d.flatBottom = flatBottom;
        d.hideLeftBorder = hideLeft;
        d.hideRightBorder = hideRight;
        d.hideTopBorder = hideTop;
        d.hideBottomBorder = hideBottom;
    }

    activeFocusOnTab: true
    implicitHeight: root.targetHeight
    implicitWidth: d.isSingleIcon
        ? root.targetHeight
        : (d.isLink
           ? root.implicitContentWidth + leftPadding + rightPadding
           : Math.max(root.targetHeight, root.implicitContentWidth + leftPadding + rightPadding))
    leftPadding: d.isLink ? Theme.components.buttonLinkPadding
        : (d.isSingleIcon ? 0 : (d.showLeadingSlot ? Math.max(Theme.components.buttonMinPadding, root.baseHPad - Theme.components.buttonIconInset) : root.baseHPad))
    rightPadding: d.isLink ? Theme.components.buttonLinkPadding
        : (d.isSingleIcon ? 0 : (d.showTrailingSlot ? Math.max(Theme.components.buttonMinPadding, root.baseHPad - Theme.components.buttonIconInset) : root.baseHPad))
    topPadding: 0
    bottomPadding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: !root.enabled ? Theme.disabledOpacity : (root.loading ? Theme.components.buttonLoadingOpacity : 1.0)
    scale: root.pressScaleEnabled && !d.inGroup && !d.isLink && root.interactive && root.pressed ? root.pressScaleAmount : 1.0
    z: d.inGroup ? (root.activeFocus ? 3 : ((root.hovered || root.pressed) ? 2 : (d.activeChecked ? 1 : 0))) : 0

    onActiveFocusChanged: {
        if (!activeFocus) {
            d.keyboardFocus = false;
        } else {
            d.keyboardFocus = focusReason === Qt.TabFocusReason
                || focusReason === Qt.BacktabFocusReason
                || focusReason === Qt.ShortcutFocusReason;
        }
    }

    /* Keep internal derived state off the AbstractButton root so QML property notify indices stay
     * below Qt's mod-64 connectionMask collision with pressAndHold (66) and doubleClicked (67) */
    QtObject {
        id: d

        property bool inGroup: false
        property bool flatLeft: false
        property bool flatRight: false
        property bool flatTop: false
        property bool flatBottom: false
        property bool hideLeftBorder: false
        property bool hideRightBorder: false
        property bool hideTopBorder: false
        property bool hideBottomBorder: false
        property bool keyboardFocus: false

        readonly property bool isPrimary: root.variant === Button.Primary
        readonly property bool isSecondary: root.variant === Button.Secondary
        readonly property bool isOutline: root.variant === Button.Outline
        readonly property bool isGhost: root.variant === Button.Ghost
        readonly property bool isLink: root.variant === Button.Link
        readonly property bool isDanger: root.variant === Button.Danger

        readonly property bool activeChecked: root.checkable && root.checked
        readonly property bool hasLeadingIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
        readonly property bool hasTrailingIcon: root.trailingIconCode > 0 || root.trailingIconSource.toString().length > 0
        readonly property string displayText: root.loading && root.loadingText.length > 0 ? root.loadingText : root.text
        readonly property bool isSingleIcon: (root.iconOnly || d.displayText.length === 0)
            && (d.hasLeadingIcon || d.hasTrailingIcon || root.loading)
        readonly property bool showLabel: !d.isSingleIcon && d.displayText.length > 0
        readonly property bool showLeadingSlot: root.loading || d.hasLeadingIcon
        readonly property bool showTrailingSlot: d.hasTrailingIcon && !(d.isSingleIcon && root.loading)

        readonly property bool allFlat: (d.flatLeft && d.flatRight) || (d.flatTop && d.flatBottom)
        readonly property real effectiveRadius: d.allFlat ? 0 : root.baseRadius
        readonly property real ringRadius: d.effectiveRadius > 0 ? d.effectiveRadius + 2 : 2
    }

    Behavior on scale {
        ScaleAnimator {
            duration: Theme.durationPress
            easing.type: Easing.OutCubic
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

    // Basic.Button only triggers on Space; desktop forms expect Return/Enter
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

    background: Item {
        Rectangle {
            id: focusRing

            anchors.fill: parent
            anchors.margins: -Theme.components.focusMargin
            antialiasing: true
            color: "transparent"
            border.width: Theme.components.focusWidth
            border.color: d.isDanger ? Theme.withAlpha(Theme.dangerColor, Theme.components.focusDangerAlpha) : Theme.accentBorderColor
            radius: d.ringRadius
            opacity: d.keyboardFocus ? 1.0 : 0.0
            visible: d.keyboardFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        SurfacePlate {
            anchors.fill: parent
            visible: !d.isLink
            fillColor: root.fillColor
            overlayColor: root.overlayColor
            borderColor: root.borderColor
            radius: root.baseRadius
            flatLeft: d.flatLeft
            flatRight: d.flatRight
            flatTop: d.flatTop
            flatBottom: d.flatBottom
            drawLeft: !d.hideLeftBorder || d.activeChecked
            drawRight: !d.hideRightBorder
            drawTop: !d.hideTopBorder || d.activeChecked
            drawBottom: !d.hideBottomBorder
        }
    }

    contentItem: Item {
        implicitWidth: contentRow.implicitWidth
        implicitHeight: contentRow.implicitHeight

        Row {
            id: contentRow

            anchors.centerIn: parent
            spacing: root.contentGap

            Loader {
                anchors.verticalCenter: parent.verticalCenter
                active: root.loading
                visible: active
                width: active ? root.iconSize : 0
                height: active ? root.iconSize : 0
                sourceComponent: Component {
                    SpinnerArc {
                        size: root.iconSize
                        color: root.labelColor
                    }
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.loading && d.hasLeadingIcon
                code: root.iconCode
                source: root.iconSource
                size: root.iconSize
                color: root.labelColor
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: d.showLabel
                text: d.displayText
                color: root.labelColor
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                font.weight: d.isPrimary || d.isDanger || d.activeChecked ? Font.Medium : Font.Normal
                font.underline: d.isLink && root.interactive && (root.hovered || d.keyboardFocus)
                renderType: Text.QtRendering

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: d.showTrailingSlot
                code: root.trailingIconCode
                source: root.trailingIconSource
                size: root.iconSize
                color: root.labelColor
            }
        }
    }
}
