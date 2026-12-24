pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

// Declarative action row for Menu with icon alignment, shortcut hint, checkable state, and destructive tone
Item {
    id: root

    readonly property string natiruMenuRole: "item"

    property string text: ""
    property string description: ""
    property int iconCode: 0
    property url iconSource
    property string shortcut: ""
    property bool destructive: false
    property bool checkable: false
    property bool checked: false
    property bool closeOnTrigger: true

    // Driven by the parent Menu to unify mouse hover, keyboard highlight, and icon column alignment
    property bool _highlighted: false
    property bool _reserveIconSlot: false
    property bool _menuConnected: false

    signal triggered()
    signal _hoveredIn()
    signal _hoveredOut()
    signal _activated()

    function trigger() {
        if (!root.enabled)
            return;
        if (root.checkable)
            root.checked = !root.checked;
        root.triggered();
    }

    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _leadingCheck: root.checkable && !root._hasIcon
    readonly property bool _trailingCheck: root.checkable && root._hasIcon
    readonly property bool _showLeadingSlot: root._hasIcon || root._leadingCheck || root._reserveIconSlot

    readonly property color _bgColor: {
        if (!root._highlighted || !root.enabled)
            return "transparent";
        if (root.destructive)
            return Theme.withAlpha(Theme.dangerColor, Theme.isDark ? 0.14 : 0.10);
        return Theme.fillHover;
    }

    readonly property color _labelColor: root.destructive ? Theme.dangerColor : Theme.textColor
    readonly property color _iconColor: {
        if (root.destructive)
            return Theme.dangerColor;
        return root._highlighted ? Theme.textColor : Theme.mutedTextColor;
    }

    implicitWidth: Math.ceil(
        20
        + (root._showLeadingSlot ? 14 + 8 : 0)
        + Math.max(labelText.implicitWidth, root.description.length > 0 ? descText.implicitWidth : 0)
        + (root.shortcut.length > 0 ? 18 + shortcutText.implicitWidth : 0)
        + (root._trailingCheck ? 10 + 13 : 0))
    implicitHeight: root.description.length > 0 ? 44 : 30
    height: implicitHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.MenuItem
    Accessible.name: root.text

    Rectangle {
        anchors.fill: parent
        antialiasing: true
        radius: Theme.radiusSmall
        color: root._bgColor

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: 85
                easing.type: Easing.OutCubic
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        Item {
            visible: root._showLeadingSlot
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14

            Icon {
                anchors.centerIn: parent
                visible: root._hasIcon
                code: root.iconCode
                source: root.iconSource
                size: 14
                color: root._iconColor
            }

            MicroGlyph {
                anchors.centerIn: parent
                visible: root._leadingCheck && root.checked
                kind: MicroGlyph.Check
                size: 13
                color: root.destructive ? Theme.dangerColor : Theme.accentTextColor
            }
        }

        Column {
            Layout.fillWidth: true
            spacing: 1

            Text {
                id: labelText

                width: parent.width
                text: root.text
                color: root._labelColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                renderType: Text.QtRendering
            }

            Text {
                id: descText

                width: parent.width
                visible: root.description.length > 0
                text: root.description
                color: Theme.placeholderTextColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }

        Text {
            id: shortcutText

            visible: root.shortcut.length > 0
            text: root.shortcut
            color: root.destructive ? Theme.withAlpha(Theme.dangerColor, 0.72) : Theme.placeholderTextColor
            font.family: Theme.monoFontFamily
            font.pixelSize: Theme.fontSizeMicro
            renderType: Text.QtRendering
        }

        MicroGlyph {
            visible: root._trailingCheck && root.checked
            kind: MicroGlyph.Check
            size: 13
            color: root.destructive ? Theme.dangerColor : Theme.accentTextColor
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: root.enabled
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: root._hoveredIn()
        onExited: root._hoveredOut()
        onClicked: root._activated()
    }
}
