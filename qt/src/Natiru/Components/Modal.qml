pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

/* Centered modal dialog shell built on SurfacePlate with dimmed scrim,
 * pinned header/footer slots, and automatic ScrollRail body overflow */
Basic.Popup {
    id: root

    enum Size {
        SM,
        MD,
        LG,
        XL
    }

    property int size: Modal.MD
    property real customWidth: -1
    property real maxHeightRatio: 0.85
    property string title: ""
    property string description: ""
    property int titleFontSize: Theme.fontSizeTitle - 1
    property int titleFontWeight: Font.Medium
    property int descriptionFontSize: Theme.fontSizeSmall
    property real radius: Theme.radiusGlass
    property real contentPadding: Theme.spacingLarge
    property real sectionSpacing: Theme.spacingMedium
    property real enterScale: 0.95
    property real enterOffsetY: 0
    property bool closable: true
    property bool closeOnScrimClick: true
    property bool closeOnEscape: true
    property bool scrollable: true
    property bool showHeaderDivider: false
    property bool showFooterDivider: true
    property bool showHeaderLeading: true
    property bool showHeaderExtra: true
    property int headerAlignment: root.description.length > 0 ? Qt.AlignTop : Qt.AlignVCenter
    property color fillColor: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor
    property color borderColor: Theme.hairline

    property alias headerLeading: headerLeadingSlot.data
    property alias headerExtra: headerExtraSlot.data
    property alias footer: footerSlot.data
    default property alias content: bodySlot.data

    readonly property bool modalOpen: root._modalOpen

    property bool _modalOpen: false
    property real _enterSlideY: 0

    /* Slot measurements are reported upward by the default contentItem so subclasses may replace
     * contentItem: or background: without the root holding references into either */
    property real _headerLeadingCount: 0
    property real _headerExtraCount: 0
    property real _bodyCount: 0
    property real _footerCount: 0
    property real _headerRowHeight: 0
    property real _bodySlotHeight: 0
    property real _footerSlotHeight: 0

    readonly property bool _hasHeader: root.title.length > 0
        || root.description.length > 0
        || (root.showHeaderLeading && root._headerLeadingCount > 0)
        || (root.showHeaderExtra && root._headerExtraCount > 0)
        || root.closable
    readonly property bool _hasBody: root._bodyCount > 0
    readonly property bool _hasFooter: root._footerCount > 0

    readonly property real _presetWidth: root.size === Modal.XL ? 760
        : (root.size === Modal.LG ? 620
           : (root.size === Modal.SM ? 380 : 480))
    readonly property real _winW: root.parent ? root.parent.width : 1020
    readonly property real _winH: root.parent ? root.parent.height : 730
    readonly property real _maxTotalH: Math.max(160, Math.round(root._winH * root.maxHeightRatio))
    readonly property bool _showHeaderRule: root._hasHeader && root.showHeaderDivider && (root._hasBody || root._hasFooter)
    readonly property bool _showFooterRule: root._hasFooter && root.showFooterDivider && (root._hasHeader || root._hasBody)

    readonly property real _vPad: root.topPadding + root.bottomPadding
    readonly property real _chromeH: root._vPad
        + (root._hasHeader ? root._headerRowHeight : 0)
        + (root._showHeaderRule ? Theme.hairlineWidth + root.sectionSpacing : 0)
        + (root._hasHeader && (root._hasBody || root._hasFooter) ? root.sectionSpacing : 0)
        + (root._showFooterRule ? Theme.hairlineWidth + root.sectionSpacing : 0)
        + (root._hasFooter && root._hasBody ? root.sectionSpacing : 0)
        + (root._hasFooter ? root._footerSlotHeight : 0)
    readonly property real _maxBodyH: Math.max(48, root._maxTotalH - root._chromeH)
    readonly property real _bodyViewportH: {
        if (!root._hasBody)
            return 0;
        if (!root.scrollable && root._bodySlotHeight <= 0)
            return root._maxBodyH;
        return Math.min(root._bodySlotHeight, root._maxBodyH);
    }

    parent: Basic.Overlay.overlay
    anchors.centerIn: parent
    width: Math.round(Math.min(root.customWidth > 0 ? root.customWidth : root._presetWidth, Math.max(260, root._winW - 32)))
    height: Math.round(Math.min(root._maxTotalH,
        root._chromeH + root._bodyViewportH > root._vPad
            ? root._chromeH + root._bodyViewportH
            : Math.max(root._vPad, root.implicitContentHeight + root._vPad)))
    padding: root.contentPadding
    topPadding: root.contentPadding
    bottomPadding: root.contentPadding
    leftPadding: root.contentPadding
    rightPadding: root.contentPadding
    modal: true
    dim: true
    focus: true
    transformOrigin: Item.Center
    closePolicy: (root.closeOnEscape ? Basic.Popup.CloseOnEscape : Basic.Popup.NoAutoClose)
        | (root.closeOnScrimClick ? Basic.Popup.CloseOnPressOutside : Basic.Popup.NoAutoClose)

    onAboutToShow: root._modalOpen = true
    onAboutToHide: root._modalOpen = false
    onClosed: {
        root._modalOpen = false;
        root._enterSlideY = 0;
    }

    Basic.Overlay.modal: Rectangle {
        color: Theme.scrimColor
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
                from: root.enterScale
                to: 1.0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_enterSlideY"
                from: root.enterOffsetY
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
                to: Math.min(1.0, root.enterScale + 0.01)
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_enterSlideY"
                to: root.enterOffsetY
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
        }
    }

    background: Item {
        transform: Translate {
            y: root._enterSlideY
        }

        ShadowFrame {
            anchors.fill: parent
            radius: root.radius
            elevation: 2
        }

        SurfacePlate {
            id: modalPlate

            anchors.fill: parent
            fillColor: root.fillColor
            borderColor: root.borderColor
            radius: root.radius
            topSheen: Theme.isDark
        }
    }

    contentItem: Item {
        id: modalBody

        implicitHeight: modalCol.implicitHeight
        transform: Translate {
            y: root._enterSlideY
        }

        Binding { target: root; property: "_headerRowHeight"; value: headerRow.implicitHeight }
        Binding { target: root; property: "_bodySlotHeight"; value: bodySlot.implicitHeight }
        Binding { target: root; property: "_footerSlotHeight"; value: footerSlot.implicitHeight }
        Binding { target: root; property: "_headerLeadingCount"; value: headerLeadingSlot.children.length }
        Binding { target: root; property: "_headerExtraCount"; value: headerExtraSlot.children.length }
        Binding { target: root; property: "_bodyCount"; value: bodySlot.children.length }
        Binding { target: root; property: "_footerCount"; value: footerSlot.children.length }

        Connections {
            target: root

            function onAboutToShow() {
                bodyWheel.scrollTo(0, false);
            }
        }

        ColumnLayout {
            id: modalCol

            anchors.fill: parent
            spacing: root.sectionSpacing

            RowLayout {
                id: headerRow

                Layout.fillWidth: true
                visible: root._hasHeader
                spacing: Theme.spacingMedium

                Row {
                    id: headerLeadingSlot

                    Layout.alignment: root.headerAlignment
                    spacing: Theme.spacingSmall
                    visible: root.showHeaderLeading && children.length > 0
                }

                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4
                    visible: root.title.length > 0 || root.description.length > 0

                    Text {
                        width: parent.width
                        visible: root.title.length > 0
                        text: root.title
                        color: Theme.textColor
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: root.titleFontSize
                        font.weight: root.titleFontWeight
                        renderType: Text.QtRendering
                    }

                    Text {
                        width: parent.width
                        visible: root.description.length > 0
                        text: root.description
                        color: Theme.mutedTextColor
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: root.descriptionFontSize
                        renderType: Text.QtRendering
                    }
                }

                Row {
                    id: headerExtraSlot

                    Layout.alignment: root.headerAlignment
                    spacing: Theme.spacingSmall
                    visible: root.showHeaderExtra && children.length > 0
                }

                Basic.AbstractButton {
                    id: closeBtn

                    visible: root.closable
                    enabled: root.closable
                    Layout.alignment: root.headerAlignment
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    padding: 0
                    leftInset: 0
                    rightInset: 0
                    topInset: 0
                    bottomInset: 0
                    activeFocusOnTab: root.closable
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Close")

                    Keys.onReturnPressed: event => {
                        if (!closeBtn.enabled)
                            return;
                        root.close();
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: event => {
                        if (!closeBtn.enabled)
                            return;
                        root.close();
                        event.accepted = true;
                    }
                    onClicked: root.close()

                    background: Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        radius: Theme.radiusSmall
                        color: closeBtn.hovered || closeBtn.pressed ? Theme.fillHover : Theme.withAlpha(Theme.fillHover, 0)
                        border.width: closeBtn.visualFocus ? 2 : 0
                        border.color: Theme.accentBorderColor

                        Behavior on color {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    contentItem: MicroGlyph {
                        kind: MicroGlyph.Close
                        size: 12
                        color: closeBtn.hovered ? Theme.textColor : Theme.mutedTextColor
                        anchors.centerIn: parent
                    }
                }
            }

            Divider {
                Layout.fillWidth: true
                visible: root._showHeaderRule
            }

            Item {
                id: bodyViewport

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: root._bodyViewportH
                visible: root._hasBody
                clip: true

                Flickable {
                    id: bodyFlick

                    anchors.fill: parent
                    visible: root.scrollable
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: bodySlot.width
                    contentHeight: root.scrollable ? bodySlot.implicitHeight : 0

                    SmoothWheelHandler {
                        id: bodyWheel

                        flickable: bodyFlick
                        chainToParent: false
                    }
                }

                ColumnLayout {
                    id: bodySlot

                    parent: root.scrollable ? bodyFlick.contentItem : bodyViewport
                    width: bodyViewport.width - (bodyRail.draggable ? 12 : 0)
                    height: root.scrollable ? implicitHeight : bodyViewport.height
                    spacing: root.sectionSpacing
                }

                ScrollRail {
                    id: bodyRail

                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    flickable: bodyFlick
                    wheelHandler: bodyWheel
                    idleOpacity: 0.55
                }
            }

            Divider {
                Layout.fillWidth: true
                visible: root._showFooterRule
            }

            RowLayout {
                id: footerSlot

                Layout.fillWidth: true
                visible: root._hasFooter
                spacing: Theme.spacingSmall
            }
        }
    }
}
