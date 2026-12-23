pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Templates as T
import QtQuick.Layouts
import Natiru.Core

/* Navigation or action row inside a Sidebar. Extends Basic.AbstractButton so background: and contentItem:
 * can be replaced lazily, supports one nested level of SidebarItem children inline or in a rail popover,
 * hover-revealed actions, badge, filter matching, and keyboard navigation */
Basic.AbstractButton {
    id: root

    property bool _sidebarItem: true
    property Sidebar _sidebar: null
    property Sidebar sidebar: root._sidebar

    property var value: undefined
    property string description: ""
    property var keywords: []
    property int iconCode: 0
    property url iconSource
    property string badge: ""
    property int badgeTone: Badge.Neutral
    // Overriding the arrow-key contract from Basic.AbstractButton's default focus handling
    property alias actions: actionSlot.data

    property bool expanded: false
    default property alias subItems: subColumn.data

    property int itemHeight: 32
    property real radius: Theme.radiusSmall
    property color fillColor: "transparent"
    property color hoverFill: Theme.fillHover
    property color pressedFill: Theme.fillPressed
    property color activeFill: Theme.accentSoftColor
    property color textColor: Theme.textColor
    property color activeTextColor: Theme.accentTextColor
    property color iconColor: Theme.mutedTextColor
    property color activeIconColor: Theme.accentTextColor
    property int iconSize: 15
    property int depth: 0
    property string tooltipText: root.text

    readonly property bool collapsed: root._sidebar ? root._sidebar.effectivelyCollapsed : false
    readonly property bool isIconRail: root._sidebar ? root._sidebar.isIconRail : false
    readonly property bool selected: root.value !== undefined && root._sidebar !== null
        && root._sidebar.currentValue === root.value
    readonly property bool focused: root.activeFocus
    readonly property bool hasChildren: root._subItems.length > 0

    property var _subItems: []
    property bool _filterActive: false
    property bool _filterMatched: true
    property bool _filteredOut: false
    property bool _childMatched: false
    property bool _actionHovered: false

    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _hasText: root.text.length > 0
    readonly property bool _hasDescription: root.description.length > 0
    readonly property bool _hasBadge: root.badge.length > 0
    readonly property bool _effectiveExpanded: root.expanded || (root._filterActive && root._childMatched)
    readonly property bool _showActions: !root.isIconRail
        && (root.hovered || root.pressed || root.visualFocus || root._actionHovered)
    readonly property real _railProgress: root._sidebar ? root._sidebar.iconRailProgress : 0.0
    readonly property real _railContentOpacity: root._sidebar ? root._sidebar.railContentOpacity : 1.0
    readonly property real _expandedItemWidth: root._sidebar
        ? Math.max(0, root._sidebar.expandedContentWidth - Theme.spacingSmall * 2) : root.width
    readonly property real _gap: 8
    readonly property real _hPad: 10
    readonly property real _guideLineLeft: root._hPad + Math.round(root.iconSize * 0.5)
    readonly property real _indent: root.depth > 0 ? (root._guideLineLeft + 8) : 0
    readonly property real _collapsedIconX: {
        const railInner = Math.max(0, (root._sidebar ? root._sidebar.collapsedWidth : 52) - Theme.spacingSmall * 2);
        return Math.floor((railInner - root.iconSize) * 0.5);
    }
    readonly property real _tailLeft: root._hasIcon
        ? (root._hPad + root._indent + root.iconSize + root._gap) : (root._hPad + root._indent)
    readonly property real _expandedRowHeight: root._hasDescription
        ? Math.max(root.itemHeight, 46) : root.itemHeight
    readonly property real _rowHeight: root._expandedRowHeight
        + (root.itemHeight - root._expandedRowHeight) * root._railProgress

    readonly property color _currentFill: {
        if (!root.enabled)
            return "transparent";
        if (root.selected)
            return root.activeFill;
        if (root.pressed && root.value === undefined)
            return root.pressedFill;
        if (root.hovered)
            return root.hoverFill;
        return root.fillColor;
    }
    readonly property color _labelColor: root.selected ? root.activeTextColor
        : (root.enabled ? root.textColor : Theme.faintTextColor)
    readonly property color _iconTint: root.selected ? root.activeIconColor
        : (root.hovered && root.enabled ? Theme.textColor : root.iconColor)

    function isShown(): bool {
        if (!root.visible || root._filteredOut)
            return false;
        let cur = root.parent;
        while (cur && cur !== root._sidebar) {
            if (!cur.visible || cur.height <= 0.5)
                return false;
            cur = cur.parent;
        }
        return true;
    }

    function _syncSelected() {
        // Selection is derived from the sidebar currentValue binding; nothing to push imperatively
    }

    function _matches(queryLower: string): bool {
        const text = root.text.toLowerCase();
        if (text.length > 0 && text.indexOf(queryLower) >= 0)
            return true;
        const desc = root.description.toLowerCase();
        if (desc.length > 0 && desc.indexOf(queryLower) >= 0)
            return true;
        const kw = root.keywords;
        if (kw) {
            for (let i = 0; i < kw.length; ++i) {
                const word = kw[i];
                if (word !== undefined && word !== null && String(word).toLowerCase().indexOf(queryLower) >= 0)
                    return true;
            }
        }
        return false;
    }

    function _applyFilter(query: string, active: bool) {
        root._filterActive = active;
        if (!active) {
            root._filterMatched = true;
            root._filteredOut = false;
            root._childMatched = false;
            for (let i = 0; i < root._subItems.length; ++i) {
                const child = root._subItems[i] as SidebarItem;
                if (child)
                    child._applyFilter("", false);
            }
            return;
        }
        const own = root._sidebar ? root._sidebar._matchesItem(root, query) : root._matches(query.toLowerCase());
        let anyChild = false;
        for (let i = 0; i < root._subItems.length; ++i) {
            const child = root._subItems[i] as SidebarItem;
            if (!child)
                continue;
            child._applyFilter(query, true);
            if (child._filterMatched)
                anyChild = true;
        }
        root._childMatched = anyChild;
        root._filterMatched = own || anyChild;
        root._filteredOut = !root._filterMatched;
    }

    function _handleClick() {
        if (root.isIconRail && root.hasChildren) {
            railPopover.openAt(root, root.sidebar && root.sidebar.side === Sidebar.Right
                ? Popover.Left : Popover.Right);
            return;
        }
        if (root.hasChildren) {
            root.expanded = !root.expanded;
            return;
        }
        if (root._sidebar)
            root._sidebar._activateFromItem(root);
    }

    function activateItem() {
        if (root._sidebar)
            root._sidebar._activateFromItem(root);
        else
            root.clicked();
    }

    function _refreshActionHover() {
        let any = false;
        const kids = actionSlot.children;
        for (let i = 0; i < kids.length; ++i) {
            const child = kids[i];
            if (child instanceof T.AbstractButton && (child as T.AbstractButton).hovered)
                any = true;
        }
        root._actionHovered = any;
    }

    function _connectActions() {
        const kids = actionSlot.children;
        for (let i = 0; i < kids.length; ++i) {
            const child = kids[i];
            if (child instanceof T.AbstractButton) {
                const button = child as T.AbstractButton;
                try {
                    button.hoveredChanged.disconnect(root._refreshActionHover);
                } catch (err) {}
                button.hoveredChanged.connect(root._refreshActionHover);
            }
        }
        root._refreshActionHover();
    }

    function _syncSubItems() {
        const list = [];
        const kids = subColumn.children;
        for (let i = 0; i < kids.length; ++i) {
            const kid = kids[i];
            if (kid instanceof SidebarItem) {
                const sub = kid as SidebarItem;
                sub._sidebar = root._sidebar;
                sub.depth = root.depth + 1;
                sub.width = Qt.binding(function() {
                    return subColumn.width;
                });
                list.push(sub);
            } else if (kid) {
                kid.width = Qt.binding(function() {
                    return subColumn.width;
                });
            }
        }
        root._subItems = list;
        if (root._filterActive && root._sidebar)
            root._applyFilter(root._sidebar.filterText.trim(), root._sidebar.filtering);
        if (root._sidebar)
            root._sidebar._scheduleRefresh();
    }

    visible: !root._filteredOut
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.description: root.description
    Accessible.checkable: root.value !== undefined
    Accessible.checked: root.selected
    checkable: false
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    implicitWidth: parent ? parent.width : 200
    implicitHeight: root._rowHeight + subClip.height
    height: root._rowHeight + subClip.height
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity

    onClicked: root._handleClick()
    on_SidebarChanged: {
        for (let i = 0; i < root._subItems.length; ++i) {
            const child = root._subItems[i] as SidebarItem;
            if (child)
                child._sidebar = root._sidebar;
        }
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
    Keys.onUpPressed: event => {
        if (root._sidebar && root._sidebar._navigateFocus(root, -1))
            event.accepted = true;
    }
    Keys.onDownPressed: event => {
        if (root._sidebar && root._sidebar._navigateFocus(root, 1))
            event.accepted = true;
    }
    Keys.onLeftPressed: event => {
        if (root.hasChildren && root._effectiveExpanded) {
            root.expanded = false;
            event.accepted = true;
        }
    }
    Keys.onRightPressed: event => {
        if (root.hasChildren && !root._effectiveExpanded) {
            root.expanded = true;
            event.accepted = true;
        }
    }

    HoverHandler {
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
    }

    background: Item {
        Rectangle {
            id: itemBg

            x: root._indent
            y: 0
            width: parent.width - root._indent
            height: root._rowHeight
            antialiasing: true
            radius: root.radius
            color: root._currentFill

            Behavior on color {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            id: focusRing

            x: root._indent - 2
            y: -2
            width: parent.width - root._indent + 4
            height: root._rowHeight + 4
            antialiasing: true
            color: "transparent"
            border.width: 2
            border.color: Theme.accentBorderColor
            radius: root.radius + 2
            opacity: root.visualFocus ? 1.0 : 0.0
            visible: root.visualFocus || opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    contentItem: Item {
        Item {
            id: rowTop

            x: 0
            y: 0
            width: parent.width
            height: root._rowHeight
            clip: true

            // Anchor icon to the left rail column so default 52px collapse keeps zero horizontal shift
            Icon {
                id: itemIcon

                visible: root._hasIcon
                x: (root._hPad + root._indent) * (1.0 - root._railProgress)
                    + root._collapsedIconX * root._railProgress
                anchors.verticalCenter: parent.verticalCenter
                code: root.iconCode
                source: root.iconSource
                size: root.iconSize
                color: root._iconTint
            }

            // Hold expanded tail width while fading so labels and badges never squash to ellipses mid-collapse
            RowLayout {
                id: rowTail

                x: root._tailLeft
                y: 0
                width: Math.max(0, Math.max(rowTop.width, root._expandedItemWidth) - root._tailLeft - root._hPad)
                height: rowTop.height
                spacing: root._gap
                opacity: root._railContentOpacity
                visible: opacity > 0.001

                Column {
                    visible: root._hasText || root._hasDescription
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        visible: root._hasText
                        text: root.text
                        color: root._labelColor
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Normal
                        renderType: Text.QtRendering

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root._hasDescription
                        text: root.description
                        color: Theme.faintTextColor
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMicro
                        renderType: Text.QtRendering
                    }
                }

                Badge {
                    visible: root._hasBadge
                    Layout.alignment: Qt.AlignVCenter
                    text: root.badge
                    tone: root.badgeTone
                    size: Badge.SM
                }

                Row {
                    id: actionSlot

                    visible: actionSlot.children.length > 0 && root._showActions
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    opacity: root._showActions ? 1.0 : 0.0
                    enabled: root._showActions

                    onChildrenChanged: Qt.callLater(function() {
                        root._connectActions();
                        if (root._sidebar)
                            root._sidebar._scheduleRefresh();
                    })

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MicroGlyph {
                    id: chevron

                    visible: root.hasChildren
                    Layout.alignment: Qt.AlignVCenter
                    kind: MicroGlyph.ChevronRight
                    size: 12
                    color: root._iconTint
                    rotation: root._effectiveExpanded ? 90 : 0

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -5
                        enabled: root.hasChildren && !root.isIconRail
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = !root.expanded
                    }
                }
            }
        }
    }

    // Nested item area lives as a clipped sibling so it never disturbs the button's contentItem contract
    Item {
        id: subClip

        property real _toggleHeight: (root.hasChildren && root._effectiveExpanded)
            ? subColumn.implicitHeight + 2 : 0

        Behavior on _toggleHeight {
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        x: 0
        y: root._rowHeight
        width: parent ? parent.width : 0
        height: _toggleHeight * (1.0 - root._railProgress)
        clip: true
        opacity: root._railContentOpacity
        visible: root.hasChildren && height > 0.5 && opacity > 0.001

        Rectangle {
            id: guideLine

            anchors.left: parent.left
            anchors.leftMargin: root._guideLineLeft
            y: 2
            width: Theme.hairlineWidth
            height: Math.max(0, parent.height - 4)
            color: Theme.hairline
        }

        Column {
            id: subColumn

            x: 0
            y: 2
            width: Math.max(parent.width, root._expandedItemWidth)
            spacing: 2

            onChildrenChanged: Qt.callLater(root._syncSubItems)
        }
    }

    Popover {
        id: railPopover

        anchorTarget: root
        contentPadding: 6
        sectionSpacing: 0
        showFooterDivider: false
        minWidth: 168
        maxWidth: 260
        placement: root.sidebar && root.sidebar.side === Sidebar.Right ? Popover.Left : Popover.Right

        Column {
            spacing: 2

            Repeater {
                model: root._subItems

                delegate: Basic.AbstractButton {
                    id: railRow

                    required property SidebarItem modelData

                    width: 176
                    implicitHeight: 30
                    padding: 0
                    leftInset: 0
                    rightInset: 0
                    topInset: 0
                    bottomInset: 0
                    visible: !railRow.modelData._filteredOut
                    activeFocusOnTab: true
                    Accessible.role: Accessible.Button
                    Accessible.name: railRow.modelData.text
                    Accessible.checked: railRow.modelData.selected

                    onClicked: {
                        const target = railRow.modelData;
                        railPopover.dismiss();
                        target.activateItem();
                    }

                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }

                    background: Rectangle {
                        antialiasing: true
                        radius: Theme.radiusSmall
                        color: railRow.modelData.selected ? Theme.accentSoftColor
                            : (railRow.hovered ? Theme.fillFaint : "transparent")
                    }

                    contentItem: RowLayout {
                        spacing: 8

                        Icon {
                            visible: railRow.modelData.iconCode > 0
                                || railRow.modelData.iconSource.toString().length > 0
                            Layout.preferredWidth: visible ? 14 : 0
                            Layout.preferredHeight: 14
                            code: railRow.modelData.iconCode
                            source: railRow.modelData.iconSource
                            size: 14
                            color: railRow.modelData.selected ? Theme.accentTextColor : Theme.mutedTextColor
                        }

                        Text {
                            Layout.fillWidth: true
                            text: railRow.modelData.text
                            color: railRow.modelData.selected ? Theme.accentTextColor : Theme.textColor
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            renderType: Text.QtRendering
                        }
                    }
                }
            }
        }
    }

    Tooltip {
        target: root
        enabled: root.isIconRail && !root.hasChildren && root.tooltipText.length > 0
        text: root.tooltipText
        placement: root.sidebar && root.sidebar.side === Sidebar.Right ? Tooltip.Left : Tooltip.Right
    }
}
