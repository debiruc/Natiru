pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

Window {
    id: root

    property string activePage: "feedback"
    property int toastPosition: N.ToastHost.BottomRight
    property bool toastStacked: true
    property bool toastExpanded: false
    property string sidebarFilter: ""
    property string sidebarEvent: qsTr("Ready")

    readonly property var _pages: [
        { id: "attachment", title: qsTr("Attachment"), icon: Lucide.Paperclip, file: "AttachmentDemo.qml", group: "forms" },
        { id: "button", title: qsTr("Button"), icon: Lucide.MousePointerClick, file: "ButtonDemo.qml", group: "actions" },
        { id: "buttongroup", title: qsTr("ButtonGroup"), icon: Lucide.Group, file: "ButtonGroupDemo.qml", group: "actions" },
        { id: "input", title: qsTr("Input"), icon: Lucide.TextCursorInput, file: "InputDemo.qml", group: "forms" },
        { id: "textarea", title: qsTr("TextArea"), icon: Lucide.FileText, file: "TextAreaDemo.qml", group: "forms" },
        { id: "select", title: qsTr("Select & Label"), icon: Lucide.ChevronsUpDown, file: "SelectDemo.qml", group: "forms" },
        { id: "popcombo", title: qsTr("Popover & Combo"), icon: Lucide.Search, file: "PopoverComboboxDemo.qml", group: "overlays" },
        { id: "selection", title: qsTr("Checkbox & Radio"), icon: Lucide.CheckSquare, file: "SelectionDemo.qml", group: "forms" },
        { id: "sliderdate", title: qsTr("Slider & Date"), icon: Lucide.CalendarRange, file: "SliderDateDemo.qml", group: "forms" },
        { id: "tabs", title: qsTr("Tabs"), icon: Lucide.PanelTop, file: "TabsDemo.qml", group: "layout" },
        { id: "accordion", title: qsTr("Accordion"), icon: Lucide.ListCollapse, file: "AccordionDemo.qml", group: "layout" },
        { id: "cardbadge", title: qsTr("Card & Badge"), icon: Lucide.CreditCard, file: "CardBadgeDemo.qml", group: "layout" },
        { id: "data", title: qsTr("Data & Identity"), icon: Lucide.Table, file: "DataDemo.qml", group: "data" },
        { id: "pagination", title: qsTr("Pagination"), icon: Lucide.ListOrdered, file: "PaginationDemo.qml", group: "data" },
        { id: "overlays", title: qsTr("Overlays"), icon: Lucide.Layers, file: "OverlaysDemo.qml", group: "overlays" },
        { id: "feedback", title: qsTr("Feedback"), icon: Lucide.Bell, file: "FeedbackDemo.qml", group: "feedback" },
        { id: "scroll", title: qsTr("Scroll"), icon: Lucide.GalleryVertical, file: "ScrollDemo.qml", group: "feedback" },
        { id: "toggle", title: qsTr("Toggle"), icon: Lucide.ToggleRight, file: "ToggleDemo.qml", group: "forms" },
        { id: "sidebar", title: qsTr("Sidebar"), icon: Lucide.PanelLeft, file: "SidebarDemo.qml", group: "layout" }
    ]

    readonly property var _groups: [
        { id: "actions", title: qsTr("ACTIONS") },
        { id: "forms", title: qsTr("FORMS") },
        { id: "layout", title: qsTr("LAYOUT") },
        { id: "overlays", title: qsTr("OVERLAYS") },
        { id: "data", title: qsTr("DATA") },
        { id: "feedback", title: qsTr("FEEDBACK") }
    ]

    readonly property int _activeIndex: {
        for (let i = 0; i < _pages.length; ++i) {
            if (_pages[i].id === root.activePage)
                return i;
        }
        return 0;
    }

    onActivePageChanged: {
        pageWheel.stop();
        pageFlick.contentY = 0;
    }

    width: 1020
    height: 730
    visible: false
    color: Theme.canvasColor
    title: qsTr("Natiru Gallery")

    Rectangle {
        anchors.fill: parent
        color: Theme.canvasColor

        Behavior on color {
            ColorAnimation {
                duration: Theme.durationNormal
                easing.type: Easing.OutCubic
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            N.Sidebar {
                id: gallerySidebar

                Layout.fillHeight: true
                Layout.preferredWidth: implicitWidth
                Layout.minimumWidth: 0
                collapsible: N.Sidebar.Collapsible.Icon
                resizable: true
                expandedWidth: 220
                minWidth: 170
                maxWidth: 320
                currentValue: root.activePage
                filterText: root.sidebarFilter
                onActivated: value => {
                    root.activePage = String(value);
                    root.sidebarEvent = qsTr("Opened %1").arg(String(value));
                }
                onToggled: collapsed => root.sidebarEvent = collapsed ? qsTr("Collapsed") : qsTr("Expanded")
                onWidthResized: width => root.sidebarEvent = qsTr("Width %1px").arg(Math.round(width))

                N.SidebarHeader {
                    showDivider: true

                    Item {
                        width: parent.width
                        height: 30
                        clip: true

                        Row {
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Theme.spacingSmall
                            opacity: gallerySidebar.railContentOpacity
                            visible: opacity > 0.001

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 24
                                height: 24
                                radius: Theme.radiusSmall
                                color: Theme.accentColor

                                Text {
                                    anchors.centerIn: parent
                                    text: "N"
                                    color: Theme.brightTextColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.Bold
                                    renderType: Text.QtRendering
                                }
                            }

                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 0

                                Text {
                                    text: qsTr("Natiru")
                                    color: Theme.textColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeBase
                                    font.weight: Font.Medium
                                    renderType: Text.QtRendering
                                }

                                Text {
                                    text: qsTr("Qt Quick Gallery")
                                    color: Theme.faintTextColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMicro
                                    renderType: Text.QtRendering
                                }
                            }
                        }

                        N.SidebarTrigger {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, (parent.width - width)
                                - Math.round(Math.max(0, (gallerySidebar.collapsedWidth - Theme.spacingSmall * 2) - width) * 0.5)
                                * gallerySidebar.iconRailProgress)
                            sidebar: gallerySidebar
                            tooltipText: gallerySidebar.collapsed ? qsTr("Expand sidebar") : qsTr("Collapse sidebar")
                        }
                    }
                }

                N.SidebarContent {
                    Item {
                        width: parent.width
                        height: Math.round(searchInput.implicitHeight * (1.0 - gallerySidebar.iconRailProgress))
                        visible: height > 0.5
                        clip: true

                        N.Input {
                            id: searchInput

                            x: 0
                            y: 0
                            width: Math.max(parent.width, gallerySidebar.expandedContentWidth - Theme.spacingSmall * 2)
                            height: implicitHeight
                            opacity: gallerySidebar.railContentOpacity
                            enabled: !gallerySidebar.isIconRail
                            size: N.Input.SM
                            placeholderText: qsTr("Search...")
                            leadingIconCode: Lucide.Search
                            text: root.sidebarFilter
                            onTextEdited: text => root.sidebarFilter = text
                            onCleared: root.sidebarFilter = ""
                        }
                    }

                    Repeater {
                        model: root._groups

                        N.SidebarGroup {
                            id: galleryGroup

                            required property var modelData

                            title: modelData.title
                            collapsible: true

                            Repeater {
                                model: root._pages.filter(p => p.group === galleryGroup.modelData.id)

                                N.SidebarItem {
                                    required property var modelData

                                    text: modelData.title
                                    value: modelData.id
                                    iconCode: modelData.icon
                                }
                            }
                        }
                    }

                    Text {
                        visible: !gallerySidebar.isIconRail && gallerySidebar.filtering && !gallerySidebar.hasFilterMatches
                        width: parent.width
                        topPadding: Theme.spacingMedium
                        horizontalAlignment: Text.AlignHCenter
                        text: qsTr("No matching components")
                        color: Theme.faintTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }
                }

                N.SidebarFooter {
                    showDivider: true
                    hideInIconRail: true

                    Column {
                        width: parent.width
                        spacing: 2

                        Text {
                            width: parent.width
                            text: Theme.isDark ? qsTr("Dark Palette") : qsTr("Light Palette")
                            color: Theme.mutedTextColor
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }

                        Text {
                            width: parent.width
                            text: qsTr("%1 components · %2").arg(root._pages.length).arg(root.sidebarEvent)
                            color: Theme.faintTextColor
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMicro
                            renderType: Text.QtRendering
                        }
                    }
                }
            }

            N.Divider {
                Layout.fillHeight: true
                orientation: N.Divider.Vertical
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: Theme.spacingXL
                spacing: Theme.spacingLarge

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingMedium

                    Column {
                        spacing: 2

                        Text {
                            text: root._pages[root._activeIndex].title
                            color: Theme.textColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeTitle
                            font.weight: Font.Medium
                            renderType: Text.QtRendering
                        }

                        Text {
                            text: Theme.isDark ? qsTr("Dark Palette") : qsTr("Light Palette")
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Row {
                        spacing: Theme.spacingXS

                        N.Button {
                            text: qsTr("System")
                            iconCode: Lucide.Monitor
                            size: N.Button.XS
                            variant: Theme.mode === Theme.System ? N.Button.Primary : N.Button.Secondary
                            onClicked: Theme.mode = Theme.System
                        }

                        N.Button {
                            text: qsTr("Dark")
                            iconCode: Lucide.Moon
                            size: N.Button.XS
                            variant: Theme.mode === Theme.Dark ? N.Button.Primary : N.Button.Secondary
                            onClicked: Theme.mode = Theme.Dark
                        }

                        N.Button {
                            text: qsTr("Light")
                            iconCode: Lucide.Sun
                            size: N.Button.XS
                            variant: Theme.mode === Theme.Light ? N.Button.Primary : N.Button.Secondary
                            onClicked: Theme.mode = Theme.Light
                        }

                        N.Button {
                            iconCode: Theme.isDark ? Lucide.Sun : Lucide.Moon
                            size: N.Button.XS
                            variant: N.Button.Ghost
                            Accessible.name: qsTr("Toggle theme mode")
                            onClicked: Theme.toggleMode()
                        }
                    }
                }

                Row {
                    spacing: Theme.spacingXS

                    Repeater {
                        model: Theme.availableAccents

                        N.Button {
                            required property string modelData

                            text: modelData
                            size: N.Button.XS
                            variant: !Theme.hasCustomAccent && Theme.accent === modelData
                                ? N.Button.Primary : N.Button.Secondary
                            onClicked: Theme.accent = modelData
                        }
                    }

                    N.Button {
                        text: qsTr("Custom")
                        iconCode: Lucide.Palette
                        size: N.Button.XS
                        variant: Theme.hasCustomAccent ? N.Button.Primary : N.Button.Secondary
                        onClicked: Theme.setCustomAccent("#e86a33")
                    }
                }

                Row {
                    spacing: Theme.spacingXS

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Style")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    Repeater {
                        model: Theme.availablePresets()

                        N.Button {
                            required property string modelData

                            text: modelData
                            size: N.Button.XS
                            variant: Theme.preset === modelData ? N.Button.Primary : N.Button.Secondary
                            onClicked: Theme.applyPreset(modelData)
                        }
                    }
                }

                N.Divider {
                    Layout.fillWidth: true
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Flickable {
                        id: pageFlick

                        objectName: "pageFlick"
                        anchors.fill: parent
                        clip: true
                        interactive: false
                        contentWidth: width
                        contentHeight: pageLoader.implicitHeight + Theme.spacingSmall
                        boundsBehavior: Flickable.StopAtBounds

                        N.SmoothWheelHandler {
                            id: pageWheel

                            flickable: pageFlick
                        }

                        Loader {
                            id: pageLoader

                            width: pageFlick.width - (pageRail.draggable ? 12 : 0)
                            source: root._pages[root._activeIndex].file

                            onLoaded: {
                                const fb = pageLoader.item as FeedbackDemo;
                                if (fb) {
                                    fb.toastPosition = Qt.binding(() => root.toastPosition);
                                    fb.toastStacked = Qt.binding(() => root.toastStacked);
                                    fb.toastPositionSelected.connect(pos => root.toastPosition = pos);
                                    fb.toastStackedToggled.connect(s => root.toastStacked = s);
                                    fb.toastExpandedRequested.connect(e => root.toastExpanded = e);
                                }
                            }
                        }
                    }

                    N.ScrollRail {
                        id: pageRail

                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        flickable: pageFlick
                        wheelHandler: pageWheel
                        autoHide: true
                    }
                }
            }
        }
        N.ToastHost {
            position: root.toastPosition
            stacked: root.toastStacked
            expanded: root.toastExpanded
        }

        // Hooks for automated screenshot verification of collapsed and filtered sidebar states
        Item {
            objectName: "sidebarCollapsedHook"
            visible: false

            function open() {
                gallerySidebar.collapse();
            }
        }

        Item {
            objectName: "sidebarFilterHook"
            visible: false

            function open() {
                root.sidebarFilter = "button";
            }
        }
    }
}
