pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Responsive equal-row card grid with FLIP-style reflow: matching items keep their delegate instances
 * and glide smoothly to new slots on filter, search, or reorder, while entering and exiting items fade
 * and scale in place without flashing untouched siblings */
Item {
    id: root

    // Array of plain values or objects
    property var model: []
    // Property name used as the stable item identity; falls back to String(item) or index when absent
    property string keyRole: "id"
    // Optional JS function(item, index) -> string overriding keyRole
    property var keyFunction: null
    // Fixed column count when minColumnWidth <= 0
    property int columns: 2
    // Responsive minimum column width when > 0 (computes column count automatically from width)
    property real minColumnWidth: 0
    property real columnSpacing: 12
    property real rowSpacing: 12
    // Explicit row height when > 0; when <= 0, tracks the tallest active delegate's implicitHeight
    property real rowHeight: 0
    property bool animated: true
    property int moveDuration: Theme.durationNormal
    property int fadeDuration: Theme.durationFast
    property real enterExitScale: 0.96
    /* Delegate receiving `modelData` (supports `required property var modelData`); optional `itemIndex`,
     * `itemKey`, and `exiting` are live-bound when declared as non-required properties with defaults */
    property Component delegate: null

    readonly property int count: root.model ? root.model.length : 0
    readonly property int effectiveColumns: root._calcEffectiveColumns()
    readonly property real cellWidth: root._calcCellWidth(root.effectiveColumns)
    readonly property real effectiveRowHeight: root._calcRowHeight()
    readonly property int rowCount: root.count > 0 ? Math.ceil(root.count / root.effectiveColumns) : 0

    property var _slots: Object.create(null)
    property var _activeKeys: []
    property real _measuredRowHeight: 0
    property int _lastEffectiveColumns: 0
    property real _lastLayoutWidth: -1
    property bool _ready: false
    property bool _snapping: false
    property bool _syncingModel: false
    property bool _relayouting: false
    property bool _destroyed: false

    readonly property real _targetHeight: root.rowCount > 0 && root.effectiveRowHeight > 0
        ? (root.rowCount * root.effectiveRowHeight + Math.max(0, root.rowCount - 1) * root.rowSpacing)
        : 0

    property real _animatedHeight: root._targetHeight

    Behavior on _animatedHeight {
        enabled: root.animated && root._ready && !root._snapping

        NumberAnimation {
            duration: root.moveDuration
            easing.type: Easing.OutCubic
        }
    }

    implicitHeight: Math.round(root._animatedHeight)

    function _keyFor(item, index) {
        if (typeof root.keyFunction === "function")
            return String(root.keyFunction.call(root, item, index));
        if (item !== null && item !== undefined && typeof item === "object"
                && root.keyRole.length > 0 && item[root.keyRole] !== undefined && item[root.keyRole] !== null) {
            return String(item[root.keyRole]);
        }
        if (item !== null && item !== undefined && (typeof item === "string" || typeof item === "number"))
            return String(item);
        return "__idx_" + index;
    }

    function _calcEffectiveColumns() {
        if (root.minColumnWidth > 0 && root.width > 0)
            return Math.max(1, Math.floor((root.width + root.columnSpacing) / (root.minColumnWidth + root.columnSpacing)));
        return Math.max(1, root.columns);
    }

    function _calcCellWidth(cols) {
        return cols > 0 ? Math.max(0, (root.width - root.columnSpacing * (cols - 1)) / cols) : 0;
    }

    function _calcRowHeight() {
        return root.rowHeight > 0 ? root.rowHeight : root._measuredRowHeight;
    }

    function _measureMaxHeight() {
        let maxH = 0;
        for (let i = 0; i < root._activeKeys.length; ++i) {
            const slot = root._slots[root._activeKeys[i]];
            if (slot && !slot.exiting && slot.contentImplicitHeight > maxH)
                maxH = slot.contentImplicitHeight;
        }
        return maxH;
    }

    function _slotX(index, cols, cw) {
        const col = cols > 0 ? (index % cols) : 0;
        return Math.round(col * (cw + root.columnSpacing));
    }

    function _slotY(index, cols, rh) {
        const row = cols > 0 ? Math.floor(index / cols) : 0;
        return Math.round(row * (rh + root.rowSpacing));
    }

    function _updateMeasuredRowHeight() {
        if (root._destroyed || root._syncingModel || root._relayouting || root.rowHeight > 0)
            return;
        const maxH = root._measureMaxHeight();
        if (Math.abs(maxH - root._measuredRowHeight) > 0.5) {
            const snap = !root._ready || root._measuredRowHeight <= 0;
            root._measuredRowHeight = maxH;
            root._relayoutActive(snap);
        }
    }

    function _relayoutActive(snap) {
        if (root._destroyed || root._relayouting)
            return;
        root._relayouting = true;
        const prevSnap = root._snapping;
        try {
            if (snap)
                root._snapping = true;
            const cols = root._calcEffectiveColumns();
            const cw = root._calcCellWidth(cols);
            // Apply widths first so width-dependent wrapping settles before measuring row height
            for (let i = 0; i < root._activeKeys.length; ++i) {
                const slot = root._slots[root._activeKeys[i]];
                if (!slot || slot.exiting)
                    continue;
                slot.targetWidth = cw;
            }
            if (root.rowHeight <= 0)
                root._measuredRowHeight = root._measureMaxHeight();
            const rh = root._calcRowHeight();
            for (let i = 0; i < root._activeKeys.length; ++i) {
                const slot = root._slots[root._activeKeys[i]];
                if (!slot || slot.exiting)
                    continue;
                slot.targetX = root._slotX(i, cols, cw);
                slot.targetY = root._slotY(i, cols, rh);
                slot.targetHeight = rh;
            }
        } finally {
            if (snap)
                root._snapping = prevSnap;
            root._relayouting = false;
        }
    }

    function _reapSlot(key, slot) {
        if (root._destroyed || !slot)
            return;
        if (root._slots[key] === slot && slot.exiting) {
            delete root._slots[key];
            slot.destroy();
        }
    }

    function _clearAllSlots() {
        for (const key in root._slots) {
            const slot = root._slots[key];
            if (slot)
                slot.destroy();
        }
        root._slots = Object.create(null);
        root._activeKeys = [];
    }

    function _syncModel() {
        if (root._destroyed)
            return;
        if (!root.delegate) {
            root._clearAllSlots();
            return;
        }
        root._syncingModel = true;
        const animateNow = root.animated && root._ready;
        try {
            const items = root.model ? root.model : [];
            const nextActive = [];
            const nextSet = Object.create(null);
            const seenCount = Object.create(null);

            const cols = root._calcEffectiveColumns();
            const tw = root._calcCellWidth(cols);
            const th = root._calcRowHeight();

            for (let i = 0; i < items.length; ++i) {
                const entry = items[i];
                const baseKey = root._keyFor(entry, i);
                const dupCount = seenCount[baseKey] || 0;
                seenCount[baseKey] = dupCount + 1;
                const key = dupCount + ":" + baseKey;
                nextSet[key] = true;
                nextActive.push(key);

                const tx = root._slotX(i, cols, tw);
                const ty = root._slotY(i, cols, th);
                let slot = root._slots[key];

                if (!slot) {
                    slot = slotComponent.createObject(stage, {
                        slotKey: key,
                        itemKey: dupCount === 0 ? baseKey : (baseKey + "__dup_" + dupCount),
                        itemData: entry,
                        itemIndex: i,
                        exiting: false,
                        positionReady: false,
                        targetX: tx,
                        targetY: ty,
                        targetWidth: tw,
                        targetHeight: th,
                        targetOpacity: animateNow ? 0.0 : 1.0,
                        targetScale: animateNow ? root.enterExitScale : 1.0
                    });
                    if (!slot)
                        continue;
                    root._slots[key] = slot;
                    slot.positionReady = true;
                    if (animateNow) {
                        slot.targetOpacity = 1.0;
                        slot.targetScale = 1.0;
                    }
                } else {
                    const wasExiting = slot.exiting;
                    slot.itemData = entry;
                    slot.itemIndex = i;
                    slot.exiting = false;
                    if (wasExiting && slot.opacity < 0.15) {
                        slot.positionReady = false;
                        slot.targetX = tx;
                        slot.targetY = ty;
                        slot.targetWidth = tw;
                        if (th > 0)
                            slot.targetHeight = th;
                        slot.positionReady = true;
                    } else {
                        slot.targetX = tx;
                        slot.targetY = ty;
                        slot.targetWidth = tw;
                        if (th > 0)
                            slot.targetHeight = th;
                        slot.positionReady = true;
                    }
                    slot.targetOpacity = 1.0;
                    slot.targetScale = 1.0;
                }
            }

            const keysToExit = [];
            for (const existingKey in root._slots) {
                if (!nextSet[existingKey])
                    keysToExit.push(existingKey);
            }
            for (let i = 0; i < keysToExit.length; ++i) {
                const key = keysToExit[i];
                const slot = root._slots[key];
                if (!slot)
                    continue;
                slot.exiting = true;
                slot.targetOpacity = 0.0;
                slot.targetScale = root.enterExitScale;
                if (!animateNow || root.fadeDuration <= 0 || slot.opacity <= 0.005)
                    root._reapSlot(key, slot);
            }

            root._activeKeys = nextActive;
        } finally {
            root._syncingModel = false;
        }
        root._updateMeasuredRowHeight();
        root._relayoutActive(!animateNow);
    }

    onModelChanged: root._syncModel()
    onKeyRoleChanged: root._syncModel()
    onKeyFunctionChanged: root._syncModel()
    onDelegateChanged: {
        root._clearAllSlots();
        root._measuredRowHeight = 0;
        root._syncModel();
    }
    onWidthChanged: {
        const cols = root._calcEffectiveColumns();
        if (root._lastEffectiveColumns > 0 && cols !== root._lastEffectiveColumns)
            return;
        if (Math.abs(root.width - root._lastLayoutWidth) < 0.5)
            return;
        root._lastLayoutWidth = root.width;
        root._relayoutActive(true);
    }
    onEffectiveColumnsChanged: {
        const cols = root._calcEffectiveColumns();
        const animate = root._ready && root._lastEffectiveColumns > 0 && cols !== root._lastEffectiveColumns;
        root._lastEffectiveColumns = cols;
        root._lastLayoutWidth = root.width;
        root._relayoutActive(!animate);
    }
    onColumnSpacingChanged: root._relayoutActive(true)
    onRowSpacingChanged: root._relayoutActive(true)
    onRowHeightChanged: root._relayoutActive(!root._ready)

    Component.onCompleted: {
        root._lastEffectiveColumns = root.effectiveColumns;
        root._lastLayoutWidth = root.width;
        root._syncModel();
        Qt.callLater(() => {
            if (!root._destroyed)
                root._ready = true;
        });
    }

    Component.onDestruction: {
        root._destroyed = true;
        root._clearAllSlots();
    }

    Item {
        id: stage

        anchors.fill: parent
    }

    Component {
        id: slotComponent

        Item {
            id: slot

            property string slotKey: ""
            property string itemKey: ""
            property var itemData: null
            property int itemIndex: 0
            property bool exiting: false
            property bool positionReady: false
            property real targetX: 0
            property real targetY: 0
            property real targetWidth: 0
            property real targetHeight: 0
            property real targetOpacity: 1.0
            property real targetScale: 1.0
            property Item contentItem: null
            property real fallbackHeight: 0

            readonly property real contentImplicitHeight: slot.contentItem
                ? (slot.contentItem.implicitHeight > 0 ? slot.contentItem.implicitHeight : slot.fallbackHeight)
                : 0

            x: slot.targetX
            y: slot.targetY
            width: slot.targetWidth
            height: slot.targetHeight > 0 ? slot.targetHeight : slot.contentImplicitHeight
            opacity: slot.targetOpacity
            scale: slot.targetScale
            transformOrigin: Item.Center
            z: slot.exiting ? 0 : 1
            enabled: !slot.exiting

            Behavior on x {
                enabled: root.animated && root._ready && slot.positionReady && !slot.exiting && !root._snapping

                NumberAnimation {
                    duration: root.moveDuration
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on y {
                enabled: root.animated && root._ready && slot.positionReady && !slot.exiting && !root._snapping

                NumberAnimation {
                    duration: root.moveDuration
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on width {
                enabled: root.animated && root._ready && slot.positionReady && !slot.exiting && !root._snapping

                NumberAnimation {
                    duration: root.moveDuration
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on height {
                enabled: root.animated && root._ready && slot.positionReady && !slot.exiting && !root._snapping

                NumberAnimation {
                    duration: root.moveDuration
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on opacity {
                enabled: root.animated && root._ready

                NumberAnimation {
                    duration: root.fadeDuration
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                enabled: root.animated && root._ready

                NumberAnimation {
                    duration: root.fadeDuration
                    easing.type: Easing.OutCubic
                }
            }

            onOpacityChanged: {
                if (slot.exiting && slot.opacity <= 0.005)
                    root._reapSlot(slot.slotKey, slot);
            }

            onContentImplicitHeightChanged: root._updateMeasuredRowHeight()

            Component.onCompleted: {
                if (!root.delegate)
                    return;
                const created = root.delegate.createObject(slot, {
                    modelData: Qt.binding(() => slot.itemData)
                });
                const item = created as Item;
                if (!item) {
                    if (created)
                        created.destroy();
                    return;
                }
                item.width = Qt.binding(() => slot.width);
                slot.fallbackHeight = item.implicitHeight <= 0 ? Math.max(0, item.height) : 0;
                slot.contentItem = item;
                item.height = Qt.binding(() => slot.height);
                if ("itemIndex" in item)
                    item.itemIndex = Qt.binding(() => slot.itemIndex);
                if ("itemKey" in item)
                    item.itemKey = Qt.binding(() => slot.itemKey);
                if ("exiting" in item)
                    item.exiting = Qt.binding(() => slot.exiting);
                root._updateMeasuredRowHeight();
            }

            Component.onDestruction: {
                if (slot.contentItem) {
                    slot.contentItem.destroy();
                    slot.contentItem = null;
                }
            }
        }
    }
}
