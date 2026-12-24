pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

// Individual collapsible panel usable inside an Accordion or standalone with smooth height/opacity transitions
Item {
    id: root

    property var value: ""
    property string title: ""
    property string subtitle: ""
    property int iconCode: 0
    property url iconSource
    property bool expanded: false
    property bool animated: true
    property int variant: Accordion.Bordered
    property int size: Accordion.MD
    property real radius: Theme.radiusCard

    property alias headerExtra: headerExtraSlot.data
    default property alias content: bodyCol.data

    signal toggled(bool expanded)

    property Accordion _accordion: null
    property int _itemIndex: 0
    property bool _isFirst: true
    property bool _isLast: true
    property bool _ready: false
    property bool _keyboardFocus: false

    readonly property int _variant: root._accordion ? root._accordion.variant : root.variant
    readonly property int _size: root._accordion ? root._accordion.size : root.size
    readonly property real _radius: root._accordion ? root._accordion.radius : root.radius
    readonly property bool _animated: root._accordion ? (root._accordion.animated && root.animated) : root.animated

    readonly property bool _isBordered: root._variant === Accordion.Bordered
    readonly property bool _isSeparated: root._variant === Accordion.Separated
    readonly property bool _isFlush: root._variant === Accordion.Flush
    readonly property bool _ownFrame: root._isSeparated || (root._accordion === null && root._isBordered)

    readonly property int _hPad: root._size === Accordion.LG ? 16 : (root._size === Accordion.SM ? 11 : 14)
    readonly property int _vPad: root._size === Accordion.LG ? 12 : (root._size === Accordion.SM ? 8 : 10)
    readonly property int _headerMinH: root._size === Accordion.LG ? 48 : (root._size === Accordion.SM ? 36 : 42)
    readonly property int _titleSize: root._size === Accordion.LG ? Theme.fontSizeBase
        : (root._size === Accordion.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    readonly property int _iconSize: root._size === Accordion.LG ? 15 : (root._size === Accordion.SM ? 13 : 14)
    readonly property int _bodyTopPad: root._isFlush ? 2 : root._vPad
    readonly property int _bodyBottomPad: root._isFlush ? (root._vPad + 4) : root._vPad
    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property real _topCornerRadius: root._ownFrame
        ? Math.max(0, root._radius - 1)
        : (root._isBordered && root._isFirst ? Math.max(0, root._radius - 1) : 0)
    readonly property real _bottomCornerRadius: {
        if (root.expanded || bodyClip.height > 0.5)
            return 0;
        if (root._ownFrame)
            return Math.max(0, root._radius - 1);
        if (root._isBordered && root._isLast)
            return Math.max(0, root._radius - 1);
        return 0;
    }

    function focusHeader() {
        root._keyboardFocus = true;
        headerItem.forceActiveFocus(Qt.TabFocusReason);
    }

    function _triggerToggle() {
        if (!root.enabled)
            return;
        if (root._accordion) {
            root._accordion._handleItemToggle(root);
        } else {
            root.expanded = !root.expanded;
            root.toggled(root.expanded);
        }
    }

    implicitWidth: 320
    implicitHeight: headerItem.height + bodyClip.height + (bottomRule.visible ? Theme.hairlineWidth : 0)
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    Component.onCompleted: Qt.callLater(() => { root._ready = true; })

    SurfacePlate {
        id: ownPlate

        anchors.fill: parent
        visible: root._ownFrame
        radius: root._radius
        fillColor: Theme.surfaceColor
        borderColor: root._keyboardFocus && headerItem.activeFocus
            ? Theme.mix(Theme.surfaceColor, Theme.accentColor, Theme.isDark ? 0.65 : 0.78)
            : Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.11 : 0.12)
        topSheen: Theme.isDark
    }

    Item {
        id: headerItem

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.max(root._headerMinH, headerRow.implicitHeight + root._vPad * 2)
        activeFocusOnTab: root.enabled
        Accessible.role: Accessible.Button
        Accessible.name: root.title

        onActiveFocusChanged: {
            if (!activeFocus)
                root._keyboardFocus = false;
        }

        Keys.onSpacePressed: event => {
            root._keyboardFocus = true;
            root._triggerToggle();
            event.accepted = true;
        }

        Keys.onReturnPressed: event => {
            root._keyboardFocus = true;
            root._triggerToggle();
            event.accepted = true;
        }

        Keys.onEnterPressed: event => {
            root._keyboardFocus = true;
            root._triggerToggle();
            event.accepted = true;
        }

        Keys.onDownPressed: event => {
            if (root._accordion) {
                root._accordion._focusNeighbor(root, 1);
                event.accepted = true;
            }
        }

        Keys.onUpPressed: event => {
            if (root._accordion) {
                root._accordion._focusNeighbor(root, -1);
                event.accepted = true;
            }
        }

        Keys.onPressed: event => {
            if (root._accordion && event.key === Qt.Key_Home) {
                root._accordion._focusEdge(true);
                event.accepted = true;
            } else if (root._accordion && event.key === Qt.Key_End) {
                root._accordion._focusEdge(false);
                event.accepted = true;
            }
        }

        HoverHandler {
            id: headerHover

            enabled: root.enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        }

        Rectangle {
            visible: !root._isFlush
            anchors.fill: parent
            anchors.margins: root._ownFrame || root._isBordered ? Theme.hairlineWidth : 0
            antialiasing: true
            topLeftRadius: root._topCornerRadius
            topRightRadius: root._topCornerRadius
            bottomLeftRadius: root._bottomCornerRadius
            bottomRightRadius: root._bottomCornerRadius
            color: (headerHover.hovered && root.enabled)
                ? Theme.fillFaint
                : (root._keyboardFocus && headerItem.activeFocus && !root._ownFrame ? Theme.fillFaint : "transparent")

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: root.enabled
            enabled: root.enabled
            cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                root._keyboardFocus = false;
                root._triggerToggle();
            }
        }

        RowLayout {
            id: headerRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root._isFlush ? 2 : root._hPad
            anchors.rightMargin: root._isFlush ? 2 : root._hPad
            spacing: Theme.spacingMedium

            Icon {
                visible: root._hasIcon
                code: root.iconCode
                source: root.iconSource
                size: root._iconSize
                color: root.expanded ? Theme.textColor : Theme.mutedTextColor
            }

            Column {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    width: parent.width
                    text: root.title
                    color: (root._isFlush && root._keyboardFocus && headerItem.activeFocus)
                        ? Theme.accentTextColor
                        : Theme.textColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root._titleSize
                    font.weight: Font.Medium
                    font.underline: root._isFlush && ((headerHover.hovered && root.enabled) || (root._keyboardFocus && headerItem.activeFocus))
                    renderType: Text.QtRendering
                }

                Text {
                    width: parent.width
                    visible: root.subtitle.length > 0
                    text: root.subtitle
                    color: Theme.mutedTextColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }

            RowLayout {
                id: headerExtraSlot

                spacing: Theme.spacingXS
                visible: children.length > 0
            }

            MicroGlyph {
                kind: MicroGlyph.ChevronDown
                size: root._size === Accordion.SM ? 12 : 13
                color: (root._keyboardFocus && headerItem.activeFocus)
                    ? Theme.accentTextColor
                    : (headerHover.hovered || root.expanded ? Theme.textColor : Theme.placeholderTextColor)
                rotation: root.expanded ? 180 : 0

                Behavior on rotation {
                    enabled: root._ready && root._animated

                    RotationAnimator {
                        duration: 185
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    Item {
        id: bodyClip

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerItem.bottom
        clip: true
        height: root.expanded ? bodyInner.implicitHeight : 0
        opacity: root.expanded ? 1.0 : 0.0
        visible: height > 0.5

        Behavior on height {
            enabled: root._ready && root._animated

            NumberAnimation {
                duration: 210
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            enabled: root._ready && root._animated

            NumberAnimation {
                duration: 170
                easing.type: Easing.OutCubic
            }
        }

        Item {
            id: bodyInner

            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: bodyCol.implicitHeight + root._bodyTopPad + root._bodyBottomPad

            ColumnLayout {
                id: bodyCol

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: root._isFlush ? 2 : root._hPad
                anchors.rightMargin: root._isFlush ? 2 : root._hPad
                anchors.topMargin: root._bodyTopPad
                spacing: Theme.spacingSmall
            }
        }
    }

    Divider {
        id: bottomRule

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        visible: root._isFlush || (root._accordion !== null && root._isBordered && !root._isLast)
    }
}
