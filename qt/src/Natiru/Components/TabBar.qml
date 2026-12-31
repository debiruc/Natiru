pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

/* Horizontal or vertical tab strip with gliding active indicator. Pairs declarative Tab children with
 * either currentIndex (e.g. StackLayout) or currentValue (matching Tab.value) */
Item {
    id: root

    enum Variant {
        Segmented,
        Line,
        Ghost
    }

    enum Size {
        SM,
        MD,
        LG
    }

    enum IndicatorSide {
        Leading,
        Trailing
    }

    property int variant: TabBar.Segmented
    property int size: TabBar.MD
    property int orientation: Qt.Horizontal
    property int indicatorSide: TabBar.Leading
    property int currentIndex: 0
    property var currentValue: undefined
    property bool controlled: false
    property bool equalWidth: false
    property bool accentIndicator: false
    property bool showLineRail: false
    // Line indicator width as a fraction of the active tab width; clamped to (0, 1] and centered in the tab
    property real indicatorWidthFactor: 1.0
    property real radius: -1

    default property alias content: tabFlow.data

    readonly property int count: root._tabs.length

    signal activated(var value, int index)

    property var _tabs: []
    property var _watched: []
    property bool _syncing: false
    property bool _indicatorReady: false
    property bool _destroyed: false

    readonly property bool _vertical: root.orientation === Qt.Vertical
    readonly property bool _isSegmented: root.variant === TabBar.Segmented
    readonly property bool _isLine: root.variant === TabBar.Line
    readonly property bool _isGhost: root.variant === TabBar.Ghost
    readonly property bool _useAccentPill: root._isGhost || (root._isSegmented && root.accentIndicator)

    readonly property int _barPad: root._isSegmented ? 3 : 0
    readonly property int _gap: root._isLine
        ? (root._vertical ? 2 : (root.size === TabBar.SM ? 16 : (root.size === TabBar.LG ? 22 : 18)))
        : 2
    readonly property int _outerHeight: root.size === TabBar.LG ? 40 : (root.size === TabBar.SM ? 28 : 34)
    readonly property int _cellHeight: root._isSegmented ? root._outerHeight - root._barPad * 2 : root._outerHeight
    readonly property real _trackRadius: root.radius >= 0 ? root.radius
        : (root.size === TabBar.SM ? Theme.radiusSmall + 1 : Theme.radiusMedium)
    readonly property real _pillRadius: root._isSegmented
        ? Math.max(4, root._trackRadius - 2)
        : (root.size === TabBar.SM ? Theme.radiusSmall : Theme.radiusMedium)

    readonly property int _effectiveIndex: {
        if (root.controlled && root.currentValue !== undefined) {
            for (let i = 0; i < root._tabs.length; ++i) {
                const tab = root._tabs[i] as Tab;
                if (tab && tab.value === root.currentValue)
                    return i;
            }
            return -1;
        }
        return root.currentIndex;
    }

    readonly property Tab _activeTab: (root._effectiveIndex >= 0 && root._effectiveIndex < root._tabs.length)
        ? (root._tabs[root._effectiveIndex] as Tab)
        : null

    readonly property color _trackFill: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.canvasColor, 0.48)
        : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.045)
    readonly property color _trackBorder: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.075 : 0.09)

    readonly property color _pillFill: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.095)
        : Theme.surfaceColor
    readonly property color _pillBorder: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.11 : 0.11)

    function _watchTab(tab: Tab) {
        for (let i = 0; i < root._watched.length; ++i) {
            if (root._watched[i] === tab)
                return;
        }
        root._watched.push(tab);
        tab.visibleChanged.connect(root._syncTabs);
    }

    function _applyLayout(tab: Tab) {
        if (!tab)
            return;
        // Equal-width cells and the vertical strip stretch every Tab across its GridLayout track
        tab.Layout.fillWidth = root._vertical || root.equalWidth;
        tab.Layout.preferredWidth = (!root._vertical && root.equalWidth) ? 1 : -1;
        tab.Layout.fillHeight = !root._vertical && root._isLine;
    }

    function _syncTabs() {
        if (root._destroyed || !tabFlow)
            return;
        const list = [];
        const raw = tabFlow.children;
        for (let i = 0; i < raw.length; ++i) {
            const child = raw[i];
            if (child && child instanceof Tab) {
                const tab = child as Tab;
                root._watchTab(tab);
                if (tab.visible) {
                    tab._attachBar(root, list.length);
                    list.push(tab);
                } else {
                    tab._attachBar(root, -1);
                }
                root._applyLayout(tab);
            }
        }
        root._tabs = list;
        if (list.length === 0)
            return;
        if (root.controlled) {
            glider.syncTarget();
            readyTimer.restart();
            return;
        }
        if (root.currentValue !== undefined) {
            root._applyValue(root.currentValue);
        } else {
            const clamped = Math.max(0, Math.min(root.currentIndex, list.length - 1));
            root._syncing = true;
            root.currentIndex = clamped;
            const t = list[clamped] as Tab;
            if (t && t.value !== undefined)
                root.currentValue = t.value;
            root._syncing = false;
        }
        glider.syncTarget();
        readyTimer.restart();
    }

    function _applyValue(val: var) {
        if (root._syncing || root.controlled || val === undefined)
            return;
        for (let i = 0; i < root._tabs.length; ++i) {
            const tab = root._tabs[i] as Tab;
            if (tab && tab.value === val) {
                if (root.currentIndex !== i) {
                    root._syncing = true;
                    root.currentIndex = i;
                    root._syncing = false;
                }
                return;
            }
        }
    }

    function _applyIndex(idx: int) {
        if (root._syncing || root.controlled || idx < 0 || idx >= root._tabs.length)
            return;
        const tab = root._tabs[idx] as Tab;
        if (tab && tab.value !== undefined && root.currentValue !== tab.value) {
            root._syncing = true;
            root.currentValue = tab.value;
            root._syncing = false;
        }
    }

    function _activateIndex(idx: int) {
        if (idx < 0 || idx >= root._tabs.length)
            return;
        const tab = root._tabs[idx] as Tab;
        if (!tab || !tab.enabled)
            return;
        if (!root.controlled) {
            root._syncing = true;
            root.currentIndex = idx;
            if (tab.value !== undefined)
                root.currentValue = tab.value;
            root._syncing = false;
        }
        root.activated(tab.value !== undefined ? tab.value : idx, idx);
    }

    function _moveFocus(fromIndex: int, step: int) {
        const n = root._tabs.length;
        if (n <= 1)
            return;
        for (let offset = 1; offset <= n; ++offset) {
            const nextIdx = (fromIndex + step * offset + n * 4) % n;
            const tab = root._tabs[nextIdx] as Tab;
            if (tab && tab.enabled) {
                root._activateIndex(nextIdx);
                tab.forceActiveFocus(Qt.TabFocusReason);
                return;
            }
        }
    }

    function _focusEdge(first: bool) {
        const n = root._tabs.length;
        for (let i = 0; i < n; ++i) {
            const idx = first ? i : (n - 1 - i);
            const tab = root._tabs[idx] as Tab;
            if (tab && tab.enabled) {
                root._activateIndex(idx);
                tab.forceActiveFocus(Qt.TabFocusReason);
                return;
            }
        }
    }

    implicitWidth: tabFlow.implicitWidth + root._barPad * 2
    implicitHeight: root._vertical
        ? tabFlow.implicitHeight + root._barPad * 2
        : root._outerHeight
    Accessible.role: Accessible.PageTabList

    Component.onCompleted: Qt.callLater(root._syncTabs)
    Component.onDestruction: {
        root._destroyed = true;
        for (let i = 0; i < root._watched.length; ++i) {
            const tab = root._watched[i] as Tab;
            if (tab && tab.visibleChanged)
                tab.visibleChanged.disconnect(root._syncTabs);
        }
        root._watched = [];
    }
    onCurrentIndexChanged: root._applyIndex(root.currentIndex)
    onCurrentValueChanged: root._applyValue(root.currentValue)
    onEqualWidthChanged: {
        for (let i = 0; i < root._tabs.length; ++i)
            root._applyLayout(root._tabs[i] as Tab);
    }
    onOrientationChanged: {
        for (let i = 0; i < root._tabs.length; ++i)
            root._applyLayout(root._tabs[i] as Tab);
        root._indicatorReady = false;
        Qt.callLater(glider.syncTarget);
        readyTimer.restart();
    }
    onVariantChanged: {
        for (let i = 0; i < root._tabs.length; ++i)
            root._applyLayout(root._tabs[i] as Tab);
        root._indicatorReady = false;
        Qt.callLater(glider.syncTarget);
        readyTimer.restart();
    }
    onVisibleChanged: {
        if (!visible)
            root._indicatorReady = false;
        else
            readyTimer.restart();
    }

    // Locks indicator animation until initial layout settles so the pill never flies in from (0,0)
    Timer {
        id: readyTimer

        interval: 20
        onTriggered: {
            glider.syncTarget();
            if (root.visible && root._activeTab && root._activeTab.width > 0 && root._activeTab.height > 0)
                root._indicatorReady = true;
        }
    }

    SurfacePlate {
        id: trackPlate

        anchors.fill: parent
        visible: root._isSegmented
        fillColor: root._trackFill
        borderColor: root._trackBorder
        radius: root._trackRadius
    }

    // Subtle full-span divider rail for Line variant (bottom when horizontal, left or right when vertical)
    Rectangle {
        visible: root._isLine && root.showLineRail
        x: root._vertical ? (root.indicatorSide === TabBar.Trailing ? root.width - width : 0) : 0
        y: root._vertical ? 0 : root.height - height
        width: root._vertical ? Theme.hairlineWidth : root.width
        height: root._vertical ? root.height : Theme.hairlineWidth
        color: Theme.hairline
    }

    Item {
        id: glider

        property real targetX: root._barPad
        property real targetY: root._barPad
        property real targetW: 0
        property real targetH: 0

        function syncTarget() {
            const t = root._activeTab;
            if (t && t.width > 0 && t.height > 0) {
                glider.targetX = root._barPad + t.x;
                glider.targetY = root._barPad + t.y;
                glider.targetW = t.width;
                glider.targetH = t.height;
            } else if (!t) {
                glider.targetW = 0;
                glider.targetH = 0;
            }
        }

        readonly property real lineWidthFactor: Math.max(0.1, Math.min(1.0, root.indicatorWidthFactor))
        readonly property real lineTargetW: glider.targetW * glider.lineWidthFactor

        z: root._isLine ? 2 : 0
        visible: glider.targetW > 0 && glider.targetH > 0
        x: root._isLine
            ? (root._vertical
               ? (root.indicatorSide === TabBar.Trailing ? root.width - 2 : 0)
               : glider.targetX + (glider.targetW - glider.lineTargetW) * 0.5)
            : glider.targetX
        y: root._isLine
            ? (root._vertical ? glider.targetY + 4 : root.height - 2)
            : glider.targetY
        width: root._isLine
            ? (root._vertical ? 2 : glider.lineTargetW)
            : glider.targetW
        height: root._isLine
            ? (root._vertical ? Math.max(8, glider.targetH - 8) : 2)
            : glider.targetH

        Behavior on x {
            enabled: root._indicatorReady && root.visible

            NumberAnimation {
                duration: Theme.durationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on y {
            enabled: root._indicatorReady && root.visible

            NumberAnimation {
                duration: Theme.durationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on width {
            enabled: root._indicatorReady && root.visible

            NumberAnimation {
                duration: Theme.durationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on height {
            enabled: root._indicatorReady && root.visible

            NumberAnimation {
                duration: Theme.durationNormal
                easing.type: Easing.OutCubic
            }
        }

        Connections {
            target: root

            function on_ActiveTabChanged() {
                glider.syncTarget();
            }

            function onWidthChanged() {
                glider.syncTarget();
            }

            function onHeightChanged() {
                glider.syncTarget();
            }
        }

        Connections {
            target: root._activeTab

            function onXChanged() {
                glider.syncTarget();
            }

            function onYChanged() {
                glider.syncTarget();
            }

            function onWidthChanged() {
                glider.syncTarget();
            }

            function onHeightChanged() {
                glider.syncTarget();
            }
        }

        SurfacePlate {
            id: pillPlate

            anchors.fill: parent
            visible: !root._isLine
            fillColor: root._pillFill
            borderColor: root._pillBorder
            radius: root._pillRadius
        }

        Rectangle {
            anchors.fill: parent
            visible: root._isLine
            antialiasing: true
            radius: 1
            color: Theme.accentColor

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    GridLayout {
        id: tabFlow

        z: 1
        x: root._barPad
        y: root._barPad
        width: (root._vertical || root.equalWidth)
            ? Math.max(0, root.width - root._barPad * 2)
            : implicitWidth
        height: Math.max(0, root.height - root._barPad * 2)
        columns: root._vertical ? 1 : Math.max(1, root._tabs.length)
        rows: root._vertical ? Math.max(1, root._tabs.length) : 1
        columnSpacing: root._gap
        rowSpacing: root._gap

        onChildrenChanged: Qt.callLater(root._syncTabs)
        onWidthChanged: glider.syncTarget()
        onHeightChanged: glider.syncTarget()
    }
}
