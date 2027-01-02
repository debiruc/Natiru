pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

// Structured content container built on the shared SurfacePlate with optional header, footer, and interactive click semantics
Item {
    id: root

    enum Variant {
        Solid,
        Elevated,
        Outline,
        Ghost
    }

    property int variant: Card.Solid
    property string title: ""
    property string description: ""
    property real radius: Theme.radiusCard
    property real padding: Theme.spacingLarge
    property real spacing: Theme.spacingMedium
    property bool interactive: false
    property bool selected: false
    property bool showHeaderDivider: false
    property bool showFooterDivider: true

    property alias headerExtra: headerExtraSlot.data
    property alias footer: footerSlot.data
    default property alias content: bodySlot.data

    readonly property bool hovered: cardHover.hovered && root.enabled
    readonly property bool pressed: cardArea.pressed && root.enabled
    readonly property bool focused: root.activeFocus
    readonly property bool visualFocus: root.interactive && root._keyboardFocus

    signal clicked()

    property bool _keyboardFocus: false
    property bool _mousePressed: false

    readonly property bool _isSolid: root.variant === Card.Solid
    readonly property bool _isElevated: root.variant === Card.Elevated
    readonly property bool _isOutline: root.variant === Card.Outline
    readonly property bool _isGhost: root.variant === Card.Ghost
    readonly property bool _hasHeader: root.title.length > 0 || root.description.length > 0 || headerExtraSlot.children.length > 0
    readonly property bool _hasBody: bodySlot.children.length > 0
    readonly property bool _hasFooter: footerSlot.children.length > 0

    property color fillColor: {
        const base = root._isElevated ? Theme.elevatedColor : Theme.surfaceColor;
        const hoverFill = root._isGhost || root._isOutline
            ? Theme.fillHover
            : Theme.mix(base, Theme.textColor, Theme.components.cardSelectedMix);
        if (root.selected)
            return root._isGhost || root._isOutline ? Theme.fillFaint : hoverFill;
        if (root._isGhost || root._isOutline)
            return root.interactive && (root.hovered || root.pressed) ? Theme.fillFaint : "transparent";
        if (!root.interactive)
            return base;
        if (root.hovered || root.pressed)
            return Theme.mix(base, Theme.textColor, Theme.components.cardHoverMix);
        return base;
    }

    property color borderColor: {
        if (root._isGhost && !root.selected && !(root.interactive && (root.hovered || root.pressed)))
            return "transparent";
        if (root.selected)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.cardActiveBorderMix);
        if (root.interactive && (root.hovered || root.pressed))
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.cardActiveBorderMix);
        if (root._isOutline)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.cardOutlineMix);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.components.cardBorderMix);
    }

    property color titleColor: root.selected ? Theme.accentTextColor : Theme.textColor

    activeFocusOnTab: root.interactive && root.enabled
    implicitWidth: Math.max(Theme.components.cardMinWidth, cardCol.implicitWidth + root.padding * 2)
    implicitHeight: cardCol.implicitHeight + root.padding * 2
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: root.interactive ? Accessible.Button : Accessible.Grouping
    Accessible.name: root.title

    onActiveFocusChanged: {
        if (!activeFocus || !root.interactive) {
            root._keyboardFocus = false;
            root._mousePressed = false;
        } else {
            root._keyboardFocus = !root._mousePressed;
        }
    }

    HoverHandler {
        id: cardHover

        enabled: root.interactive && root.enabled
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Keys.onReturnPressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    Keys.onSpacePressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -Theme.components.focusMargin
        antialiasing: true
        color: "transparent"
        border.width: Theme.components.focusWidth
        border.color: Theme.accentBorderColor
        radius: root.radius + 2.5
        opacity: root.interactive && root._keyboardFocus ? 1.0 : 0.0
        visible: (root.interactive && root._keyboardFocus) || opacity > 0.001

        Behavior on opacity {
            OpacityAnimator {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    SurfacePlate {
        id: plate

        anchors.fill: parent
        radius: root.radius
        fillColor: root.fillColor
        borderColor: root.borderColor
        showBorder: root.borderColor.a > 0
        topSheen: Theme.isDark && (root._isSolid || root._isElevated) && !root.selected
    }

    // Sits underneath cardCol so interactive child controls keep click priority
    MouseArea {
        id: cardArea

        anchors.fill: parent
        visible: root.interactive && root.enabled
        enabled: root.interactive && root.enabled
        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: root._mousePressed = true
        onReleased: root._mousePressed = false
        onClicked: root.clicked()
    }

    ColumnLayout {
        id: cardCol

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: root.spacing

        RowLayout {
            Layout.fillWidth: true
            visible: root._hasHeader
            spacing: Theme.spacingMedium

            Column {
                Layout.fillWidth: true
                spacing: Theme.components.cardHeaderGap
                visible: root.title.length > 0 || root.description.length > 0

                Text {
                    width: parent.width
                    visible: root.title.length > 0
                    text: root.title
                    color: root.titleColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeBase
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }

                Text {
                    width: parent.width
                    visible: root.description.length > 0
                    text: root.description
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }

            Row {
                id: headerExtraSlot

                Layout.alignment: Qt.AlignTop
                spacing: Theme.spacingSmall
                visible: children.length > 0
            }
        }

        Divider {
            Layout.fillWidth: true
            visible: root._hasHeader && root.showHeaderDivider && (root._hasBody || root._hasFooter)
        }

        ColumnLayout {
            id: bodySlot

            Layout.fillWidth: true
            spacing: root.spacing
            visible: root._hasBody
        }

        Divider {
            Layout.fillWidth: true
            visible: root._hasFooter && root.showFooterDivider && (root._hasHeader || root._hasBody)
        }

        RowLayout {
            id: footerSlot

            Layout.fillWidth: true
            spacing: Theme.spacingSmall
            visible: root._hasFooter
        }
    }
}
