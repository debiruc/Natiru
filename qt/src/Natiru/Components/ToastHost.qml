pragma ComponentBehavior: Bound

import QtQuick

/* Non-blocking floating toast queue with Sonner-style depth stacking that expands smoothly on hover.
 * Subscribes to the Toasts singleton by default and also accepts local push() calls */
Item {
    id: root

    enum Position {
        TopLeft,
        TopCenter,
        TopRight,
        BottomLeft,
        BottomCenter,
        BottomRight
    }

    property int position: ToastHost.BottomRight
    property bool stacked: true
    property bool expanded: false
    property int visibleStackCount: 3
    property int maxVisible: 5
    property real toastWidth: 332
    property real edgeMargin: 18
    property real spacing: 12
    property real stackOffset: 11
    property bool listenGlobal: true
    /* Optional card renderer replacing the built-in Toast card; the delegate receives the named roles
     * toastId, tone, title, description, iconCode, iconSource, actionText, closable, duration, showProgress,
     * paused, contentOpacity, shadowVisible, depth, contentShown plus invokeAction() and requestDismiss()
     * callback properties */
    property Component toastDelegate: null

    readonly property int count: toastModel.count
    readonly property bool isExpanded: !root.stacked || root.expanded || root._hoverExpanded

    readonly property bool _isTop: root.position === ToastHost.TopLeft
        || root.position === ToastHost.TopCenter
        || root.position === ToastHost.TopRight
    readonly property bool _isLeft: root.position === ToastHost.TopLeft || root.position === ToastHost.BottomLeft
    readonly property bool _isRight: root.position === ToastHost.TopRight || root.position === ToastHost.BottomRight
    readonly property int _defaultTone: Toast.Neutral
    readonly property real _slotWidth: Math.min(root.toastWidth, Math.max(240, root.width - root.edgeMargin * 2))
    readonly property real _slotX: root._isLeft
        ? root.edgeMargin
        : (root._isRight ? (root.width - root._slotWidth - root.edgeMargin) : Math.round((root.width - root._slotWidth) * 0.5))

    property int _localId: -1
    property var _callbacks: ({})
    property real _frontHeight: 0
    property real _expandedTotalHeight: 0
    property var _expandedOffsets: []
    property int _activeCount: 0
    property bool _hoverExpanded: false
    property int _hoveredCardCount: 0

    readonly property real _collapsedTotalHeight: root._activeCount === 0
        ? 0
        : (root._frontHeight + Math.min(root._activeCount - 1, Math.max(0, root.visibleStackCount - 1)) * root.stackOffset)
    readonly property real _activeStackHeight: root.isExpanded ? root._expandedTotalHeight : root._collapsedTotalHeight
    readonly property real _stackTopY: root._isTop
        ? root.edgeMargin
        : (root.height - root.edgeMargin - root._activeStackHeight)
    readonly property bool _pointerInStack: root._activeCount > 0 && stackHover.hovered
        && stackHover.point.position.x >= root._slotX - 10
        && stackHover.point.position.x <= root._slotX + root._slotWidth + 10
        && stackHover.point.position.y >= root._stackTopY - 10
        && stackHover.point.position.y <= root._stackTopY + root._activeStackHeight + 10

    function push(entry): int {
        if (!entry || typeof entry !== "object")
            return 0;
        const id = entry.id !== undefined ? Number(entry.id) : root._localId--;
        if (typeof entry.onAction === "function")
            root._callbacks[id] = entry.onAction;

        const record = {
            toastId: id,
            tone: entry.tone !== undefined ? Number(entry.tone) : root._defaultTone,
            title: String(entry.title || ""),
            description: String(entry.description || ""),
            iconCode: entry.iconCode !== undefined ? Number(entry.iconCode) : 0,
            iconSource: entry.iconSource ? String(entry.iconSource) : "",
            actionText: String(entry.actionText || ""),
            closable: entry.closable !== undefined ? Boolean(entry.closable) : true,
            duration: entry.duration !== undefined ? Number(entry.duration) : 4000,
            showProgress: entry.showProgress !== undefined ? Boolean(entry.showProgress) : false,
            closing: false,
            prevFrontHeight: root._frontHeight
        };

        // Keep newest toast at index 0 (depth 0 = frontmost) for both Top and Bottom anchors
        toastModel.insert(0, record);
        root._trimExcess();
        root._recomputeMetrics();
        Qt.callLater(root._recomputeMetrics);
        return id;
    }

    function dismiss(toastId: int) {
        for (let i = 0; i < toastModel.count; ++i) {
            if (toastModel.get(i).toastId === toastId) {
                if (toastModel.get(i).closing)
                    return;
                /* Freeze the slot before flipping the model flag so its bindings never observe a half-set exit state */
                for (let j = 0; j < toastRepeater.count; ++j) {
                    const item = toastRepeater.itemAt(j) as ToastSlot;
                    if (item && item.toastId === toastId)
                        item.beginExit();
                }
                toastModel.setProperty(i, "closing", true);
                return;
            }
        }
    }

    function clear() {
        root._callbacks = ({});
        toastModel.clear();
        root._hoveredCardCount = 0;
        root._hoverExpanded = false;
        collapseTimer.stop();
        root._recomputeMetrics();
    }

    function _syncHoverExpand() {
        if (root._activeCount === 0) {
            collapseTimer.stop();
            root._hoverExpanded = false;
            return;
        }
        if (root._pointerInStack || root._hoveredCardCount > 0) {
            collapseTimer.stop();
            root._hoverExpanded = true;
        } else {
            collapseTimer.restart();
        }
    }

    function _trimExcess() {
        const limit = Math.max(1, root.maxVisible);
        while (true) {
            let active = 0;
            for (let i = 0; i < toastModel.count; ++i) {
                if (!toastModel.get(i).closing)
                    active += 1;
            }
            if (active <= limit)
                return;
            let dropIdx = -1;
            for (let i = toastModel.count - 1; i > 0; --i) {
                if (!toastModel.get(i).closing) {
                    dropIdx = i;
                    break;
                }
            }
            if (dropIdx < 0)
                return;
            const dropId = toastModel.get(dropIdx).toastId;
            delete root._callbacks[dropId];
            toastModel.remove(dropIdx);
        }
    }

    function _removeById(toastId: int) {
        delete root._callbacks[toastId];
        for (let i = 0; i < toastModel.count; ++i) {
            if (toastModel.get(i).toastId === toastId) {
                toastModel.remove(i);
                root._recomputeMetrics();
                Qt.callLater(root._recomputeMetrics);
                return;
            }
        }
    }

    function _invokeAction(toastId: int) {
        const fn = root._callbacks[toastId];
        if (typeof fn === "function")
            fn();
    }

    /* Closing toasts drop out of the stack layout immediately so remaining cards close the gap in one pass;
     * every active height is read from slot.naturalHeight because slot.implicitHeight may trail it by one binding evaluation */
    function _recomputeMetrics() {
        const n = toastRepeater.count;
        const offsets = [];
        let acc = 0;
        let active = 0;
        let frontH = 0;
        for (let i = 0; i < n; ++i) {
            const item = toastRepeater.itemAt(i) as ToastSlot;
            if (!item || item._exiting)
                continue;
            const h = Math.max(44, item.naturalHeight);
            if (active === 0)
                frontH = h;
            offsets.push(acc);
            acc += h + root.spacing;
            if (item.stackDepth !== active)
                item.stackDepth = active;
            active += 1;
        }
        root._activeCount = active;
        root._frontHeight = active > 0 ? frontH : 0;
        root._expandedOffsets = offsets;
        root._expandedTotalHeight = active > 0 ? acc - root.spacing : 0;
    }

    z: 950
    focus: false

    Keys.onEscapePressed: event => {
        if (root._activeCount > 0) {
            root.dismissFront();
            event.accepted = true;
        }
    }

    // Closes the frontmost (depth 0 / newest) active card
    function dismissFront() {
        for (let i = 0; i < toastModel.count; ++i) {
            const record = toastModel.get(i);
            if (!record.closing) {
                root.dismiss(record.toastId);
                return;
            }
        }
    }

    onPositionChanged: Qt.callLater(root._recomputeMetrics)
    onSpacingChanged: root._recomputeMetrics()
    on_SlotWidthChanged: Qt.callLater(root._recomputeMetrics)
    on_PointerInStackChanged: Qt.callLater(root._syncHoverExpand)

    // Repeater creates/destroys slots after the model changes; recompute once the items exist so height offsets stay exact
    Connections {
        target: toastRepeater

        function onCountChanged() {
            Qt.callLater(root._recomputeMetrics);
        }
    }

    // Ancestor HoverHandler tracks pointer across cards, inner buttons, and inter-card gaps without occluding children
    HoverHandler {
        id: stackHover

        enabled: root._activeCount > 0
        blocking: false
    }

    ListModel {
        id: toastModel
    }

    Connections {
        target: root.listenGlobal ? Toasts : null

        function onPushed(entry) {
            root.push(entry);
        }

        function onDismissed(toastId) {
            root.dismiss(toastId);
        }

        function onCleared() {
            root.clear();
        }
    }

    Timer {
        id: collapseTimer

        interval: 140
        onTriggered: {
            if (!root._pointerInStack && root._hoveredCardCount <= 0)
                root._hoverExpanded = false;
        }
    }

    component ToastSlot: Item {
        id: slot

        required property int index
        required property int toastId
        required property int tone
        required property string title
        required property string description
        required property int iconCode
        required property string iconSource
        required property string actionText
        required property bool closable
        required property int duration
        required property bool showProgress
        required property bool closing
        required property real prevFrontHeight

        /* Active stack depth assigned by _recomputeMetrics; closing toasts keep their last depth while sliding out */
        property int stackDepth: 0
        property Item customCard: null
        readonly property int depth: slot.stackDepth
        readonly property real naturalHeight: root.toastDelegate !== null
            ? (slot.customCard !== null ? slot.customCard.implicitHeight : 0)
            : defaultCard.implicitHeight
        readonly property bool hiddenBehind: !root.isExpanded && depth >= root.visibleStackCount
        readonly property real expandedOffset: (depth >= 0 && depth < root._expandedOffsets.length)
            ? root._expandedOffsets[depth] : 0
        readonly property int cappedDepth: Math.max(0, Math.min(depth, Math.max(0, root.visibleStackCount - 1)))
        readonly property real targetHeight: slot._exiting
            ? slot._frozenHeight
            : ((root.isExpanded || depth === 0) ? slot.naturalHeight : Math.max(44, root._frontHeight))
        readonly property real targetY: {
            if (slot._exiting)
                return slot._frozenY;
            if (root._isTop) {
                return root.isExpanded
                    ? (root.edgeMargin + slot.expandedOffset)
                    : (root.edgeMargin + slot.cappedDepth * root.stackOffset);
            }
            return root.isExpanded
                ? (root.height - root.edgeMargin - slot.expandedOffset - slot.naturalHeight)
                : (root.height - root.edgeMargin - slot.targetHeight - slot.cappedDepth * root.stackOffset);
        }
        readonly property bool shadowVisible: root.isExpanded || slot.depth === 0
        /* Receding layers: each card behind the front one shrinks 5% so older toasts read as further away */
        readonly property real targetScale: root.isExpanded
            ? 1.0
            : Math.max(0.7, 1.0 - slot.cappedDepth * 0.05)
        readonly property real stackOpacity: (root.isExpanded || slot.depth === 0 || !slot.hiddenBehind) ? 1.0 : 0.0
        // Collapsed cards behind the front one show only a sliver, so their inner buttons must leave the window tab chain
        readonly property bool contentShown: root.isExpanded || slot.depth === 0

        /* Rigid column entry: the new card starts one displaced slot outward and glides in on the same curve as the cards
         * it pushes, so the whole stack shifts in lockstep and inter-card gaps hold through the transition.
         * The layout inputs are snapshotted at creation so later pushes cannot retarget a card that is mid-entry */
        readonly property real _enterDir: root._isTop ? -1.0 : 1.0
        property bool _enterAlone: false
        property bool _enterExpanded: false
        property real _enterPitch: 0
        readonly property real _enterShift: {
            if (slot._enterAlone)
                return root.edgeMargin;
            if (slot._enterExpanded)
                return slot.naturalHeight + root.spacing;
            if (root._isTop)
                return slot._enterPitch;
            return Math.max(0, slot._enterPitch + Math.max(44, slot.naturalHeight) - slot.prevFrontHeight);
        }
        /* Progress-driven so a height correction from the first layout polish rescales the slide instead of freezing a stale offset */
        property real _enterProgress: 0.0
        readonly property real _enterOffsetY: slot._enterDir * slot._enterShift * slot._enterProgress
        property real _exitOffsetY: 0.0
        property real _exitTarget: 0.0

        property bool _ready: false
        property real _lifeOpacity: 0.0
        property bool _countedHover: false
        property bool _exiting: false
        property real _frozenY: 0.0
        property real _frozenHeight: 0.0

        function beginExit() {
            if (slot._exiting)
                return;
            enterAnim.stop();
            /* Carry any unfinished entry slide into the exit slide so the card never jumps back, and keep sliding outward from there */
            const residual = slot._enterOffsetY;
            const exitDir = root._isTop ? -12 : 12;
            slot._enterProgress = 0.0;
            slot._exitOffsetY = residual;
            slot._exitTarget = residual + exitDir;
            slot._frozenY = slot.y;
            slot._frozenHeight = slot.height;
            if (slot._countedHover) {
                slot._countedHover = false;
                root._hoveredCardCount = Math.max(0, root._hoveredCardCount - 1);
            }
            slot._exiting = true;
            exitAnim.start();
            root._recomputeMetrics();
            root._syncHoverExpand();
        }

        x: root._slotX
        y: slot.targetY
        z: 100 - slot.depth - (slot._exiting ? 0.5 : 0)
        width: root._slotWidth
        implicitHeight: slot.naturalHeight
        height: slot.targetHeight
        scale: slot.targetScale
        opacity: slot.stackOpacity
        enabled: !slot.hiddenBehind && !slot.closing
        transformOrigin: root._isTop ? Item.Bottom : Item.Top

        Behavior on y {
            enabled: slot._ready && !slot._exiting

            NumberAnimation {
                duration: 230
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            enabled: slot._ready && !slot._exiting

            NumberAnimation {
                duration: 230
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            enabled: slot._ready && !slot._exiting

            NumberAnimation {
                duration: 230
                easing.type: Easing.OutCubic
            }
        }

        Behavior on opacity {
            enabled: slot._ready && !slot._exiting

            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        Component.onCompleted: {
            root._recomputeMetrics();
            if (slot.closing) {
                slot.beginExit();
                return;
            }
            slot._enterAlone = root._activeCount <= 1;
            slot._enterExpanded = root.isExpanded;
            slot._enterPitch = root.visibleStackCount > 1 ? root.stackOffset : 0;
            enterAnim.start();
            Qt.callLater(() => {
                root._recomputeMetrics();
                slot._ready = true;
            });
        }

        Component.onDestruction: {
            if (slot._countedHover) {
                slot._countedHover = false;
                root._hoveredCardCount = Math.max(0, root._hoveredCardCount - 1);
                root._syncHoverExpand();
            }
        }

        onNaturalHeightChanged: root._recomputeMetrics()

        onClosingChanged: {
            if (closing)
                slot.beginExit();
        }

        ParallelAnimation {
            id: enterAnim

            NumberAnimation {
                target: slot
                property: "_lifeOpacity"
                from: 0.0
                to: 1.0
                duration: 180
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: slot
                property: "_enterProgress"
                from: 1.0
                to: 0.0
                duration: 230
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            id: exitAnim

            NumberAnimation {
                target: slot
                property: "_lifeOpacity"
                to: 0.0
                duration: 140
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: slot
                property: "_exitOffsetY"
                to: slot._exitTarget
                duration: 140
                easing.type: Easing.OutCubic
            }
            onFinished: root._removeById(slot.toastId)
        }

        Toast {
            id: defaultCard

            visible: root.toastDelegate === null
            x: 0
            /* Enter/exit slides live on the card so the slot's y behavior only animates stack positions */
            y: slot._enterOffsetY + slot._exitOffsetY
            width: slot.width
            height: slot.height
            opacity: slot._lifeOpacity
            tone: slot.tone
            title: slot.title
            description: slot.description
            iconCode: slot.iconCode
            iconSource: slot.iconSource
            actionText: slot.actionText
            closable: slot.closable
            duration: slot.duration
            showProgress: slot.showProgress
            paused: root._hoverExpanded || (!root.isExpanded && slot.depth > 0)
            contentOpacity: slot.contentShown ? 1.0 : 0.0
            shadowEnabled: slot.shadowVisible
            onHoveredChanged: {
                if (hovered && !slot._countedHover) {
                    slot._countedHover = true;
                    root._hoveredCardCount += 1;
                } else if (!hovered && slot._countedHover) {
                    slot._countedHover = false;
                    root._hoveredCardCount = Math.max(0, root._hoveredCardCount - 1);
                }
                root._syncHoverExpand();
            }
            onActionTriggered: root._invokeAction(slot.toastId)
            onDismissRequested: root.dismiss(slot.toastId)
        }

        Item {
            id: customCardHost

            visible: root.toastDelegate !== null
            x: 0
            y: slot._enterOffsetY + slot._exitOffsetY
            width: slot.width
            height: slot.height
            opacity: slot._lifeOpacity

            /* Single-instance model whose properties become the toastDelegate's named roles; Repeater
             * only initializes the required properties the delegate actually declares */
            QtObject {
                id: delegateContext

                property int toastId: slot.toastId
                property int tone: slot.tone
                property string title: slot.title
                property string description: slot.description
                property int iconCode: slot.iconCode
                property string iconSource: slot.iconSource
                property string actionText: slot.actionText
                property bool closable: slot.closable
                property int duration: slot.duration
                property bool showProgress: slot.showProgress
                property bool paused: root._hoverExpanded || (!root.isExpanded && slot.depth > 0)
                property real contentOpacity: slot.contentShown ? 1.0 : 0.0
                property bool shadowVisible: slot.shadowVisible
                property int depth: slot.depth
                property bool contentShown: slot.contentShown
                property var invokeAction: function() { root._invokeAction(slot.toastId); }
                property var requestDismiss: function() { root.dismiss(slot.toastId); }
            }

            Repeater {
                id: customRepeater

                model: root.toastDelegate !== null ? delegateContext : null
                delegate: root.toastDelegate

                onItemAdded: (index, item) => {
                    slot.customCard = item;
                    item.x = 0;
                    item.width = Qt.binding(() => customCardHost.width);
                    item.height = Qt.binding(() => customCardHost.height);
                }

                onItemRemoved: (index, item) => {
                    if (slot.customCard === item)
                        slot.customCard = null;
                }
            }
        }
    }

    Repeater {
        id: toastRepeater

        model: toastModel
        delegate: ToastSlot {}
    }
}
