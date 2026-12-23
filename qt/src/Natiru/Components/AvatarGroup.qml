pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Overlapping avatar stack with overflow counter.
 * Accepts either a model of `{ name, initials?, source?, status?, tint? }` entries
 * or declarative Avatar children added through the default property */
Item {
    id: root

    enum Size {
        XS,
        SM,
        MD,
        LG
    }

    property var model: []
    property int maxVisible: 4
    property int size: AvatarGroup.MD
    property bool autoColor: true
    property real overlap: 0.3
    property bool showOverflow: true
    property color overflowFill: "transparent"

    default property alias content: slots.data

    readonly property var _modelItems: root._modelArray()
    property var _childItems: []
    readonly property int count: root._modelCount + root._childItems.length
    readonly property int _modelCount: root._modelItems.length
    readonly property int _overflowCount: root.maxVisible > 0 ? Math.max(0, root.count - root.maxVisible) : 0
    readonly property int visibleCount: root.count - root._overflowCount

    readonly property int _diameter: root.size === AvatarGroup.XS ? 20
        : (root.size === AvatarGroup.SM ? 24 : (root.size === AvatarGroup.LG ? 48 : 32))
    readonly property real _step: Math.round(root._diameter * (1.0 - Math.max(0.0, Math.min(0.7, root.overlap))))
    readonly property real _ringWidth: root._diameter <= 20 ? 1.5 : 2
    readonly property int _shownSlots: root._overflowCount > 0 ? root.maxVisible : root.count

    function _modelArray(): var {
        if (!root.model)
            return [];
        return root.model.length !== undefined ? root.model : [];
    }

    function _declaredChildren(): var {
        const out = [];
        const raw = slots.children;
        for (let i = 0; i < raw.length; ++i) {
            if (raw[i] instanceof Avatar)
                out.push(raw[i]);
        }
        return out;
    }

    function _syncChildren() {
        const items = root._declaredChildren();
        root._childItems = items;
        const base = root._modelCount;
        for (let i = 0; i < items.length; ++i) {
            const av = items[i] as Avatar;
            const slot = base + i;
            const shown = root.maxVisible <= 0 || slot < root.maxVisible;
            av.size = root.size;
            av.showRing = true;
            av.ringColor = Theme.surfaceColor;
            av.visible = shown;
            av.x = shown ? slot * root._step : 0;
            av.y = 0;
        }
        root.implicitWidth = Math.max(root._diameter, root._shownSlots * root._step + root._diameter);
    }

    implicitWidth: Math.max(root._diameter, root._shownSlots * root._step + root._diameter)
    implicitHeight: root._diameter
    Accessible.role: Accessible.Grouping
    Accessible.name: root.count > 0 ? qsTr("%1 people").arg(root.count) : ""

    Component.onCompleted: root._syncChildren()
    onModelChanged: root._syncChildren()
    onMaxVisibleChanged: root._syncChildren()
    onSizeChanged: root._syncChildren()
    onOverlapChanged: root._syncChildren()

    Item {
        id: slots

        anchors.fill: parent

        onChildrenChanged: Qt.callLater(root._syncChildren)
    }

    Repeater {
        model: Math.min(root._modelCount, root._shownSlots)

        Item {
            required property int index

            readonly property var entry: root._modelItems[index]

            x: index * root._step
            width: root._diameter
            height: root._diameter

            Avatar {
                anchors.fill: parent
                size: root.size
                showRing: true
                name: parent.entry && parent.entry.name !== undefined ? String(parent.entry.name) : ""
                initials: parent.entry && parent.entry.initials !== undefined ? String(parent.entry.initials) : ""
                source: parent.entry && parent.entry.source !== undefined ? parent.entry.source : ""
                status: parent.entry && parent.entry.status !== undefined ? Number(parent.entry.status) : Avatar.None
                tint: parent.entry && parent.entry.tint !== undefined ? parent.entry.tint : "transparent"
                autoColor: root.autoColor
            }
        }
    }

    Item {
        visible: root.showOverflow && root._overflowCount > 0
        x: root._shownSlots * root._step
        width: root._diameter
        height: root._diameter

        Rectangle {
            anchors.fill: parent
            radius: root._diameter * 0.5
            antialiasing: true
            color: root.overflowFill.a > 0
                ? root.overflowFill
                : (Theme.isDark ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.10)
                                : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.075))
            border.width: root._ringWidth
            border.color: Theme.surfaceColor

            Rectangle {
                anchors.fill: parent
                anchors.margins: root._ringWidth
                radius: width * 0.5
                color: "transparent"
                border.width: Theme.hairlineWidth
                border.color: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.17 : 0.17)
            }

            Text {
                anchors.centerIn: parent
                text: "+" + root._overflowCount
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: root.size === AvatarGroup.XS ? 8 : (root.size === AvatarGroup.SM ? 9 : Theme.fontSizeMicro)
                font.weight: Font.Medium
                renderType: Text.QtRendering
            }
        }
    }
}
