pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

Basic.AbstractButton {
    id: root

    property var value: undefined
    property int iconCode: 0
    property url iconSource
    property string badge: ""

    // Managed by the enclosing TabBar
    readonly property string natiruTabSlot: "tab"
    property TabBar _bar: null
    property int _tabIndex: -1

    readonly property bool selected: root._bar !== null && root._tabIndex >= 0 && root._bar.currentIndex === root._tabIndex

    property bool _keyboardFocus: false

    readonly property bool _vertical: root._bar !== null && root._bar.orientation === Qt.Vertical
    readonly property int _barVariant: root._bar ? root._bar.variant : TabBar.Segmented
    readonly property int _barSize: root._bar ? root._bar.size : TabBar.MD
    readonly property bool _accentPill: root._bar !== null && root._bar._useAccentPill
    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _hasText: root.text.length > 0
    readonly property bool _hasBadge: root.badge.length > 0
    readonly property bool _iconOnly: root._hasIcon && !root._hasText && !root._hasBadge && !root._vertical

    readonly property int _cellHeight: root._bar ? root._bar._cellHeight : 28
    readonly property int _fontSize: root._barSize === TabBar.LG ? Theme.fontSizeBase
        : (root._barSize === TabBar.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    readonly property int _iconSize: root._barSize === TabBar.LG ? 15 : (root._barSize === TabBar.SM ? 13 : 14)
    readonly property int _hPad: root._barSize === TabBar.LG ? 14 : (root._barSize === TabBar.SM ? 9 : 11)
    readonly property int _gap: root._barSize === TabBar.SM ? 5 : 6
    property real hoverRadius: root._bar ? root._bar._pillRadius : Theme.radiusSmall

    property color labelColor: {
        if (root.selected) {
            if (root._accentPill)
                return Theme.accentTextColor;
            if (root._barVariant === TabBar.Segmented)
                return Theme.isDark ? Theme.brightTextColor : Theme.textColor;
            return Theme.textColor;
        }
        if (root.enabled && root.hovered)
            return Theme.textColor;
        return Theme.mutedTextColor;
    }

    property color iconColor: {
        if (root.selected)
            return root._accentPill ? Theme.accentTextColor : Theme.textColor;
        if (root.enabled && root.hovered)
            return Theme.textColor;
        return Theme.placeholderTextColor;
    }

    property color hoverFill: {
        if (!root.enabled || root.selected || root._barVariant === TabBar.Line)
            return "transparent";
        return root.hovered ? Theme.fillFaint : "transparent";
    }

    checkable: false
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.PageTab
    Accessible.name: root.text
    implicitHeight: root._cellHeight
    implicitWidth: root._iconOnly
        ? root._cellHeight
        : Math.max(root._cellHeight, root.implicitContentWidth + root._hPad * 2)
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    onClicked: {
        if (root._bar && root._tabIndex >= 0)
            root._bar._activateIndex(root._tabIndex);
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

    Keys.onLeftPressed: event => {
        if (!root._bar || root._vertical)
            return;
        root._bar._moveFocus(root._tabIndex, -1);
        event.accepted = true;
    }

    Keys.onRightPressed: event => {
        if (!root._bar || root._vertical)
            return;
        root._bar._moveFocus(root._tabIndex, 1);
        event.accepted = true;
    }

    Keys.onUpPressed: event => {
        if (!root._bar || !root._vertical)
            return;
        root._bar._moveFocus(root._tabIndex, -1);
        event.accepted = true;
    }

    Keys.onDownPressed: event => {
        if (!root._bar || !root._vertical)
            return;
        root._bar._moveFocus(root._tabIndex, 1);
        event.accepted = true;
    }

    Keys.onPressed: event => {
        if (!root._bar)
            return;
        if (event.key === Qt.Key_Home) {
            root._bar._focusEdge(true);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            root._bar._focusEdge(false);
            event.accepted = true;
        }
    }

    background: Item {
        Rectangle {
            anchors.fill: parent
            antialiasing: true
            radius: root.hoverRadius
            color: root.hoverFill

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            antialiasing: true
            color: "transparent"
            border.width: 2
            border.color: Theme.accentBorderColor
            radius: root.hoverRadius + 2
            opacity: root._keyboardFocus ? 1.0 : 0.0
            visible: root._keyboardFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    contentItem: Item {
        implicitWidth: root._vertical ? vRow.implicitWidth : hRow.implicitWidth
        implicitHeight: root._vertical ? vRow.implicitHeight : hRow.implicitHeight

        Row {
            id: hRow

            visible: !root._vertical
            anchors.centerIn: parent
            spacing: root._gap

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root._hasIcon
                code: root.iconCode
                source: root.iconSource
                size: root._iconSize
                color: root.iconColor
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root._hasText
                text: root.text
                color: root.labelColor
                font.family: Theme.fontFamily
                font.pixelSize: root._fontSize
                font.weight: Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: root._hasBadge
                width: hBadgeText.implicitWidth + 10
                height: 16
                radius: 8
                color: Theme.fillHover

                Text {
                    id: hBadgeText

                    anchors.centerIn: parent
                    text: root.badge
                    color: root.selected ? Theme.accentTextColor : Theme.mutedTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
            }
        }

        RowLayout {
            id: vRow

            visible: root._vertical
            anchors.fill: parent
            anchors.leftMargin: root._hPad
            anchors.rightMargin: root._hPad
            spacing: root._gap

            Icon {
                visible: root._hasIcon
                code: root.iconCode
                source: root.iconSource
                size: root._iconSize
                color: root.iconColor
            }

            Text {
                Layout.fillWidth: true
                visible: root._hasText
                text: root.text
                color: root.labelColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: root._fontSize
                font.weight: Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                visible: root._hasBadge
                Layout.preferredWidth: vBadgeText.implicitWidth + 10
                Layout.preferredHeight: 16
                radius: 8
                color: Theme.fillHover

                Text {
                    id: vBadgeText

                    anchors.centerIn: parent
                    text: root.badge
                    color: root.selected ? Theme.accentTextColor : Theme.mutedTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
            }
        }
    }
}
