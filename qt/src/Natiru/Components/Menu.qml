pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Templates as T
import Natiru.Core

/* Floating dropdown and context menu built on SurfacePlate with viewport-aware positioning,
 * unified keyboard/hover navigation, and ScrollRail overflow handling */
Basic.Popup {
    id: root

    default property alias items: menuCol.data

    property Item anchorTarget: null
    property int anchorAlignment: Qt.AlignLeft
    property real minWidth: 188
    property real maxWidth: 320
    property real maxHeight: 360
    property int offset: 4

    readonly property bool menuOpen: root._menuOpen

    property var _actionItems: []
    property int _highlightedIndex: -1
    property bool _menuOpen: false
    property bool _openAbove: false
    property bool _openLeft: false
    property real _baseX: 0
    property real _baseY: 0
    property real _slideY: 0
    property real _measuredWidth: 188
    property bool _positionedExplicitly: false
    property Item _currentAnchor: null
    property Item _suppressAnchor: null
    property bool _suppressPending: false
    property double _lastHideMs: 0
    property bool _closingInternally: false
    readonly property Item _watchedAnchor: root._currentAnchor ? root._currentAnchor : root.anchorTarget
    readonly property var _hostWindow: root._watchedAnchor ? root._watchedAnchor.Window.window : (root.parent ? root.parent.Window.window : null)

    function openAt(anchor, align) {
        if (!anchor)
            return;
        const win = anchor.Window.window;
        const overlay = Basic.Overlay.overlay;
        if (!win || !overlay)
            return;

        root.parent = overlay;
        root._syncItems();

        const w = root._calcWidth();
        const h = root._calcHeight();
        const pos = anchor.mapToItem(overlay, 0, 0);
        const margin = 8;
        const useRight = (align !== undefined ? align : root.anchorAlignment) === Qt.AlignRight;

        let tx = useRight ? (pos.x + anchor.width - w) : pos.x;
        let openLeft = useRight;
        if (tx + w > win.width - margin) {
            tx = win.width - w - margin;
            openLeft = true;
        }
        if (tx < margin) {
            tx = margin;
            openLeft = false;
        }

        const spaceBelow = win.height - (pos.y + anchor.height + root.offset + margin);
        const spaceAbove = pos.y - root.offset - margin;
        const openAbove = spaceBelow < h && spaceAbove > spaceBelow;
        const ty = openAbove ? (pos.y - root.offset - h) : (pos.y + anchor.height + root.offset);

        root._currentAnchor = anchor;
        root._suppressAnchor = null;
        root._suppressPending = false;
        root._openAbove = openAbove;
        root._openLeft = openLeft;
        root._baseX = Math.round(tx);
        root._baseY = Math.round(Math.max(margin, Math.min(win.height - h - margin, ty)));
        root._positionedExplicitly = true;
        root._highlightedIndex = -1;
        root._applyHighlights();
        root.open();
        Qt.callLater(() => {
            menuFlick.contentY = 0;
        });
    }

    function toggleAt(anchor, align) {
        if (root._menuOpen) {
            root._closingInternally = true;
            root.close();
            return;
        }
        // CloseOnPressOutside dismisses the popup on mouse press before the trigger emits clicked on release
        if (anchor && root._suppressAnchor === anchor && root._isSuppressing(anchor)) {
            root._suppressAnchor = null;
            root._suppressPending = false;
            return;
        }
        root.openAt(anchor, align);
    }

    function _anchorPressed(anchor): var {
        if (anchor instanceof T.AbstractButton)
            return (anchor as T.AbstractButton).pressed;
        if (anchor instanceof MouseArea)
            return (anchor as MouseArea).pressed;
        return undefined;
    }

    function _isSuppressing(anchor): bool {
        // Pressable anchors suppress until their release; the window only covers press-less anchors
        if (root._anchorPressed(anchor) !== undefined)
            return true;
        return (Date.now() - root._lastHideMs) < 300;
    }

    function _settleSuppress() {
        if (!root._suppressPending)
            return;
        root._suppressPending = false;
        const anchor = root._suppressAnchor;
        if (!anchor)
            return;
        const pressed = root._anchorPressed(anchor);
        // Anchors without a pressed state rely on the time window in toggleAt
        if (pressed === undefined)
            return;
        if (!pressed)
            root._suppressAnchor = null;
    }

    function popupAt(source, localX, localY) {
        if (!source)
            return;
        const win = source.Window.window;
        const overlay = Basic.Overlay.overlay;
        if (!win || !overlay)
            return;

        root.parent = overlay;
        root._syncItems();

        const w = root._calcWidth();
        const h = root._calcHeight();
        const pt = source.mapToItem(overlay, localX, localY);
        const margin = 8;

        const openLeft = pt.x + w > win.width - margin && pt.x - w >= margin;
        const openAbove = pt.y + h > win.height - margin && pt.y - h >= margin;
        const tx = openLeft ? (pt.x - w) : pt.x;
        const ty = openAbove ? (pt.y - h) : pt.y;

        root._currentAnchor = null;
        root._suppressAnchor = null;
        root._suppressPending = false;
        root._openAbove = openAbove;
        root._openLeft = openLeft;
        root._baseX = Math.round(Math.max(margin, Math.min(win.width - w - margin, tx)));
        root._baseY = Math.round(Math.max(margin, Math.min(win.height - h - margin, ty)));
        root._positionedExplicitly = true;
        root._highlightedIndex = -1;
        root._applyHighlights();
        root.open();
        Qt.callLater(() => {
            menuFlick.contentY = 0;
        });
    }

    readonly property real _targetWidth: Math.max(
        root.minWidth,
        Math.min(root.maxWidth, root._measuredWidth + 8 + (menuRail.draggable ? 12 : 0)))
    readonly property real _targetHeight: Math.max(
        38,
        Math.min(root.maxHeight, (menuCol.implicitHeight > 0 ? menuCol.implicitHeight : 36) + 8))

    function _calcWidth(): real {
        return root._targetWidth;
    }

    function _calcHeight(): real {
        return root._targetHeight;
    }

    function _syncItems() {
        if (!menuCol)
            return;

        // While the popup is closed, child.visible is false due to ancestor visibility; filter hidden children only when open
        const filterHidden = menuCol.visible;
        const actions = [];
        let anyIcon = false;
        let maxW = 0;
        for (let i = 0; i < menuCol.children.length; ++i) {
            const child = menuCol.children[i];
            if (!child || (filterHidden && !child.visible))
                continue;
            const role = child.natiruMenuRole;
            if (role === "item") {
                actions.push(child);
                if (child.iconCode > 0 || (child.iconSource && child.iconSource.toString().length > 0) || child.checkable)
                    anyIcon = true;
            }
        }

        for (let i = 0; i < menuCol.children.length; ++i) {
            const child = menuCol.children[i];
            if (!child || (filterHidden && !child.visible))
                continue;
            if (child.natiruMenuRole === "item") {
                if (child._reserveIconSlot !== anyIcon)
                    child._reserveIconSlot = anyIcon;
            }
            if (child.implicitWidth > maxW)
                maxW = child.implicitWidth;
            child.width = Qt.binding(() => menuCol.width);
        }

        root._actionItems = actions;
        root._measuredWidth = maxW;
        root._connectItemSignals();
        root._applyHighlights();
    }

    function _connectItemSignals() {
        const list = root._actionItems;
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (item._menuConnected)
                continue;
            item._menuConnected = true;
            item._hoveredIn.connect(() => {
                const idx = root._actionItems.indexOf(item);
                if (idx >= 0 && item.enabled) {
                    root._highlightedIndex = idx;
                    root._applyHighlights();
                }
            });
            item._hoveredOut.connect(() => {
                const idx = root._actionItems.indexOf(item);
                if (idx >= 0 && root._highlightedIndex === idx) {
                    root._highlightedIndex = -1;
                    root._applyHighlights();
                }
            });
            item._activated.connect(() => {
                root._activateItem(item);
            });
        }
    }

    function _applyHighlights() {
        const list = root._actionItems;
        for (let i = 0; i < list.length; ++i)
            list[i]._highlighted = (i === root._highlightedIndex && list[i].enabled);
    }

    function _activateItem(item) {
        if (!item || !item.enabled)
            return;
        if (item.closeOnTrigger) {
            root._closingInternally = true;
            root.close();
        }
        item.trigger();
    }

    function _firstEnabled(): int {
        const list = root._actionItems;
        for (let i = 0; i < list.length; ++i) {
            if (list[i].enabled)
                return i;
        }
        return -1;
    }

    function _lastEnabled(): int {
        const list = root._actionItems;
        for (let i = list.length - 1; i >= 0; --i) {
            if (list[i].enabled)
                return i;
        }
        return -1;
    }

    function _stepHighlight(step: int) {
        const list = root._actionItems;
        const n = list.length;
        if (n <= 0)
            return;
        const start = root._highlightedIndex >= 0 ? root._highlightedIndex : (step > 0 ? -1 : n);
        for (let offset = 1; offset <= n; ++offset) {
            const idx = (start + step * offset + n * 4) % n;
            if (list[idx].enabled) {
                root._highlightedIndex = idx;
                root._applyHighlights();
                root._ensureHighlightedVisible();
                return;
            }
        }
    }

    function _typeAhead(ch: string) {
        const list = root._actionItems;
        const n = list.length;
        if (n <= 0)
            return;
        const needle = ch.toLowerCase();
        const start = root._highlightedIndex >= 0 ? root._highlightedIndex : -1;
        for (let offset = 1; offset <= n; ++offset) {
            const idx = (start + offset) % n;
            const item = list[idx];
            if (item.enabled && item.text.toLowerCase().startsWith(needle)) {
                root._highlightedIndex = idx;
                root._applyHighlights();
                root._ensureHighlightedVisible();
                return;
            }
        }
    }

    function _ensureHighlightedVisible() {
        const list = root._actionItems;
        if (root._highlightedIndex < 0 || root._highlightedIndex >= list.length || menuFlick.height <= 0)
            return;
        const row = list[root._highlightedIndex];
        const maxY = Math.max(0, menuFlick.contentHeight - menuFlick.height);
        if (row.y < menuFlick.contentY) {
            menuWheel.stop();
            menuFlick.contentY = Math.max(0, row.y);
        } else if (row.y + row.height > menuFlick.contentY + menuFlick.height) {
            menuWheel.stop();
            menuFlick.contentY = Math.min(maxY, row.y + row.height - menuFlick.height);
        }
    }

    x: root._baseX
    y: root._baseY + root._slideY
    width: root._targetWidth
    height: root._targetHeight
    padding: 4
    modal: false
    focus: true
    closePolicy: Basic.Popup.CloseOnEscape | Basic.Popup.CloseOnPressOutside
    transformOrigin: {
        if (root._openAbove)
            return root._openLeft ? Item.BottomRight : Item.BottomLeft;
        return root._openLeft ? Item.TopRight : Item.TopLeft;
    }

    onAboutToShow: {
        root._menuOpen = true;
        if (!root._positionedExplicitly && root.anchorTarget) {
            const anchor = root.anchorTarget;
            const win = anchor.Window.window;
            const overlay = Basic.Overlay.overlay;
            if (win && overlay) {
                root.parent = overlay;
                root._syncItems();
                const w = root._calcWidth();
                const h = root._calcHeight();
                const pos = anchor.mapToItem(overlay, 0, 0);
                const margin = 8;
                const useRight = root.anchorAlignment === Qt.AlignRight;
                let tx = useRight ? (pos.x + anchor.width - w) : pos.x;
                root._openLeft = useRight || tx + w > win.width - margin;
                tx = Math.max(margin, Math.min(win.width - w - margin, tx));
                const spaceBelow = win.height - (pos.y + anchor.height + root.offset + margin);
                const spaceAbove = pos.y - root.offset - margin;
                root._openAbove = spaceBelow < h && spaceAbove > spaceBelow;
                const ty = root._openAbove ? (pos.y - root.offset - h) : (pos.y + anchor.height + root.offset);
                root._currentAnchor = anchor;
                root._baseX = Math.round(tx);
                root._baseY = Math.round(Math.max(margin, Math.min(win.height - h - margin, ty)));
            }
        }
    }

    onOpened: root._syncItems()

    onAboutToHide: {
        root._menuOpen = false;
        if (root._closingInternally) {
            root._closingInternally = false;
            root._suppressAnchor = null;
            root._suppressPending = false;
            return;
        }
        const anchor = root._currentAnchor;
        if (anchor) {
            root._suppressAnchor = anchor;
            root._suppressPending = true;
            root._lastHideMs = Date.now();
            Qt.callLater(root._settleSuppress);
        }
    }

    onClosed: {
        root._menuOpen = false;
        root._positionedExplicitly = false;
        root._slideY = 0;
        root._highlightedIndex = -1;
        root._applyHighlights();
    }

    Component.onDestruction: {
        if (root.visible)
            root.close();
    }

    Connections {
        target: root._watchedAnchor
        ignoreUnknownSignals: true

        function onVisibleChanged() {
            if (root._menuOpen && root._watchedAnchor && !root._watchedAnchor.visible) {
                root._closingInternally = true;
                root.close();
            }
        }

        function onEnabledChanged() {
            if (root._menuOpen && root._watchedAnchor && !root._watchedAnchor.enabled) {
                root._closingInternally = true;
                root.close();
            }
        }
    }

    Connections {
        target: root._hostWindow
        ignoreUnknownSignals: true

        function onActiveChanged() {
            if (root._menuOpen && root._hostWindow && !root._hostWindow.active) {
                root._closingInternally = true;
                root.close();
            }
        }

        function onClosing() {
            if (root._menuOpen) {
                root._closingInternally = true;
                root.close();
            }
        }
    }

    Connections {
        target: root._suppressAnchor
        ignoreUnknownSignals: true

        function onPressedChanged() {
            const anchor = root._suppressAnchor;
            if (!anchor || root._anchorPressed(anchor) !== false)
                return;
            // Defer past the trigger's clicked handler so a real click consumes the suppression first
            Qt.callLater(() => {
                if (root._suppressAnchor === anchor && root._anchorPressed(anchor) === false)
                    root._suppressAnchor = null;
            });
        }
    }

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                from: 0.95
                to: 1.0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideY"
                from: root._openAbove ? 5 : -5
                to: 0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
        }
    }

    exit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                to: 0.0
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                to: 0.97
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideY"
                to: root._openAbove ? 4 : -4
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
        }
    }

    background: Item {
        Loader {
            anchors.fill: parent
            active: root.visible
            sourceComponent: Component {
                Item {
                    ShadowFrame {
                        anchors.fill: parent
                        radius: Theme.radiusMedium
                    }

                    SurfacePlate {
                        id: menuPlate

                        anchors.fill: parent
                        fillColor: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor
                        borderColor: Theme.hairline
                        radius: Theme.radiusMedium
                        topSheen: Theme.isDark
                    }
                }
            }
        }
    }

    contentItem: Item {
        id: menuBody

        focus: true

        Keys.onDownPressed: event => {
            root._stepHighlight(1);
            event.accepted = true;
        }

        Keys.onUpPressed: event => {
            root._stepHighlight(-1);
            event.accepted = true;
        }

        Keys.onReturnPressed: event => {
            if (root._highlightedIndex >= 0 && root._highlightedIndex < root._actionItems.length)
                root._activateItem(root._actionItems[root._highlightedIndex]);
            event.accepted = true;
        }

        Keys.onEnterPressed: event => {
            if (root._highlightedIndex >= 0 && root._highlightedIndex < root._actionItems.length)
                root._activateItem(root._actionItems[root._highlightedIndex]);
            event.accepted = true;
        }

        Keys.onSpacePressed: event => {
            if (root._highlightedIndex >= 0 && root._highlightedIndex < root._actionItems.length)
                root._activateItem(root._actionItems[root._highlightedIndex]);
            event.accepted = true;
        }

        Keys.onEscapePressed: event => {
            root._closingInternally = true;
            root.close();
            event.accepted = true;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home) {
                root._highlightedIndex = root._firstEnabled();
                root._applyHighlights();
                root._ensureHighlightedVisible();
                event.accepted = true;
            } else if (event.key === Qt.Key_End) {
                root._highlightedIndex = root._lastEnabled();
                root._applyHighlights();
                root._ensureHighlightedVisible();
                event.accepted = true;
            } else if (event.text.length === 1 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                root._typeAhead(event.text);
                event.accepted = true;
            }
        }

        Flickable {
            id: menuFlick

            anchors.fill: parent
            clip: true
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: menuCol.width
            contentHeight: menuCol.implicitHeight

            SmoothWheelHandler {
                id: menuWheel

                flickable: menuFlick
                chainToParent: false
            }

            Column {
                id: menuCol

                width: menuFlick.width - (menuRail.draggable ? 12 : 0)
                spacing: 2
                onChildrenChanged: Qt.callLater(root._syncItems)
            }
        }

        ScrollRail {
            id: menuRail

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            flickable: menuFlick
            wheelHandler: menuWheel
            idleOpacity: 0.55
        }
    }
}
