pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Elastic middle container inside Sidebar. Stacks SidebarGroup, SidebarItem, or arbitrary custom components
 * vertically inside a wheel-scrolled Flickable with an auto-hiding ScrollRail */
Item {
    id: root

    readonly property string natiruSidebarRole: "content"

    property Sidebar sidebar: null
    readonly property bool collapsed: root.sidebar ? root.sidebar.effectivelyCollapsed : false
    readonly property bool isIconRail: root.sidebar ? root.sidebar.isIconRail : false
    readonly property real collapseProgress: root.sidebar ? root.sidebar.collapseProgress : 0.0
    readonly property real iconRailProgress: root.sidebar ? root.sidebar.iconRailProgress : 0.0
    readonly property real railContentOpacity: root.sidebar ? root.sidebar.railContentOpacity : 1.0
    property real padding: Theme.spacingSmall
    property real spacing: 2
    property Component emptyContent: null

    default property alias content: contentCol.data

    readonly property real _innerWidth: Math.max(0, root.width - root.padding * 2)
    readonly property bool _isEmpty: contentCol.children.length === 0

    implicitWidth: 200
    implicitHeight: contentFlick.height
    clip: true

    function install(owner: Sidebar, host: Item) {
        if (root.sidebar !== owner)
            root.sidebar = owner;
        if (root.parent !== host) {
            root.parent = host;
            root.x = 0;
            root.y = 0;
            root.width = Qt.binding(function() {
                return host.width;
            });
            root.height = Qt.binding(function() {
                return host.height;
            });
        }
    }

    function appendItem(item: Item) {
        if (!item)
            return;
        item.parent = contentCol;
        item.x = 0;
        item.width = Qt.binding(function() {
            return contentCol.width;
        });
    }

    Flickable {
        id: contentFlick

        anchors.fill: parent
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: contentCol.implicitHeight + root.padding * 2

        SmoothWheelHandler {
            id: contentWheel

            flickable: contentFlick
            chainToParent: false
        }

        Column {
            id: contentCol

            x: root.padding
            y: root.padding
            width: Math.max(0, contentFlick.width - root.padding * 2)
            spacing: root.spacing

            onChildrenChanged: {
                if (root.sidebar)
                    root.sidebar._scheduleRefresh();
            }
        }
    }

    // Offset past Sidebar's edge resize grip so the full 10px rail stays unobstructed and easy to drag
    ScrollRail {
        id: contentRail

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        railThickness: 10
        handleWidth: 4
        hoveredHandleWidth: 6
        flickable: contentFlick
        wheelHandler: contentWheel
        autoHide: true
        idleOpacity: 0.6
        active: !root.isIconRail && root.iconRailProgress < 0.5
    }

    Loader {
        anchors.centerIn: parent
        width: Math.min(parent.width - root.padding * 2, 240)
        visible: root._isEmpty && root.emptyContent !== null
        sourceComponent: root._isEmpty ? root.emptyContent : null
    }
}
