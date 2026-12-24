pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Fixed top container inside Sidebar. Hosts arbitrary user content (brand rows, search inputs, triggers) and
 * exposes the injected sidebar state so descendants adapt to collapse and icon-rail mode without manual wiring */
Item {
    id: root

    readonly property string natiruSidebarRole: "header"

    property Sidebar sidebar: null
    readonly property bool collapsed: root.sidebar ? root.sidebar.effectivelyCollapsed : false
    readonly property bool isIconRail: root.sidebar ? root.sidebar.isIconRail : false
    readonly property real collapseProgress: root.sidebar ? root.sidebar.collapseProgress : 0.0
    readonly property real iconRailProgress: root.sidebar ? root.sidebar.iconRailProgress : 0.0
    readonly property real railContentOpacity: root.sidebar ? root.sidebar.railContentOpacity : 1.0
    property bool hideInIconRail: false
    property real padding: Theme.spacingSmall
    property real spacing: Theme.spacingXS
    property color fillColor: "transparent"
    property bool showDivider: true
    property color dividerColor: Theme.hairline

    default property alias content: contentCol.data

    readonly property real _innerWidth: Math.max(0, root.width - root.padding * 2)
    readonly property real _expandedInnerWidth: root.sidebar
        ? Math.max(0, root.sidebar.expandedContentWidth - root.padding * 2) : root._innerWidth
    readonly property real _contentHeight: contentCol.implicitHeight
    readonly property bool _hasVisibleContent: root._contentHeight > 0.5
    readonly property real _baseHeight: root._hasVisibleContent
        ? root._contentHeight + root.padding * 2 + (root.showDivider ? Theme.hairlineWidth : 0) : 0
    readonly property real _collapseFactor: root.hideInIconRail ? (1.0 - root.iconRailProgress) : 1.0

    implicitWidth: 200
    implicitHeight: root._baseHeight * root._collapseFactor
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
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.fillColor
        visible: root.fillColor.a > 0

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Column {
        id: contentCol

        x: root.padding
        y: root.padding
        width: root.hideInIconRail ? Math.max(root._innerWidth, root._expandedInnerWidth) : root._innerWidth
        spacing: root.spacing
        opacity: root.hideInIconRail ? root.railContentOpacity : 1.0
        enabled: !root.hideInIconRail || root.railContentOpacity > 0.5
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.hairlineWidth
        color: root.dividerColor
        opacity: root.hideInIconRail ? root.railContentOpacity : 1.0
        visible: root._hasVisibleContent && root.showDivider && root.dividerColor.a > 0 && opacity > 0.001
    }
}
