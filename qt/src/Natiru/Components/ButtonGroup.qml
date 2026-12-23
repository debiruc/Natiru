pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Item {
    id: root

    enum Orientation {
        Horizontal,
        Vertical
    }

    property int orientation: ButtonGroup.Horizontal
    property bool equalWidth: false

    default property alias content: layout.data

    property int _visibleCount: 1
    property var _watched: []
    property bool _destroyed: false

    implicitWidth: layout.implicitWidth
    implicitHeight: layout.implicitHeight
    Accessible.role: Accessible.Grouping

    onOrientationChanged: root._syncLayout()
    onEqualWidthChanged: root._syncLayout()
    Component.onCompleted: root._syncLayout()
    Component.onDestruction: {
        root._destroyed = true;
        for (let i = 0; i < root._watched.length; ++i) {
            const item = root._watched[i];
            if (item)
                item.visibleChanged.disconnect(root._syncLayout);
        }
        root._watched = [];
    }

    function _watchChild(item) {
        for (let i = 0; i < root._watched.length; ++i) {
            if (root._watched[i] === item)
                return;
        }
        root._watched.push(item);
        item.visibleChanged.connect(root._syncLayout);
    }

    function _pruneWatched(currentChildren) {
        const alive = [];
        for (let i = 0; i < root._watched.length; ++i) {
            const candidate = root._watched[i];
            let found = false;
            for (let j = 0; j < currentChildren.length; ++j) {
                if (currentChildren[j] === candidate) {
                    found = true;
                    break;
                }
            }
            if (found)
                alive.push(candidate);
        }
        root._watched = alive;
    }

    function _applySeparator(sep, isHoriz) {
        sep._groupOrientation = isHoriz ? ButtonGroupSeparator.Vertical : ButtonGroupSeparator.Horizontal;
        sep.Layout.fillHeight = isHoriz;
        sep.Layout.fillWidth = !isHoriz;
        sep.Layout.minimumWidth = isHoriz ? 0 : -1;
        sep.Layout.preferredWidth = isHoriz ? 0 : -1;
        sep.Layout.maximumWidth = isHoriz ? 0 : Number.POSITIVE_INFINITY;
        sep.Layout.minimumHeight = isHoriz ? -1 : 0;
        sep.Layout.preferredHeight = isHoriz ? -1 : 0;
        sep.Layout.maximumHeight = isHoriz ? Number.POSITIVE_INFINITY : 0;
    }

    function _applyControl(item, isHoriz, hasPrev, hasNext, nextIsSep, equalW, maxW) {
        if (item.natiruGroupSlot === "button" || item.natiruGroupSlot === "input")
            item._inGroup = true;

        if (isHoriz) {
            item._flatLeft = hasPrev;
            item._flatRight = hasNext;
            item._flatTop = false;
            item._flatBottom = false;
            item._hideLeftBorder = hasPrev;
            item._hideRightBorder = nextIsSep;
            item._hideTopBorder = false;
            item._hideBottomBorder = false;
            item.Layout.fillHeight = true;
            if (equalW) {
                item.Layout.fillWidth = true;
                item.Layout.preferredWidth = maxW;
            }
            item.Layout.preferredHeight = -1;
        } else {
            item._flatLeft = false;
            item._flatRight = false;
            item._flatTop = hasPrev;
            item._flatBottom = hasNext;
            item._hideTopBorder = hasPrev;
            item._hideBottomBorder = nextIsSep;
            item._hideLeftBorder = false;
            item._hideRightBorder = false;
            item.Layout.fillWidth = true;
            item.Layout.fillHeight = false;
            item.Layout.preferredWidth = -1;
            item.Layout.preferredHeight = -1;
        }
    }

    function _syncLayout() {
        if (root._destroyed || !layout)
            return;
        const raw = layout.children;
        const slotted = [];
        const visibleSlotted = [];

        for (let i = 0; i < raw.length; ++i) {
            const child = raw[i];
            if (!child || child.natiruGroupSlot === undefined)
                continue;
            slotted.push(child);
            root._watchChild(child);
            if (child.visible)
                visibleSlotted.push(child);
        }
        root._pruneWatched(slotted);

        root._visibleCount = Math.max(1, visibleSlotted.length);
        const isHoriz = root.orientation === ButtonGroup.Horizontal;

        let maxW = 0;
        if (isHoriz && root.equalWidth) {
            for (let i = 0; i < visibleSlotted.length; ++i) {
                const it = visibleSlotted[i];
                if (it.natiruGroupSlot !== "separator")
                    maxW = Math.max(maxW, it.implicitWidth);
            }
        }

        for (let i = 0; i < visibleSlotted.length; ++i) {
            const item = visibleSlotted[i];
            if (item.natiruGroupSlot === "separator") {
                root._applySeparator(item, isHoriz);
                continue;
            }
            const hasPrev = i > 0;
            const hasNext = i + 1 < visibleSlotted.length;
            const nextIsSep = hasNext && visibleSlotted[i + 1].natiruGroupSlot === "separator";
            root._applyControl(item, isHoriz, hasPrev, hasNext, nextIsSep, root.equalWidth, maxW);
        }
    }

    function _moveFocus(step) {
        const raw = layout.children;
        const buttons = [];
        let activeIdx = -1;
        for (let i = 0; i < raw.length; ++i) {
            const child = raw[i];
            if (!child || child.natiruGroupSlot !== "button" || !child.visible || !child.enabled)
                continue;
            if (child.activeFocus)
                activeIdx = buttons.length;
            buttons.push(child);
        }
        if (buttons.length < 2 || activeIdx < 0)
            return false;
        const nextIdx = (activeIdx + step + buttons.length) % buttons.length;
        buttons[nextIdx].forceActiveFocus(Qt.TabFocusReason);
        return true;
    }

    Keys.onLeftPressed: event => {
        if (root.orientation === ButtonGroup.Horizontal && root._moveFocus(-1))
            event.accepted = true;
    }

    Keys.onRightPressed: event => {
        if (root.orientation === ButtonGroup.Horizontal && root._moveFocus(1))
            event.accepted = true;
    }

    Keys.onUpPressed: event => {
        if (root.orientation === ButtonGroup.Vertical && root._moveFocus(-1))
            event.accepted = true;
    }

    Keys.onDownPressed: event => {
        if (root.orientation === ButtonGroup.Vertical && root._moveFocus(1))
            event.accepted = true;
    }

    GridLayout {
        id: layout

        anchors.fill: parent
        rowSpacing: 0
        columnSpacing: 0
        columns: root.orientation === ButtonGroup.Horizontal ? root._visibleCount : 1

        onChildrenChanged: root._syncLayout()
    }
}
