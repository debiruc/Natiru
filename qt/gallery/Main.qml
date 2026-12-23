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

    readonly property var _pages: [
        { id: "attachment", title: qsTr("Attachment"), icon: Lucide.Paperclip, file: "AttachmentDemo.qml" },
        { id: "button", title: qsTr("Button"), icon: Lucide.MousePointerClick, file: "ButtonDemo.qml" },
        { id: "buttongroup", title: qsTr("ButtonGroup"), icon: Lucide.Group, file: "ButtonGroupDemo.qml" },
        { id: "input", title: qsTr("Input"), icon: Lucide.TextCursorInput, file: "InputDemo.qml" },
        { id: "textarea", title: qsTr("TextArea"), icon: Lucide.FileText, file: "TextAreaDemo.qml" },
        { id: "select", title: qsTr("Select & Label"), icon: Lucide.ChevronsUpDown, file: "SelectDemo.qml" },
        { id: "popcombo", title: qsTr("Popover & Combo"), icon: Lucide.Search, file: "PopoverComboboxDemo.qml" },
        { id: "selection", title: qsTr("Checkbox & Radio"), icon: Lucide.CheckSquare, file: "SelectionDemo.qml" },
        { id: "sliderdate", title: qsTr("Slider & Date"), icon: Lucide.CalendarRange, file: "SliderDateDemo.qml" },
        { id: "tabs", title: qsTr("Tabs"), icon: Lucide.PanelTop, file: "TabsDemo.qml" },
        { id: "accordion", title: qsTr("Accordion"), icon: Lucide.ListCollapse, file: "AccordionDemo.qml" },
        { id: "cardbadge", title: qsTr("Card & Badge"), icon: Lucide.CreditCard, file: "CardBadgeDemo.qml" },
        { id: "data", title: qsTr("Data & Identity"), icon: Lucide.Table, file: "DataDemo.qml" },
        { id: "pagination", title: qsTr("Pagination"), icon: Lucide.ListOrdered, file: "PaginationDemo.qml" },
        { id: "overlays", title: qsTr("Overlays"), icon: Lucide.Layers, file: "OverlaysDemo.qml" },
        { id: "feedback", title: qsTr("Feedback"), icon: Lucide.Bell, file: "FeedbackDemo.qml" },
        { id: "scroll", title: qsTr("Scroll"), icon: Lucide.GalleryVertical, file: "ScrollDemo.qml" },
        { id: "toggle", title: qsTr("Toggle"), icon: Lucide.ToggleRight, file: "ToggleDemo.qml" }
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

            Rectangle {
                Layout.preferredWidth: 184
                Layout.fillHeight: true
                color: Theme.surfaceColor

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationNormal
                        easing.type: Easing.OutCubic
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingMedium
                    spacing: Theme.spacingSmall

                    Column {
                        Layout.fillWidth: true
                        Layout.leftMargin: Theme.spacingXS
                        Layout.topMargin: Theme.spacingXS
                        Layout.bottomMargin: Theme.spacingSmall
                        spacing: 2

                        Text {
                            text: qsTr("Natiru")
                            color: Theme.textColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeTitle
                            font.weight: Font.Medium
                        }

                        Text {
                            text: qsTr("Qt Quick Gallery")
                            color: Theme.faintTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMicro
                        }
                    }

                    N.Divider {
                        Layout.fillWidth: true
                    }

                    Text {
                        Layout.leftMargin: Theme.spacingXS
                        Layout.topMargin: Theme.spacingXS
                        text: qsTr("COMPONENTS")
                        color: Theme.faintTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMicro
                        font.weight: Font.Medium
                    }

                    N.TabBar {
                        Layout.fillWidth: true
                        orientation: Qt.Vertical
                        variant: N.TabBar.Ghost
                        size: N.TabBar.SM
                        currentValue: root.activePage
                        onActivated: value => root.activePage = String(value)

                        Repeater {
                            model: root._pages

                            N.Tab {
                                required property var modelData

                                value: modelData.id
                                text: modelData.title
                                iconCode: modelData.icon
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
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
                        }

                        Text {
                            text: Theme.isDark ? qsTr("Dark Palette") : qsTr("Light Palette")
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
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
    }
}
