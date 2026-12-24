pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

/* Lightweight grouping container for SidebarContent. Renders an optional section label with a trailing action
 * slot, shrinks to a hairline divider in icon-rail mode, and auto-hides when filtering removes every item in it */
Item {
    id: root

    property Sidebar _sidebar: null
    property Sidebar sidebar: root._sidebar
    readonly property bool collapsed: root.sidebar ? root.sidebar.effectivelyCollapsed : false
    readonly property bool isIconRail: root.sidebar ? root.sidebar.isIconRail : false
    readonly property real _railProgress: root.sidebar ? root.sidebar.iconRailProgress : 0.0
    readonly property real _railContentOpacity: root.sidebar ? root.sidebar.railContentOpacity : 1.0
    readonly property real _railDividerOpacity: Math.max(0.0, Math.min(1.0, (root._railProgress - 0.55) / 0.45))
    readonly property real _expandedRowWidth: root.sidebar
        ? Math.max(0, root.sidebar.expandedContentWidth - Theme.spacingSmall * 2) : root.width

    property string title: ""
    property bool collapsible: false
    property bool expanded: true
    property real spacing: 2
    property color labelColor: Theme.faintTextColor
    property alias action: actionSlot.data

    default property alias content: bodyColumn.data

    property bool _isFirstVisible: false
    readonly property bool _hasTitle: root.title.length > 0
    readonly property bool _hasAction: actionSlot.children.length > 0
    readonly property real _expandedHeaderHeight: (root._hasTitle || root._hasAction) ? 26 : 0
    readonly property real _collapsedHeaderHeight: (root._hasTitle && !root._isFirstVisible) ? 10 : 0

    property bool _filteredOut: false
    readonly property bool _showBody: root.expanded && !root._filteredOut

    signal toggled(bool expanded)

    function toggle() {
        if (!root.collapsible)
            return;
        root.expanded = !root.expanded;
        root.toggled(root.expanded);
    }

    function _updateFilterVisibility(active: bool) {
        if (!active) {
            if (root._filteredOut)
                root._filteredOut = false;
            return;
        }
        const kids = bodyColumn.children;
        let itemCount = 0;
        let anyMatched = false;
        for (let i = 0; i < kids.length; ++i) {
            const kid = kids[i];
            if (!kid)
                continue;
            if (kid instanceof SidebarItem) {
                itemCount += 1;
                if ((kid as SidebarItem)._isFilterMatched())
                    anyMatched = true;
            } else if (kid instanceof SidebarGroup) {
                const nested = kid as SidebarGroup;
                itemCount += 1;
                if (!nested._filteredOut)
                    anyMatched = true;
            }
        }
        const next = itemCount > 0 && !anyMatched;
        if (next !== root._filteredOut)
            root._filteredOut = next;
    }

    visible: !root._filteredOut
    implicitWidth: parent ? parent.width : 200
    implicitHeight: labelRow.height + bodyClip.height
    height: implicitHeight
    clip: false

    // Label row smoothly morphs into a hairline divider (or 0px for the top group) in icon-rail mode
    Item {
        id: labelRow

        x: 0
        y: 0
        width: parent.width
        height: root._expandedHeaderHeight
            + (root._collapsedHeaderHeight - root._expandedHeaderHeight) * root._railProgress
        visible: height > 0.5
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Theme.hairlineWidth
            color: Theme.hairline
            opacity: root._railDividerOpacity
            visible: root._hasTitle && !root._isFirstVisible && opacity > 0.001
        }

        Item {
            id: labelButton

            x: 0
            y: 0
            width: parent.width
            height: 26
            opacity: root._railContentOpacity
            visible: (root._hasTitle || root._hasAction) && opacity > 0.001
            enabled: !root.isIconRail && opacity > 0.5
            activeFocusOnTab: root.collapsible && !root.isIconRail
            Accessible.role: root.collapsible ? Accessible.Button : Accessible.Heading
            Accessible.name: root.title
            Accessible.description: root.collapsible ? (root.expanded ? qsTr("Collapse group") : qsTr("Expand group")) : ""

            HoverHandler {
                id: labelHover

                enabled: root.collapsible
                cursorShape: Qt.PointingHandCursor
            }

            Keys.onReturnPressed: event => {
                root.toggle();
                event.accepted = true;
            }
            Keys.onEnterPressed: event => {
                root.toggle();
                event.accepted = true;
            }
            Keys.onSpacePressed: event => {
                root.toggle();
                event.accepted = true;
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusSmall
                color: root.collapsible && (labelHover.hovered || labelButton.activeFocus) ? Theme.fillFaint : "transparent"

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            // Sits behind headerRow so trailing action buttons keep click priority over group collapse
            MouseArea {
                anchors.fill: parent
                enabled: root.collapsible
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.toggle()
            }

            /* Unified row keeps trailing actions and the collapse chevron flush on the right group
             * column and holds expanded width while fading so titles never squash during collapse */
            RowLayout {
                id: headerRow

                x: 10
                y: 0
                width: Math.max(0, Math.max(labelButton.width, root._expandedRowWidth) - 10)
                height: labelButton.height
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    visible: root._hasTitle
                    text: root.title
                    color: root.labelColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    font.weight: Font.Medium
                    font.letterSpacing: 0.4
                    renderType: Text.QtRendering
                }

                Row {
                    id: actionSlot

                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    visible: root._hasAction
                }

                Item {
                    id: chevronSlot

                    visible: root.collapsible
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter

                    MicroGlyph {
                        id: chevron

                        anchors.centerIn: parent
                        kind: MicroGlyph.ChevronDown
                        size: 11
                        color: root.labelColor
                        rotation: root.expanded ? 0 : -90

                        Behavior on rotation {
                            NumberAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: bodyClip

        x: 0
        y: labelRow.height
        width: parent.width
        height: root._showBody ? bodyColumn.implicitHeight : 0
        clip: true
        visible: root._showBody || height > 0.5

        Behavior on height {
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: bodyColumn

            width: parent.width
            spacing: root.spacing
            onChildrenChanged: {
                if (root.sidebar)
                    root.sidebar._scheduleRefresh();
            }
        }
    }
}
