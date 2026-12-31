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

    readonly property bool selected: d.bar !== null && d.tabIndex >= 0 && d.bar._effectiveIndex === d.tabIndex

    property real hoverRadius: d.bar ? d.bar._pillRadius : Theme.radiusSmall

    property color labelColor: {
        if (root.selected) {
            if (d.accentPill)
                return Theme.accentTextColor;
            if (d.barVariant === TabBar.Segmented)
                return Theme.isDark ? Theme.brightTextColor : Theme.textColor;
            return Theme.textColor;
        }
        if (root.enabled && root.hovered)
            return Theme.textColor;
        return Theme.mutedTextColor;
    }

    property color iconColor: {
        if (root.selected)
            return d.accentPill ? Theme.accentTextColor : Theme.textColor;
        if (root.enabled && root.hovered)
            return Theme.textColor;
        return Theme.placeholderTextColor;
    }

    property color hoverFill: {
        if (!root.enabled || root.selected || d.barVariant === TabBar.Line)
            return "transparent";
        return root.hovered ? Theme.fillFaint : "transparent";
    }

    function _attachBar(bar: TabBar, index: int) {
        d.bar = bar;
        d.tabIndex = index;
    }

    checkable: false
    activeFocusOnTab: root.enabled
    Accessible.role: Accessible.PageTab
    Accessible.name: root.text
    implicitHeight: d.cellHeight
    implicitWidth: d.iconOnly
        ? d.cellHeight
        : (d.isHorizontalLine
           ? root.implicitContentWidth
           : Math.max(d.cellHeight, root.implicitContentWidth + d.hPad * 2))
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    onClicked: {
        if (d.bar && d.tabIndex >= 0)
            d.bar._activateIndex(d.tabIndex);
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

        property TabBar bar: null
        property int tabIndex: -1
        property bool keyboardFocus: false

        readonly property bool vertical: d.bar !== null && d.bar.orientation === Qt.Vertical
        readonly property int barVariant: d.bar ? d.bar.variant : TabBar.Segmented
        readonly property int barSize: d.bar ? d.bar.size : TabBar.MD
        readonly property bool accentPill: d.bar !== null && d.bar._useAccentPill
        readonly property bool hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
        readonly property bool hasText: root.text.length > 0
        readonly property bool hasBadge: root.badge.length > 0
        readonly property bool iconOnly: d.hasIcon && !d.hasText && !d.hasBadge && !d.vertical

        readonly property bool isHorizontalLine: d.barVariant === TabBar.Line && !d.vertical
        readonly property int cellHeight: d.bar ? d.bar._cellHeight : 28
        readonly property int fontSize: d.barSize === TabBar.LG ? Theme.fontSizeBase
            : (d.barSize === TabBar.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
        readonly property int iconSize: d.barSize === TabBar.LG ? 15 : (d.barSize === TabBar.SM ? 13 : 14)
        readonly property int hPad: d.isHorizontalLine ? 0 : (d.barSize === TabBar.LG ? 14 : (d.barSize === TabBar.SM ? 9 : 11))
        readonly property int gap: d.barSize === TabBar.SM ? 5 : 6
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
        if (!d.bar || d.vertical)
            return;
        d.bar._moveFocus(d.tabIndex, -1);
        event.accepted = true;
    }

    Keys.onRightPressed: event => {
        if (!d.bar || d.vertical)
            return;
        d.bar._moveFocus(d.tabIndex, 1);
        event.accepted = true;
    }

    Keys.onUpPressed: event => {
        if (!d.bar || !d.vertical)
            return;
        d.bar._moveFocus(d.tabIndex, -1);
        event.accepted = true;
    }

    Keys.onDownPressed: event => {
        if (!d.bar || !d.vertical)
            return;
        d.bar._moveFocus(d.tabIndex, 1);
        event.accepted = true;
    }

    Keys.onPressed: event => {
        if (!d.bar)
            return;
        if (event.key === Qt.Key_Home) {
            d.bar._focusEdge(true);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            d.bar._focusEdge(false);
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
                enabled: !Theme.paletteTransitioning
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
            opacity: d.keyboardFocus ? 1.0 : 0.0
            visible: d.keyboardFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    contentItem: Item {
        implicitWidth: d.vertical ? vRow.implicitWidth : hRow.implicitWidth
        implicitHeight: d.vertical ? vRow.implicitHeight : hRow.implicitHeight

        Row {
            id: hRow

            visible: !d.vertical
            anchors.centerIn: parent
            spacing: d.gap

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: d.hasIcon
                code: root.iconCode
                source: root.iconSource
                size: d.iconSize
                color: root.iconColor
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: d.hasText
                text: root.text
                color: root.labelColor
                font.family: Theme.fontFamily
                font.pixelSize: d.fontSize
                font.weight: Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: d.hasBadge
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

            visible: d.vertical
            anchors.fill: parent
            anchors.leftMargin: d.hPad
            anchors.rightMargin: d.hPad
            spacing: d.gap

            Icon {
                visible: d.hasIcon
                code: root.iconCode
                source: root.iconSource
                size: d.iconSize
                color: root.iconColor
            }

            Text {
                Layout.fillWidth: true
                visible: d.hasText
                text: root.text
                color: root.labelColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: d.fontSize
                font.weight: Font.Normal
                renderType: Text.QtRendering

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Rectangle {
                visible: d.hasBadge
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
