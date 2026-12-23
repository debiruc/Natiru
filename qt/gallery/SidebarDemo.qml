pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property int demoVariant: N.Sidebar.Variant.Docked
    property int demoSide: N.Sidebar.Left
    property int demoCollapsible: N.Sidebar.Collapsible.Icon
    property string demoFilter: ""
    property string lastEvent: qsTr("Select an item")

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Sidebar — Composition Shell")
        description: qsTr("Docked / Floating / Inset variants, left or right side, icon-rail or offcanvas collapse, drag-to-resize, filterText search, and nested items")

        headerExtra: [
            N.Badge {
                text: root.lastEvent
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingLarge

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                Row {
                    spacing: Theme.spacingMedium

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Variant")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    Row {
                        spacing: Theme.spacingXS

                        N.Button {
                            text: qsTr("Docked")
                            size: N.Button.XS
                            variant: root.demoVariant === N.Sidebar.Variant.Docked ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoVariant = N.Sidebar.Variant.Docked
                        }

                        N.Button {
                            text: qsTr("Floating")
                            size: N.Button.XS
                            variant: root.demoVariant === N.Sidebar.Variant.Floating ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoVariant = N.Sidebar.Variant.Floating
                        }

                        N.Button {
                            text: qsTr("Inset")
                            size: N.Button.XS
                            variant: root.demoVariant === N.Sidebar.Variant.Inset ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoVariant = N.Sidebar.Variant.Inset
                        }
                    }
                }

                Row {
                    spacing: Theme.spacingMedium

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Side")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    Row {
                        spacing: Theme.spacingXS

                        N.Button {
                            text: qsTr("Left")
                            size: N.Button.XS
                            variant: root.demoSide === N.Sidebar.Left ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoSide = N.Sidebar.Left
                        }

                        N.Button {
                            text: qsTr("Right")
                            size: N.Button.XS
                            variant: root.demoSide === N.Sidebar.Right ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoSide = N.Sidebar.Right
                        }
                    }
                }

                Row {
                    spacing: Theme.spacingMedium

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Collapsible")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    Row {
                        spacing: Theme.spacingXS

                        N.Button {
                            text: qsTr("Icon")
                            size: N.Button.XS
                            variant: root.demoCollapsible === N.Sidebar.Collapsible.Icon ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoCollapsible = N.Sidebar.Collapsible.Icon
                        }

                        N.Button {
                            text: qsTr("Offcanvas")
                            size: N.Button.XS
                            variant: root.demoCollapsible === N.Sidebar.Collapsible.Offcanvas ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoCollapsible = N.Sidebar.Collapsible.Offcanvas
                        }

                        N.Button {
                            text: qsTr("None")
                            size: N.Button.XS
                            variant: root.demoCollapsible === N.Sidebar.Collapsible.None ? N.Button.Primary : N.Button.Secondary
                            onClicked: root.demoCollapsible = N.Sidebar.Collapsible.None
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSmall

                    N.Input {
                        Layout.fillWidth: true
                        size: N.Input.SM
                        placeholderText: qsTr("Filter items via sidebar.filterText...")
                        leadingIconCode: Lucide.Search
                        clearable: true
                        text: root.demoFilter
                        onTextEdited: text => root.demoFilter = text
                        onCleared: root.demoFilter = ""
                    }

                    N.Button {
                        text: qsTr("Toggle")
                        size: N.Button.XS
                        onClicked: demoSidebar.toggle()
                    }
                }
            }
        }
    }

    // Live preview card: Docked sidebar curves concentrically with the outer Card via per-corner SDF radii
    N.Card {
        Layout.fillWidth: true
        padding: 0
        fillColor: Theme.isDark ? Theme.mix(Theme.canvasColor, Theme.surfaceColor, 0.55)
            : Theme.mix(Theme.canvasColor, Theme.surfaceColor, 0.35)

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 460
            objectName: "sidebarPreviewFrame"

            RowLayout {
                id: previewRow

                anchors.fill: parent
                anchors.margins: Theme.hairlineWidth
                spacing: 0
                layoutDirection: root.demoSide === N.Sidebar.Right ? Qt.RightToLeft : Qt.LeftToRight

            N.Sidebar {
                id: demoSidebar

                readonly property bool _isDocked: root.demoVariant === N.Sidebar.Variant.Docked
                readonly property real _innerCorner: Math.max(0, Theme.radiusCard - Theme.hairlineWidth)

                Layout.fillHeight: true
                Layout.preferredWidth: implicitWidth
                Layout.minimumWidth: 0
                variant: root.demoVariant
                side: root.demoSide
                collapsible: root.demoCollapsible
                resizable: true
                expandedWidth: 236
                minWidth: 180
                maxWidth: 340
                topLeftRadius: _isDocked ? (root.demoSide === N.Sidebar.Left ? _innerCorner : 0) : -1
                bottomLeftRadius: _isDocked ? (root.demoSide === N.Sidebar.Left ? _innerCorner : 0) : -1
                topRightRadius: _isDocked ? (root.demoSide === N.Sidebar.Right ? _innerCorner : 0) : -1
                bottomRightRadius: _isDocked ? (root.demoSide === N.Sidebar.Right ? _innerCorner : 0) : -1
                drawTop: !_isDocked
                drawBottom: !_isDocked
                drawLeft: !_isDocked || root.demoSide === N.Sidebar.Right
                drawRight: !_isDocked || root.demoSide === N.Sidebar.Left
                filterText: root.demoFilter
                currentValue: "overview"
                onActivated: value => root.lastEvent = qsTr("Activated: %1").arg(String(value))
                onToggled: collapsed => root.lastEvent = collapsed ? qsTr("Collapsed") : qsTr("Expanded")
                onWidthResized: width => root.lastEvent = qsTr("Width: %1px").arg(Math.round(width))

                N.SidebarHeader {
                    Item {
                        width: parent.width
                        height: 28
                        clip: true

                        Row {
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.spacingSmall
                            opacity: demoSidebar.railContentOpacity
                            visible: opacity > 0.001

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                height: 22
                                radius: Theme.radiusSmall
                                color: Theme.accentColor

                                Text {
                                    anchors.centerIn: parent
                                    text: "S"
                                    color: Theme.brightTextColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    font.weight: Font.Bold
                                    renderType: Text.QtRendering
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Workspace")
                                color: Theme.textColor
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                renderType: Text.QtRendering
                            }
                        }

                        N.SidebarTrigger {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, (parent.width - width)
                                - Math.round(Math.max(0, (demoSidebar.collapsedWidth - Theme.spacingSmall * 2) - width) * 0.5)
                                * demoSidebar.iconRailProgress)
                            sidebar: demoSidebar
                            tooltipText: qsTr("Toggle sidebar")
                        }
                    }
                }

                N.SidebarContent {
                    N.SidebarGroup {
                        title: qsTr("GENERAL")

                        action: [
                            N.Button {
                                iconOnly: true
                                iconCode: Lucide.Plus
                                size: N.Button.XS
                                variant: N.Button.Ghost
                                Accessible.name: qsTr("New page")
                                onClicked: root.lastEvent = qsTr("Group action: +")
                            }
                        ]

                        N.SidebarItem {
                            text: qsTr("Overview")
                            value: "overview"
                            iconCode: Lucide.LayoutDashboard
                            badge: "New"
                            badgeTone: N.Badge.Accent
                        }

                        N.SidebarItem {
                            text: qsTr("Inbox")
                            value: "inbox"
                            iconCode: Lucide.Inbox
                            badge: "12"
                            badgeTone: N.Badge.Info

                            actions: [
                                N.Button {
                                    iconOnly: true
                                    iconCode: Lucide.Ellipsis
                                    size: N.Button.XS
                                    variant: N.Button.Ghost
                                    Accessible.name: qsTr("More")
                                    onClicked: root.lastEvent = qsTr("Item action: More")
                                }
                            ]
                        }

                        N.SidebarItem {
                            text: qsTr("Search")
                            value: "search"
                            description: qsTr("Command palette and filters")
                            iconCode: Lucide.Search
                            keywords: ["find", "query"]
                        }
                    }

                    N.SidebarGroup {
                        title: qsTr("PROJECTS")
                        collapsible: true

                        action: [
                            N.Button {
                                iconOnly: true
                                iconCode: Lucide.Plus
                                size: N.Button.XS
                                variant: N.Button.Ghost
                                Accessible.name: qsTr("New project")
                                onClicked: root.lastEvent = qsTr("Project action: +")
                            }
                        ]

                        N.SidebarItem {
                            text: qsTr("Documents")
                            value: "docs"
                            iconCode: Lucide.FolderOpen
                            expanded: true

                            N.SidebarItem {
                                text: qsTr("Specifications")
                                value: "specs"
                                iconCode: Lucide.FileText
                            }

                            N.SidebarItem {
                                text: qsTr("Design Tokens")
                                value: "tokens"
                                iconCode: Lucide.Palette
                            }
                        }

                        N.SidebarItem {
                            text: qsTr("Components")
                            value: "components"
                            iconCode: Lucide.Component

                            N.SidebarItem {
                                text: qsTr("Buttons")
                                value: "buttons"
                                iconCode: Lucide.MousePointerClick
                            }

                            N.SidebarItem {
                                text: qsTr("Sidebar")
                                value: "sidebar"
                                iconCode: Lucide.PanelLeft
                            }
                        }
                    }

                    N.SidebarGroup {
                        title: qsTr("SYSTEM")

                        N.SidebarItem {
                            text: qsTr("Settings")
                            value: "settings"
                            iconCode: Lucide.Settings
                            keywords: ["preferences", "config"]
                        }

                        N.SidebarItem {
                            text: qsTr("Members")
                            value: "members"
                            iconCode: Lucide.Users
                            badge: "4"
                        }
                    }
                }

                N.SidebarFooter {
                    Item {
                        width: parent.width
                        height: 28
                        clip: true

                        N.Avatar {
                            id: footerAvatar

                            anchors.verticalCenter: parent.verticalCenter
                            x: 6
                            name: qsTr("Ada Lovelace")
                            size: N.Avatar.XS
                        }

                        Column {
                            x: footerAvatar.x + footerAvatar.width + Theme.spacingSmall
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, demoSidebar.expandedContentWidth - Theme.spacingSmall * 2 - x)
                            spacing: 0
                            opacity: demoSidebar.railContentOpacity
                            visible: opacity > 0.001

                            Text {
                                width: parent.width
                                text: qsTr("Ada Lovelace")
                                color: Theme.textColor
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                renderType: Text.QtRendering
                            }

                            Text {
                                width: parent.width
                                text: qsTr("ada@natiru.dev")
                                color: Theme.faintTextColor
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeMicro
                                renderType: Text.QtRendering
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingLarge
                    spacing: Theme.spacingMedium

                    Text {
                        text: qsTr("Content area")
                        color: Theme.textColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeBase
                        font.weight: Font.Medium
                        renderType: Text.QtRendering
                    }

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("The sidebar owns only the shell: plate, slots, scrolling, collapse, resize, filter, and selection. Everything inside is plain QML composed by you.")
                        color: Theme.mutedTextColor
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    N.Badge {
                        text: qsTr("Visible items: %1").arg(demoSidebar.visibleItemCount)
                        tone: demoSidebar.hasFilterMatches ? N.Badge.Neutral : N.Badge.Warn
                        size: N.Badge.SM
                    }
                }
            }
        }
        }
    }

    // Hooks for automated screenshot verification of variant and side states
    Item {
        objectName: "sidebarFloatingHook"
        visible: false

        function open() {
            root.demoVariant = N.Sidebar.Variant.Floating;
        }
    }

    Item {
        objectName: "sidebarInsetHook"
        visible: false

        function open() {
            root.demoVariant = N.Sidebar.Variant.Inset;
        }
    }

    Item {
        objectName: "sidebarRightHook"
        visible: false

        function open() {
            root.demoSide = N.Sidebar.Right;
        }
    }

}

