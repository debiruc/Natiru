pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Collapsible vertical section list supporting single- or multi-open modes,
 * Bordered / Separated / Flush variants, and arrow-key navigation across headers */
Item {
    id: root

    enum Variant {
        Bordered,
        Separated,
        Flush
    }

    enum Size {
        SM,
        MD,
        LG
    }

    property int variant: Accordion.Bordered
    property int size: Accordion.MD
    property bool multiple: false
    property bool collapsible: true
    property var expandedValues: []
    property var activeValue: undefined
    property real spacing: 8
    property real radius: Theme.radiusCard
    property bool animated: true

    default property alias content: itemCol.data

    readonly property int count: root._items.length

    signal toggled(var value, bool expanded)

    property var _items: []
    property var _watched: []
    property bool _syncing: false
    property bool _ready: false
    property bool _destroyed: false

    readonly property bool _isBordered: root.variant === Accordion.Bordered
    readonly property bool _isSeparated: root.variant === Accordion.Separated

    function toggle(val) {
        const list = root._items;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i] as AccordionItem;
            if (root._valueOf(item, i) === val) {
                root._handleItemToggle(item);
                return;
            }
        }
    }

    function expand(val) {
        const list = root._items;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i] as AccordionItem;
            if (root._valueOf(item, i) === val && !item.expanded) {
                root._handleItemToggle(item);
                return;
            }
        }
    }

    function collapse(val) {
        const list = root._items;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i] as AccordionItem;
            if (root._valueOf(item, i) === val && item.expanded) {
                root._handleItemToggle(item);
                return;
            }
        }
    }

    function expandAll() {
        if (!root.multiple)
            return;
        const vals = [];
        for (let i = 0; i < root._items.length; ++i) {
            const item = root._items[i] as AccordionItem;
            if (item.enabled)
                vals.push(root._valueOf(item, i));
        }
        root._syncing = true;
        root.expandedValues = vals;
        root._applyStateToItems();
        root._syncing = false;
    }

    function collapseAll() {
        if (!root.multiple && !root.collapsible)
            return;
        root._syncing = true;
        root.expandedValues = [];
        root.activeValue = undefined;
        root._applyStateToItems();
        root._syncing = false;
    }

    function _valueOf(item: AccordionItem, index: int): var {
        if (item.value !== undefined && item.value !== null && item.value !== "")
            return item.value;
        return index;
    }

    function _watchItem(item: AccordionItem) {
        for (let i = 0; i < root._watched.length; ++i) {
            if (root._watched[i] === item)
                return;
        }
        root._watched.push(item);
        item.visibleChanged.connect(root._syncItems);
    }

    function _syncItems() {
        if (root._destroyed || !itemCol)
            return;
        // Ancestor visibility (e.g. inactive StackLayout page) makes child.visible false before first show
        const filterHidden = itemCol.visible;
        const list = [];
        const raw = itemCol.children;
        for (let i = 0; i < raw.length; ++i) {
            const child = raw[i];
            if (child && child instanceof AccordionItem) {
                const item = child as AccordionItem;
                root._watchItem(item);
                item._accordion = root;
                item.width = Qt.binding(() => itemCol.width);
                if (!filterHidden || item.visible)
                    list.push(item);
            }
        }
        for (let i = 0; i < list.length; ++i) {
            const item = list[i] as AccordionItem;
            item._itemIndex = i;
            item._isFirst = (i === 0);
            item._isLast = (i === list.length - 1);
        }
        root._items = list;

        if (!root._ready && list.length > 0) {
            const hasExplicitVals = root.expandedValues && root.expandedValues.length > 0;
            if (root.activeValue !== undefined && !root.multiple) {
                root._syncing = true;
                root.expandedValues = [root.activeValue];
                root._applyStateToItems();
                root._syncing = false;
            } else if (hasExplicitVals) {
                root._syncing = true;
                if (!root.multiple) {
                    root.expandedValues = [root.expandedValues[0]];
                    root.activeValue = root.expandedValues[0];
                }
                root._applyStateToItems();
                root._syncing = false;
            } else {
                const initial = [];
                for (let i = 0; i < list.length; ++i) {
                    const item = list[i] as AccordionItem;
                    if (item.expanded) {
                        initial.push(root._valueOf(item, i));
                        if (!root.multiple)
                            break;
                    }
                }
                if (initial.length === 0 && !root.multiple && !root.collapsible && list.length > 0)
                    initial.push(root._valueOf(list[0] as AccordionItem, 0));
                root._syncing = true;
                root.expandedValues = initial;
                if (!root.multiple)
                    root.activeValue = initial.length > 0 ? initial[0] : undefined;
                root._applyStateToItems();
                root._syncing = false;
            }
            root._ready = true;
        } else {
            root._applyStateToItems();
        }
    }

    function _applyStateToItems() {
        const vals = root.expandedValues ? root.expandedValues : [];
        for (let i = 0; i < root._items.length; ++i) {
            const item = root._items[i] as AccordionItem;
            const v = root._valueOf(item, i);
            const shouldOpen = vals.indexOf(v) >= 0;
            if (item.expanded !== shouldOpen)
                item.expanded = shouldOpen;
        }
    }

    function _handleItemToggle(item: AccordionItem) {
        if (!item || !item.enabled)
            return;
        const idx = root._items.indexOf(item);
        if (idx < 0)
            return;
        const val = root._valueOf(item, idx);
        const nextOpen = !item.expanded;

        if (!nextOpen && !root.multiple && !root.collapsible)
            return;

        root._syncing = true;
        if (root.multiple) {
            const curr = root.expandedValues ? root.expandedValues.slice() : [];
            const pos = curr.indexOf(val);
            if (nextOpen && pos < 0)
                curr.push(val);
            else if (!nextOpen && pos >= 0)
                curr.splice(pos, 1);
            root.expandedValues = curr;
        } else {
            root.expandedValues = nextOpen ? [val] : [];
            root.activeValue = nextOpen ? val : undefined;
        }
        root._applyStateToItems();
        root._syncing = false;
        item.toggled(nextOpen);
        root.toggled(val, nextOpen);
    }

    function _focusNeighbor(current: AccordionItem, step: int) {
        const list = root._items;
        const n = list.length;
        if (n <= 1)
            return;
        const start = list.indexOf(current);
        if (start < 0)
            return;
        for (let offset = 1; offset <= n; ++offset) {
            const idx = (start + step * offset + n * 4) % n;
            const target = list[idx] as AccordionItem;
            if (target.enabled) {
                target.focusHeader();
                return;
            }
        }
    }

    function _focusEdge(first: bool) {
        const list = root._items;
        const n = list.length;
        if (n <= 0)
            return;
        if (first) {
            for (let i = 0; i < n; ++i) {
                const target = list[i] as AccordionItem;
                if (target.enabled) {
                    target.focusHeader();
                    return;
                }
            }
        } else {
            for (let i = n - 1; i >= 0; --i) {
                const target = list[i] as AccordionItem;
                if (target.enabled) {
                    target.focusHeader();
                    return;
                }
            }
        }
    }

    implicitWidth: 360
    implicitHeight: itemCol.implicitHeight
    Accessible.role: Accessible.Grouping

    Component.onCompleted: root._syncItems()

    Component.onDestruction: {
        root._destroyed = true;
        for (let i = 0; i < root._watched.length; ++i) {
            const item = root._watched[i];
            if (item)
                item.visibleChanged.disconnect(root._syncItems);
        }
        root._watched = [];
    }

    onExpandedValuesChanged: {
        if (root._syncing || !root._ready)
            return;
        root._syncing = true;
        if (!root.multiple) {
            const v = (root.expandedValues && root.expandedValues.length > 0) ? root.expandedValues[0] : undefined;
            if (root.activeValue !== v)
                root.activeValue = v;
        }
        root._applyStateToItems();
        root._syncing = false;
    }

    onActiveValueChanged: {
        if (root._syncing || !root._ready || root.multiple)
            return;
        root._syncing = true;
        root.expandedValues = root.activeValue !== undefined ? [root.activeValue] : [];
        root._applyStateToItems();
        root._syncing = false;
    }

    SurfacePlate {
        id: outerPlate

        anchors.fill: parent
        visible: root._isBordered
        radius: root.radius
        fillColor: Theme.surfaceColor
        borderColor: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.11 : 0.12)
        topSheen: Theme.isDark
    }

    Column {
        id: itemCol

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: root._isSeparated ? root.spacing : 0
        onChildrenChanged: Qt.callLater(root._syncItems)
    }
}
