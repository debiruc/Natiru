pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Sidebar state hub and layout shell. Owns the plate, fixed header / elastic scrolling content / fixed footer
 * slots, collapse, drag-to-resize, data-only filtering, and selection sync. Slots are declared
 * as SidebarHeader / SidebarContent / SidebarFooter children; any plain child falls into the content region */
FocusScope {
    id: root

    enum Side {
        Left,
        Right
    }

    enum Variant {
        Docked,
        Floating,
        Inset
    }

    enum Collapsible {
        None,
        Icon,
        Offcanvas
    }

    property int side: Sidebar.Left
    property int variant: Sidebar.Variant.Docked
    property int collapsible: Sidebar.Collapsible.Icon
    property bool collapsed: false
    property real expandedWidth: Theme.sideBarWidth
    property real collapsedWidth: 52
    property bool resizable: false
    property real minWidth: 180
    property real maxWidth: 420
    property real snapCollapseWidth: -1

    property var currentValue: undefined
    property string filterText: ""
    property var filterFunction: null

    property color fillColor: root._isFloating ? Theme.elevatedColor : Theme.surfaceColor
    property color borderColor: Theme.hairline
    property bool showBorder: true
    property real radius: root._floatingSurface ? Theme.radiusCard : 0
    property real topLeftRadius: -1
    property real topRightRadius: -1
    property real bottomRightRadius: -1
    property real bottomLeftRadius: -1
    property bool drawTop: true
    property bool drawRight: true
    property bool drawBottom: true
    property bool drawLeft: true
    property real insetMargin: Theme.spacingSmall

    readonly property bool isIconRail: root.collapsible === Sidebar.Collapsible.Icon && root.collapsed
    readonly property bool effectivelyCollapsed: root.collapsible !== Sidebar.Collapsible.None && root.collapsed
    readonly property real expandedContentWidth: root._userWidth
    readonly property real collapseProgress: {
        if (root.collapsible === Sidebar.Collapsible.None)
            return 0.0;
        const targetCollapsed = root.collapsible === Sidebar.Collapsible.Icon ? root.collapsedWidth : 0;
        const span = Math.max(1, root._userWidth - targetCollapsed);
        return Math.max(0.0, Math.min(1.0, (root._userWidth - root._animWidth) / span));
    }
    readonly property real contentOpacity: {
        if (root.collapsible === Sidebar.Collapsible.Offcanvas)
            return Math.max(0.0, Math.min(1.0, 1.0 - root.collapseProgress * 1.15));
        return Math.max(0.0, Math.min(1.0, 1.0 - root.collapseProgress / 0.48));
    }
    readonly property real iconRailProgress: root.collapsible === Sidebar.Collapsible.Icon ? root.collapseProgress : 0.0
    readonly property real railContentOpacity: root.collapsible === Sidebar.Collapsible.Icon ? root.contentOpacity : 1.0
    readonly property bool filtering: root.filterText.trim().length > 0
    readonly property int visibleItemCount: root._visibleItemCount
    readonly property bool hasFilterMatches: root.visibleItemCount > 0
    readonly property bool resizing: root._resizing

    signal activated(var value)
    signal toggled(bool collapsed)
    signal widthResized(real width)

    // Declared slot components or plain items land here, then route into the three layout slots
    default property alias content: stagingHolder.data

    readonly property bool _isLeft: root.side === Sidebar.Left
    readonly property bool _isRight: root.side === Sidebar.Right
    readonly property bool _isFloating: root.variant === Sidebar.Variant.Floating
    readonly property bool _isInset: root.variant === Sidebar.Variant.Inset
    readonly property bool _floatingSurface: root._isFloating || root._isInset
    readonly property real _dockedWidth: {
        if (root.collapsible === Sidebar.Collapsible.None || !root.collapsed)
            return root._userWidth;
        if (root.collapsible === Sidebar.Collapsible.Icon)
            return root.collapsedWidth;
        return 0;
    }
    readonly property real _effectiveSnapCollapse: root.snapCollapseWidth >= 0
        ? root.snapCollapseWidth
        : Math.max(root.collapsedWidth + 16, root.minWidth - 24)
    readonly property real _edgeInset: root._floatingSurface && root._dockedWidth > 0 ? root.insetMargin : 0
    readonly property real _animateDuration: root._resizing ? 0 : Theme.durationNormal

    property real _animWidth: root._dockedWidth
    readonly property real _outerWidth: root._animWidth + root._edgeInset * 2

    Behavior on _animWidth {
        enabled: root._animateDuration > 0

        NumberAnimation {
            duration: root._animateDuration
            easing.type: Easing.OutCubic
        }
    }

    property var _items: []
    property Item _header: null
    property Item _content: null
    property Item _footer: null
    property real _userWidth: root.expandedWidth
    property bool _resizing: false
    property bool _dragFromCollapsed: false
    property bool _expandedDuringDrag: false
    property real _dragStartWidth: 0
    property real _dragStartX: 0
    property bool _destroyed: false
    property bool _routing: false
    property bool _routeQueued: false
    property bool _refreshQueued: false
    property bool _selectionSyncing: false
    property var _watched: []
    property var _groups: []
    property int _visibleItemCount: 0

    function toggle() {
        if (root.collapsible !== Sidebar.Collapsible.None)
            root.collapsed = !root.collapsed;
    }

    function expand() {
        root.collapsed = false;
    }

    function collapse() {
        if (root.collapsible !== Sidebar.Collapsible.None)
            root.collapsed = true;
    }

    function resetWidth() {
        const next = Math.max(root.minWidth, Math.min(root.maxWidth, root.expandedWidth));
        root._userWidth = next;
        root.widthResized(next);
    }

    function _matchesItem(item: SidebarItem, query: string): bool {
        if (typeof root.filterFunction === "function") {
            try {
                return Boolean(root.filterFunction.call(root, item, query));
            } catch (err) {
                console.warn("Sidebar: filterFunction threw, falling back to default matching");
            }
        }
        const q = query.toLowerCase();
        if (item.text.length > 0 && item.text.toLowerCase().indexOf(q) >= 0)
            return true;
        if (item.description.length > 0 && item.description.toLowerCase().indexOf(q) >= 0)
            return true;
        const kw = item.keywords;
        if (kw) {
            for (let i = 0; i < kw.length; ++i) {
                const word = kw[i];
                if (word !== undefined && word !== null && String(word).toLowerCase().indexOf(q) >= 0)
                    return true;
            }
        }
        return false;
    }

    function _activateFromItem(item: SidebarItem) {
        if (!item)
            return;
        if (item.value !== undefined) {
            root._selectionSyncing = true;
            root.currentValue = item.value;
            root._selectionSyncing = false;
            root.activated(item.value);
        }
        root._notifyItems();
    }

    function _notifyItems() {
        for (let i = 0; i < root._watched.length; ++i) {
            const item = root._watched[i];
            if (item instanceof SidebarItem)
                (item as SidebarItem)._syncSelected();
        }
    }

    function _countVisible(): int {
        let count = 0;
        const list = root._items;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (item instanceof SidebarItem && (item as SidebarItem).isShown())
                count += 1;
        }
        return count;
    }

    function _focusableItems(): var {
        const out = [];
        const list = root._items;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (item instanceof SidebarItem) {
                const candidate = item as SidebarItem;
                if (candidate.enabled && candidate.isShown())
                    out.push(candidate);
            }
        }
        return out;
    }

    function _navigateFocus(from: SidebarItem, step: int): bool {
        const list = root._focusableItems();
        if (list.length === 0)
            return false;
        let idx = -1;
        for (let i = 0; i < list.length; ++i) {
            if (list[i] === from) {
                idx = i;
                break;
            }
        }
        if (idx < 0)
            return false;
        const n = list.length;
        for (let k = 1; k <= n; ++k) {
            const next = list[((idx + step * k) % n + n) % n];
            if (next instanceof SidebarItem) {
                const target = next as SidebarItem;
                if (target.enabled) {
                    target.forceActiveFocus(Qt.TabFocusReason);
                    return true;
                }
            }
        }
        return false;
    }

    function _collectFrom(node: Item, out: var) {
        if (!node)
            return;
        const kids = node.children;
        for (let i = 0; i < kids.length; ++i) {
            const kid = kids[i];
            if (!kid)
                continue;
            if (kid instanceof SidebarItem) {
                const item = kid as SidebarItem;
                item.sidebar = root;
                root._watch(item);
                out.push(item);
            } else if (kid instanceof SidebarGroup) {
                const group = kid as SidebarGroup;
                group._sidebar = root;
                root._groups.push(group);
            } else if (kid instanceof SidebarHeader) {
                (kid as SidebarHeader).sidebar = root;
            } else if (kid instanceof SidebarContent) {
                (kid as SidebarContent).sidebar = root;
            } else if (kid instanceof SidebarFooter) {
                (kid as SidebarFooter).sidebar = root;
            }
            root._collectFrom(kid, out);
        }
    }

    function _watch(item: SidebarItem) {
        if (!item)
            return;
        for (let i = 0; i < root._watched.length; ++i) {
            if (root._watched[i] === item)
                return;
        }
        root._watched.push(item);
        item.visibleChanged.connect(root._scheduleRefresh);
    }

    function _unwatchStale(alive: var) {
        const keep = [];
        for (let i = 0; i < root._watched.length; ++i) {
            const item = root._watched[i];
            let found = false;
            for (let j = 0; j < alive.length; ++j) {
                if (alive[j] === item) {
                    found = true;
                    break;
                }
            }
            if (found) {
                keep.push(item);
            } else if (item) {
                try {
                    item.visibleChanged.disconnect(root._scheduleRefresh);
                } catch (err) {}
            }
        }
        root._watched = keep;
    }

    function _refreshItems() {
        if (root._destroyed)
            return;
        const items = [];
        root._groups = [];
        root._collectFrom(root._header, items);
        root._collectFrom(root._content, items);
        root._collectFrom(root._footer, items);
        root._unwatchStale(items);
        root._items = items;
        const query = root.filterText.trim();
        const active = query.length > 0;
        for (let i = 0; i < items.length; ++i) {
            const item = items[i];
            if (item instanceof SidebarItem)
                (item as SidebarItem)._applyFilter(query, active);
        }
        // Groups were collected before their descendants, so walk backward to resolve nested groups first
        for (let i = root._groups.length - 1; i >= 0; --i) {
            const group = root._groups[i];
            if (group)
                group._updateFilterVisibility(active);
        }
        let firstSeen = false;
        for (let i = 0; i < root._groups.length; ++i) {
            const group = root._groups[i] as SidebarGroup;
            if (!group)
                continue;
            const isFirst = !firstSeen && !group._filteredOut;
            if (group._isFirstVisible !== isFirst)
                group._isFirstVisible = isFirst;
            if (isFirst)
                firstSeen = true;
        }
        root._visibleItemCount = root._countVisible();
        root._notifyItems();
    }

    function _scheduleRefresh() {
        if (root._destroyed || root._refreshQueued)
            return;
        root._refreshQueued = true;
        Qt.callLater(function() {
            root._refreshQueued = false;
            if (!root._destroyed)
                root._refreshItems();
        });
    }

    function _scheduleRoute() {
        if (root._destroyed || root._routeQueued)
            return;
        root._routeQueued = true;
        Qt.callLater(function() {
            root._routeQueued = false;
            if (!root._destroyed)
                root._routeStaged();
        });
    }

    function _routeStaged() {
        if (root._destroyed || root._routing)
            return;
        root._routing = true;
        const kids = stagingHolder.children;
        const pending = [];
        for (let i = 0; i < kids.length; ++i) {
            const kid = kids[i];
            if (kid)
                pending.push(kid);
        }
        const plain = [];
        for (let i = 0; i < pending.length; ++i) {
            const kid = pending[i];
            if (kid instanceof SidebarHeader && root._header === null) {
                root._header = kid;
                (kid as SidebarHeader).install(root, headerSlot);
            } else if (kid instanceof SidebarContent && root._content === null) {
                root._content = kid;
                (kid as SidebarContent).install(root, contentSlot);
            } else if (kid instanceof SidebarFooter && root._footer === null) {
                root._footer = kid;
                (kid as SidebarFooter).install(root, footerSlot);
            } else {
                plain.push(kid);
            }
        }
        for (let i = 0; i < plain.length; ++i) {
            const kid = plain[i];
            if (root._content instanceof SidebarContent) {
                (root._content as SidebarContent).appendItem(kid);
            } else {
                kid.parent = plainColumn;
                kid.x = 0;
                kid.width = Qt.binding(function() {
                    return plainColumn.width;
                });
            }
        }
        root._routing = false;
        root._refreshItems();
    }

    function _beginResize(windowX: real) {
        root._resizing = true;
        root._dragFromCollapsed = root.effectivelyCollapsed;
        root._expandedDuringDrag = false;
        root._dragStartX = windowX;
        root._dragStartWidth = root._dockedWidth;
    }

    function _updateResize(windowX: real) {
        if (!root._resizing)
            return;
        const delta = root._isLeft ? (windowX - root._dragStartX) : (root._dragStartX - windowX);
        if (root._dragFromCollapsed) {
            if (delta < 24)
                return;
            root._dragFromCollapsed = false;
            const raw = root._dragStartWidth + delta;
            const expanded = Math.max(root.minWidth, Math.min(root.maxWidth, raw));
            root._expandedDuringDrag = raw < root.minWidth;
            root._userWidth = expanded;
            root.collapsed = false;
            root.widthResized(expanded);
            return;
        }
        const next = root._dragStartWidth + delta;
        if (root._expandedDuringDrag) {
            if (delta < 12) {
                root._dragFromCollapsed = true;
                root._expandedDuringDrag = false;
                root.collapsed = true;
                return;
            }
            if (next < root.minWidth)
                return;
            root._expandedDuringDrag = false;
        }
        if (next < root._effectiveSnapCollapse && root.collapsible !== Sidebar.Collapsible.None) {
            root._resizing = false;
            root._userWidth = Math.max(root.minWidth, Math.min(root.maxWidth, root._dragStartWidth));
            root.collapsed = true;
            return;
        }
        const clamped = Math.max(root.minWidth, Math.min(root.maxWidth, next));
        if (clamped !== root._userWidth) {
            root._userWidth = clamped;
            root.widthResized(clamped);
        }
    }

    function _finishResize() {
        if (!root._resizing)
            return;
        root._resizing = false;
        root._dragFromCollapsed = false;
        root._expandedDuringDrag = false;
    }

    onFilterTextChanged: root._refreshItems()
    onFilterFunctionChanged: root._refreshItems()
    onExpandedWidthChanged: {
        if (!root._resizing)
            root._userWidth = Math.max(root.minWidth, Math.min(root.maxWidth, root.expandedWidth));
    }
    onCollapsedChanged: root.toggled(root.collapsed)
    onCurrentValueChanged: {
        if (!root._selectionSyncing)
            root._notifyItems();
    }

    Component.onCompleted: {
        root._userWidth = Math.max(root.minWidth, Math.min(root.maxWidth, root.expandedWidth));
        root._routeStaged();
    }

    Component.onDestruction: {
        root._destroyed = true;
        root._unwatchStale([]);
    }

    implicitWidth: root._outerWidth
    implicitHeight: 400
    z: 2
    clip: false

    Item {
        id: plateHost

        x: root._isLeft ? root._edgeInset : root.width - root._animWidth - root._edgeInset
        y: root._edgeInset
        width: root._animWidth
        height: Math.max(0, root.height - root._edgeInset * 2)
        visible: root._animWidth > 0.5
        z: 1

        ShadowFrame {
            anchors.fill: parent
            visible: root._isFloating
            radius: root.radius
            elevation: 2
        }

        SurfacePlate {
            id: plate

            anchors.fill: parent
            fillColor: root.fillColor
            borderColor: root.borderColor
            showBorder: root.showBorder
            radius: root.radius
            topLeftRadius: root.topLeftRadius
            topRightRadius: root.topRightRadius
            bottomRightRadius: root.bottomRightRadius
            bottomLeftRadius: root.bottomLeftRadius
            drawTop: root.drawTop
            drawRight: root.drawRight
            drawBottom: root.drawBottom
            drawLeft: root.drawLeft
            topSheen: Theme.isDark && root.drawTop
        }

        Item {
            id: clipViewport

            anchors.fill: parent
            clip: true

            // Offcanvas keeps expanded width and slides cleanly behind clipViewport so text never squashes
            Item {
                id: layoutHost

                readonly property bool _isOffcanvas: root.collapsible === Sidebar.Collapsible.Offcanvas
                readonly property real _slideShift: _isOffcanvas ? (root._isLeft ? -14 : 14) * root.collapseProgress : 0

                x: _isOffcanvas
                    ? (root._isLeft ? _slideShift : clipViewport.width - root._userWidth + _slideShift)
                    : 0
                y: 0
                width: _isOffcanvas ? root._userWidth : clipViewport.width
                height: clipViewport.height
                opacity: _isOffcanvas ? root.contentOpacity : 1.0

                Item {
                    id: headerSlot

                    x: 0
                    y: 0
                    width: parent.width
                    height: root._header ? root._header.implicitHeight : 0
                }

                Item {
                    id: contentSlot

                    x: 0
                    y: headerSlot.height
                    width: parent.width
                    height: Math.max(0, parent.height - headerSlot.height - footerSlot.height)

                    Column {
                        id: plainColumn

                        x: Theme.spacingSmall
                        y: Theme.spacingSmall
                        width: parent.width - Theme.spacingSmall * 2
                        spacing: 2
                    }
                }

                Item {
                    id: footerSlot

                    x: 0
                    y: parent.height - height
                    width: parent.width
                    height: root._footer ? root._footer.implicitHeight : 0
                }
            }
        }
    }

    /* Edge resize handle sits mostly outside the sidebar edge so it never steals clicks from
     * SidebarContent's right-edge ScrollRail while still letting collapsed sidebars drag open */
    Item {
        id: resizeGrip

        visible: root.resizable
        width: 8
        height: Math.max(0, root.height - root._edgeInset * 2)
        y: root._edgeInset
        x: root._isLeft
            ? Math.max(0, root._edgeInset + root._animWidth - 2)
            : Math.min(root.width - width, root.width - root._edgeInset - root._animWidth - 6)
        z: 6

        Rectangle {
            x: root._isLeft ? 1 : parent.width - width - 1
            width: 2
            height: parent.height
            radius: 1
            color: root._resizing ? Theme.accentColor : Theme.accentBorderColor
            opacity: root._resizing || gripArea.containsMouse ? 1.0 : 0.0
            visible: opacity > 0.001

            Behavior on opacity {
                OpacityAnimator {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            id: gripArea

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            cursorShape: Qt.SplitHCursor

            onPressed: mouse => root._beginResize(gripArea.mapToItem(null, mouse.x, 0).x)
            onPositionChanged: mouse => root._updateResize(gripArea.mapToItem(null, mouse.x, 0).x)
            onReleased: root._finishResize()
            onCanceled: root._finishResize()
            onDoubleClicked: {
                if (root.effectivelyCollapsed)
                    root.expand();
                else
                    root.resetWidth();
            }
        }
    }

    // Staging holder receives declared children before they are forwarded into the layout slots
    Item {
        id: stagingHolder

        visible: false
        onChildrenChanged: root._scheduleRoute()
    }
}
