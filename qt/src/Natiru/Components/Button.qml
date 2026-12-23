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

    // Group-splicing contract shared with ButtonGroupText and future form controls
    readonly property string natiruGroupSlot: "button"
    property bool _inGroup: false
    property bool _flatLeft: false
    property bool _flatRight: false
    property bool _flatTop: false
    property bool _flatBottom: false
    property bool _hideLeftBorder: false
    property bool _hideRightBorder: false
    property bool _hideTopBorder: false
    property bool _hideBottomBorder: false

    property bool _keyboardFocus: false

    readonly property bool _isPrimary: root.variant === Button.Primary
    readonly property bool _isSecondary: root.variant === Button.Secondary
    readonly property bool _isOutline: root.variant === Button.Outline
    readonly property bool _isGhost: root.variant === Button.Ghost
    readonly property bool _isLink: root.variant === Button.Link
    readonly property bool _isDanger: root.variant === Button.Danger

    readonly property bool interactive: root.enabled && !root.loading
    readonly property bool focused: root.activeFocus
    readonly property bool _activeChecked: root.checkable && root.checked
    readonly property bool _hasLeadingIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _hasTrailingIcon: root.trailingIconCode > 0 || root.trailingIconSource.toString().length > 0
    readonly property string _displayText: root.loading && root.loadingText.length > 0 ? root.loadingText : root.text
    readonly property bool _isSingleIcon: (root.iconOnly || root._displayText.length === 0)
        && (root._hasLeadingIcon || root._hasTrailingIcon || root.loading)
    readonly property bool _showLabel: !root._isSingleIcon && root._displayText.length > 0
    readonly property bool _showLeadingSlot: root.loading || root._hasLeadingIcon
    readonly property bool _showTrailingSlot: root._hasTrailingIcon && !(root._isSingleIcon && root.loading)

    property int targetHeight: root.size === Button.LG ? 40
        : (root.size === Button.MD ? 34 : (root.size === Button.XS ? 24 : 28))
    property int iconSize: root.size === Button.LG ? 16
        : (root.size === Button.MD ? 15 : (root.size === Button.XS ? 12 : 14))
    property int fontSize: root.size === Button.LG ? Theme.fontSizeBase
        : (root.size === Button.MD ? Theme.fontSizeMedium
           : (root.size === Button.XS ? Theme.fontSizeMicro : Theme.fontSizeSmall))
    property int baseHPad: root.size === Button.LG ? 18
        : (root.size === Button.MD ? 14 : (root.size === Button.XS ? 8 : 10))
    property int contentGap: root.size === Button.LG ? 8 : (root.size === Button.XS ? 4 : 6)

    property real baseRadius: root.pill
        ? root.height * 0.5
        : (root.radius >= 0 ? root.radius
           : (root.size === Button.MD || root.size === Button.LG ? Theme.radiusMedium : Theme.radiusSmall))
    readonly property bool _allFlat: (root._flatLeft && root._flatRight) || (root._flatTop && root._flatBottom)
    readonly property real _effectiveRadius: root._allFlat ? 0 : root.baseRadius
    readonly property real _ringRadius: root._effectiveRadius > 0 ? root._effectiveRadius + 2 : 2

    readonly property color _checkedFill: root.interactive && root.pressed
        ? Theme.fillPressed
        : Theme.fillHover

    property color fillColor: {
        if (root._isLink)
            return "transparent";
        if (root._isPrimary) {
            if (root.interactive && root.pressed)
                return Theme.accentPressedColor;
            return root.interactive && root.hovered ? Theme.accentHoverColor : Theme.accentColor;
        }
        if (root._isDanger) {
            if (root.interactive && root.pressed)
                return Theme.dangerPressedColor;
            return root.interactive && root.hovered ? Theme.dangerHoverColor : Theme.dangerColor;
        }
        if (root._activeChecked)
            return root._checkedFill;
        if (root._isOutline || root._isGhost) {
            if (root.interactive && root.pressed)
                return Theme.fillPressed;
            return root.interactive && root.hovered ? Theme.fillHover : "transparent";
        }
        if (root.interactive && root.pressed)
            return Theme.fillPressed;
        return root.interactive && root.hovered ? Theme.fillHover : Theme.fillFaint;
    }

    property color borderColor: {
        if (root._isLink || root._isGhost)
            return "transparent";
        if (root._isPrimary || root._isDanger)
            return Theme.isDark ? Theme.topHighlight : "transparent";
        if (root._isOutline)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.13 : 0.15);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.08 : 0.10);
    }

    property color labelColor: {
        if (root._isPrimary || root._isDanger)
            return Theme.brightTextColor;
        if (root._isLink) {
            if (root.interactive && root.pressed)
                return Theme.accentPressedColor;
            return root.interactive && root.hovered ? Theme.accentHoverColor : Theme.accentTextColor;
        }
        if (root._activeChecked)
            return Theme.accentTextColor;
        if (root._isOutline)
            return Theme.textColor;
        return root.interactive && (root.hovered || root.pressed) ? Theme.textColor : Theme.mutedTextColor;
    }

    activeFocusOnTab: true
    implicitHeight: root.targetHeight
    implicitWidth: root._isSingleIcon
        ? root.targetHeight
        : (root._isLink
           ? root.implicitContentWidth + leftPadding + rightPadding
           : Math.max(root.targetHeight, root.implicitContentWidth + leftPadding + rightPadding))
    leftPadding: root._isLink ? 2
        : (root._isSingleIcon ? 0 : (root._showLeadingSlot ? Math.max(4, root.baseHPad - 2) : root.baseHPad))
    rightPadding: root._isLink ? 2
        : (root._isSingleIcon ? 0 : (root._showTrailingSlot ? Math.max(4, root.baseHPad - 2) : root.baseHPad))
    topPadding: 0
    bottomPadding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: !root.enabled ? Theme.disabledOpacity : (root.loading ? 0.86 : 1.0)
    scale: root.pressScaleEnabled && !root._inGroup && !root._isLink && root.interactive && root.pressed ? 0.97 : 1.0
    z: root._inGroup ? (root.activeFocus ? 3 : ((root.hovered || root.pressed) ? 2 : (root._activeChecked ? 1 : 0))) : 0

    onActiveFocusChanged: {
        if (!activeFocus) {
            root._keyboardFocus = false;
        } else {
            root._keyboardFocus = focusReason === Qt.TabFocusReason
                || focusReason === Qt.BacktabFocusReason
                || focusReason === Qt.ShortcutFocusReason;
        }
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
            anchors.margins: -3
            antialiasing: true
            color: "transparent"
            border.width: 2
            border.color: root._isDanger ? Theme.withAlpha(Theme.dangerColor, 0.55) : Theme.accentBorderColor
            radius: root._ringRadius
            opacity: root._keyboardFocus ? 1.0 : 0.0
            visible: root._keyboardFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        SegmentedPlate {
            anchors.fill: parent
            visible: !root._isLink && !root._isGhost
            fillColor: root.fillColor
            borderColor: root.borderColor
            radius: root.baseRadius
            flatLeft: root._flatLeft
            flatRight: root._flatRight
            flatTop: root._flatTop
            flatBottom: root._flatBottom
            hideLeftBorder: root._hideLeftBorder
            hideRightBorder: root._hideRightBorder
            hideTopBorder: root._hideTopBorder
            hideBottomBorder: root._hideBottomBorder
            showLeftSeam: root._activeChecked
            showTopSeam: root._activeChecked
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
                visible: !root.loading && root._hasLeadingIcon
                code: root.iconCode
                source: root.iconSource
                size: root.iconSize
                color: root.labelColor
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root._showLabel
                text: root._displayText
                color: root.labelColor
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                font.weight: root._isPrimary || root._isDanger || root._activeChecked ? Font.Medium : Font.Normal
                font.underline: root._isLink && root.interactive && (root.hovered || root._keyboardFocus)
                renderType: Text.QtRendering

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root._showTrailingSlot
                code: root.trailingIconCode
                source: root.trailingIconSource
                size: root.iconSize
                color: root.labelColor
            }
        }
    }
}
