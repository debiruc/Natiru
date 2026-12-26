pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Natiru.Core

/* Anchored interactive floating surface built on SurfacePlate with 4-side placement,
 * viewport auto-flipping, optional header/footer slots, and ScrollRail overflow handling */
Basic.Popup {
    id: root

    // Values match QQuickPopup::TransformOrigin so unqualified N.Popover.Bottom/Left/Right/Center never diverge from scoped lookups
    enum Placement {
        Top = 1,
        Left = 3,
        Right = 5,
        Bottom = 7
    }

    enum Align {
        Start = 0,
        End = 2,
        Center = 4
    }

    property Item anchorTarget: null
    property int placement: Popover.Bottom
    property int align: Popover.Start
    property int offset: 6
    property real preferredWidth: -1
    property real minWidth: 200
    property real maxWidth: 420
    property real maxHeight: 460
    property real contentPadding: 14
    property real sectionSpacing: 10
    property real radius: Theme.radiusCard
    property string title: ""
    property string description: ""
    property bool closable: false
    property bool showHeaderDivider: false
    property bool showFooterDivider: true
    property bool showHeaderExtra: true
    property bool closeOnOutsideClick: true
    property bool closeOnEscape: true
    property color fillColor: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor
    property color borderColor: Theme.hairline

    property alias headerExtra: headerExtraSlot.data
    property alias footer: footerSlot.data
    default property alias content: bodySlot.data

    readonly property bool popoverOpen: root._popoverOpen

    /* Slot measurements are reported upward by the default contentItem so subclasses may replace
     * contentItem: or background: without the root holding references into either */
    property real _headerExtraCount: 0
    property real _bodyCount: 0
    property real _footerCount: 0
    property real _headerRowWidth: 0
    property real _headerRowHeight: 0
    property real _bodySlotWidth: 0
    property real _bodySlotHeight: 0
    property real _footerSlotWidth: 0
    property real _footerSlotHeight: 0

    readonly property int _bottom: Popover.Bottom
    readonly property int _top: Popover.Top
    readonly property int _left: Popover.Left
    readonly property int _right: Popover.Right
    readonly property int _start: Popover.Start
    readonly property int _center: Popover.Center
    readonly property int _end: Popover.End

    property Item _declaredParent: null
    property Item _currentAnchor: null
    property Item _suppressAnchor: null
    property bool _suppressPending: false
    property double _lastHideMs: 0
    property bool _closingInternally: false
    property bool _positionedExplicitly: false
    property bool _popoverOpen: false
    property int _resolvedPlacement: Popover.Bottom
    property int _resolvedAlign: Popover.Start
    property real _baseX: 0
    property real _baseY: 0
    property real _slideX: 0
    property real _slideY: 0

    readonly property Item _defaultAnchor: root.anchorTarget ? root.anchorTarget : root._declaredParent
    readonly property Item _watchedAnchor: root._currentAnchor ? root._currentAnchor : root._defaultAnchor
    readonly property var _hostWindow: root._watchedAnchor ? root._watchedAnchor.Window.window : (root.parent ? root.parent.Window.window : null)
    readonly property bool _hasHeader: root.title.length > 0
        || root.description.length > 0
        || (root.showHeaderExtra && root._headerExtraCount > 0)
        || root.closable
    readonly property bool _hasBody: root._bodyCount > 0
    readonly property bool _hasFooter: root._footerCount > 0

    readonly property real _winW: root.parent ? root.parent.width : 1020
    readonly property real _winH: root.parent ? root.parent.height : 730
    readonly property real _measuredContentW: Math.max(
        root._hasHeader ? root._headerRowWidth : 0,
        root._hasBody ? root._bodySlotWidth : 0,
        root._hasFooter ? root._footerSlotWidth : 0,
        root._hasHeader || root._hasBody || root._hasFooter ? 0 : root.implicitContentWidth)
    readonly property real _targetWidth: Math.round(Math.min(
        Math.max(160, root._winW - 16),
        root.preferredWidth > 0
            ? root.preferredWidth
            : Math.max(root.minWidth, Math.min(root.maxWidth, root._measuredContentW + root.contentPadding * 2))))

    readonly property bool _showHeaderRule: root._hasHeader && root.showHeaderDivider && (root._hasBody || root._hasFooter)
    readonly property bool _showFooterRule: root._hasFooter && root.showFooterDivider && (root._hasHeader || root._hasBody)
    readonly property real _chromeH: root.contentPadding * 2
        + (root._hasHeader ? root._headerRowHeight : 0)
        + (root._showHeaderRule ? Theme.hairlineWidth + root.sectionSpacing : 0)
        + (root._hasHeader && (root._hasBody || root._hasFooter) ? root.sectionSpacing : 0)
        + (root._showFooterRule ? Theme.hairlineWidth + root.sectionSpacing : 0)
        + (root._hasFooter && root._hasBody ? root.sectionSpacing : 0)
        + (root._hasFooter ? root._footerSlotHeight : 0)
    readonly property real _maxTotalH: Math.min(root.maxHeight, Math.max(120, root._winH - 16))
    readonly property real _maxBodyH: Math.max(40, root._maxTotalH - root._chromeH)
    readonly property real _bodyViewportH: root._hasBody ? Math.min(root._bodySlotHeight, root._maxBodyH) : 0
    readonly property real _targetHeight: Math.round(Math.min(root._maxTotalH, Math.max(44,
        root._hasHeader || root._hasBody || root._hasFooter
            ? root._chromeH + root._bodyViewportH
            : Math.max(root._chromeH + root.implicitContentHeight, root.implicitContentHeight + root.contentPadding * 2))))

    function openAt(anchor, placementOverride, alignOverride) {
        if (!anchor)
            return;
        const side = placementOverride !== undefined ? placementOverride : root.placement;
        const al = alignOverride !== undefined ? alignOverride : root.align;
        if (!root._computePosition(anchor, side, al))
            return;
        root._currentAnchor = anchor;
        root._suppressAnchor = null;
        root._suppressPending = false;
        root._positionedExplicitly = true;
        root.open();
    }

    function toggleAt(anchor, placementOverride, alignOverride) {
        const target = anchor ? anchor : root._defaultAnchor;
        if (!target)
            return;
        if (root._popoverOpen) {
            if (root._currentAnchor === target) {
                root.dismiss();
                return;
            }
            root.openAt(target, placementOverride, alignOverride);
            return;
        }
        // CloseOnPressOutside dismisses the popup on mouse press before the trigger emits clicked on release
        if (root._suppressAnchor === target && root._isSuppressing(target)) {
            root._suppressAnchor = null;
            root._suppressPending = false;
            return;
        }
        root.openAt(target, placementOverride, alignOverride);
    }

    function _anchorPressed(anchor): var {
        if (anchor instanceof T.AbstractButton)
            return (anchor as T.AbstractButton).pressed;
        if (anchor instanceof MouseArea)
            return (anchor as MouseArea).pressed;
        return undefined;
    }

    function _isSuppressing(anchor): bool {
        // Pressable anchors suppress until their release; the window only covers press-less anchors
        if (root._anchorPressed(anchor) !== undefined)
            return true;
        return (Date.now() - root._lastHideMs) < 300;
    }

    function _settleSuppress() {
        if (!root._suppressPending)
            return;
        root._suppressPending = false;
        const anchor = root._suppressAnchor;
        if (!anchor)
            return;
        const pressed = root._anchorPressed(anchor);
        // Anchors without a pressed state rely on the time window in toggleAt
        if (pressed === undefined)
            return;
        if (!pressed)
            root._suppressAnchor = null;
    }

    function toggle() {
        root.toggleAt(root._defaultAnchor);
    }

    function dismiss() {
        root._closingInternally = true;
        root.close();
    }

    function reposition() {
        if (!root._popoverOpen || !root._currentAnchor)
            return;
        root._computePosition(root._currentAnchor, root._resolvedPlacement, root._resolvedAlign);
    }

    function _computePosition(anchor: Item, preferredSide: int, preferredAlign: int): bool {
        if (!anchor)
            return false;
        const win = anchor.Window.window;
        const overlay = Basic.Overlay.overlay;
        if (!win || !overlay)
            return false;

        root.parent = overlay;

        const w = root._targetWidth;
        const h = root._targetHeight;
        const pos = anchor.mapToItem(overlay, 0, 0);
        const gap = root.offset;
        const margin = 8;

        let side = preferredSide;
        const spaceBelow = win.height - (pos.y + anchor.height + gap + margin);
        const spaceAbove = pos.y - gap - margin;
        const spaceRight = win.width - (pos.x + anchor.width + gap + margin);
        const spaceLeft = pos.x - gap - margin;

        if (side === root._bottom && spaceBelow < h && spaceAbove > spaceBelow)
            side = root._top;
        else if (side === root._top && spaceAbove < h && spaceBelow > spaceAbove)
            side = root._bottom;
        else if (side === root._left && spaceLeft < w && spaceRight > spaceLeft)
            side = root._right;
        else if (side === root._right && spaceRight < w && spaceLeft > spaceRight)
            side = root._left;

        let tx = 0;
        let ty = 0;
        if (side === root._bottom || side === root._top) {
            if (preferredAlign === root._center)
                tx = pos.x + (anchor.width - w) * 0.5;
            else if (preferredAlign === root._end)
                tx = pos.x + anchor.width - w;
            else
                tx = pos.x;
            ty = side === root._top ? (pos.y - gap - h) : (pos.y + anchor.height + gap);
        } else {
            tx = side === root._left ? (pos.x - gap - w) : (pos.x + anchor.width + gap);
            if (preferredAlign === root._center)
                ty = pos.y + (anchor.height - h) * 0.5;
            else if (preferredAlign === root._end)
                ty = pos.y + anchor.height - h;
            else
                ty = pos.y;
        }

        root._resolvedPlacement = side;
        root._resolvedAlign = preferredAlign;
        root._baseX = Math.round(Math.max(margin, Math.min(Math.max(margin, win.width - w - margin), tx)));
        root._baseY = Math.round(Math.max(margin, Math.min(Math.max(margin, win.height - h - margin), ty)));
        return true;
    }

    x: root._baseX + root._slideX
    y: root._baseY + root._slideY
    width: root._targetWidth
    height: root._targetHeight
    padding: 0
    modal: false
    focus: true
    closePolicy: (root.closeOnEscape ? Basic.Popup.CloseOnEscape : Basic.Popup.NoAutoClose)
        | (root.closeOnOutsideClick ? Basic.Popup.CloseOnPressOutside : Basic.Popup.NoAutoClose)
    transformOrigin: {
        if (root._resolvedPlacement === root._top) {
            if (root._resolvedAlign === root._end)
                return Item.BottomRight;
            if (root._resolvedAlign === root._center)
                return Item.Bottom;
            return Item.BottomLeft;
        }
        if (root._resolvedPlacement === root._bottom) {
            if (root._resolvedAlign === root._end)
                return Item.TopRight;
            if (root._resolvedAlign === root._center)
                return Item.Top;
            return Item.TopLeft;
        }
        if (root._resolvedPlacement === root._left)
            return Item.Right;
        return Item.Left;
    }

    Component.onCompleted: {
        if (!root.anchorTarget && root.parent && root.parent !== Basic.Overlay.overlay)
            root._declaredParent = root.parent;
    }

    Component.onDestruction: {
        if (root.visible)
            root.close();
    }

    Connections {
        target: root._watchedAnchor
        ignoreUnknownSignals: true

        function onVisibleChanged() {
            if (root._popoverOpen && root._watchedAnchor && !root._watchedAnchor.visible)
                root.dismiss();
        }

        function onEnabledChanged() {
            if (root._popoverOpen && root._watchedAnchor && !root._watchedAnchor.enabled)
                root.dismiss();
        }
    }

    Connections {
        target: root._hostWindow
        ignoreUnknownSignals: true

        function onActiveChanged() {
            if (root._popoverOpen && root._hostWindow && !root._hostWindow.active)
                root.dismiss();
        }

        function onClosing() {
            if (root._popoverOpen)
                root.dismiss();
        }
    }

    on_TargetHeightChanged: {
        if (root._popoverOpen && root._currentAnchor)
            root._computePosition(root._currentAnchor, root._resolvedPlacement, root._resolvedAlign);
    }

    on_TargetWidthChanged: {
        if (root._popoverOpen && root._currentAnchor)
            root._computePosition(root._currentAnchor, root._resolvedPlacement, root._resolvedAlign);
    }

    onAboutToShow: {
        root._popoverOpen = true;
        if (!root._positionedExplicitly && root._defaultAnchor) {
            if (root._computePosition(root._defaultAnchor, root.placement, root.align))
                root._currentAnchor = root._defaultAnchor;
        }
    }


    onAboutToHide: {
        root._popoverOpen = false;
        if (root._closingInternally) {
            root._closingInternally = false;
            root._suppressAnchor = null;
            root._suppressPending = false;
            return;
        }
        const anchor = root._currentAnchor;
        if (anchor) {
            root._suppressAnchor = anchor;
            root._suppressPending = true;
            root._lastHideMs = Date.now();
            Qt.callLater(root._settleSuppress);
        }
    }

    onClosed: {
        root._popoverOpen = false;
        root._positionedExplicitly = false;
        root._slideX = 0;
        root._slideY = 0;
    }

    Connections {
        target: root._suppressAnchor
        ignoreUnknownSignals: true

        function onPressedChanged() {
            const anchor = root._suppressAnchor;
            if (!anchor || root._anchorPressed(anchor) !== false)
                return;
            // Defer past the trigger's clicked handler so a real click consumes the suppression first
            Qt.callLater(() => {
                if (root._suppressAnchor === anchor && root._anchorPressed(anchor) === false)
                    root._suppressAnchor = null;
            });
        }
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
                from: 0.95
                to: 1.0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideX"
                from: root._resolvedPlacement === root._left ? 6 : (root._resolvedPlacement === root._right ? -6 : 0)
                to: 0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideY"
                from: root._resolvedPlacement === root._top ? 6 : (root._resolvedPlacement === root._bottom ? -6 : 0)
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
                to: 0.97
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideX"
                to: root._resolvedPlacement === root._left ? 4 : (root._resolvedPlacement === root._right ? -4 : 0)
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideY"
                to: root._resolvedPlacement === root._top ? 4 : (root._resolvedPlacement === root._bottom ? -4 : 0)
                duration: Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
        }
    }

    background: Item {
        ShadowFrame {
            anchors.fill: parent
            radius: root.radius
            elevation: 2
        }

        SurfacePlate {
            id: popPlate

            anchors.fill: parent
            fillColor: root.fillColor
            borderColor: root.borderColor
            radius: root.radius
            topSheen: Theme.isDark
        }
    }

    contentItem: Item {
        id: popoverBody

        implicitWidth: popCol.implicitWidth
        implicitHeight: popCol.implicitHeight

        Binding { target: root; property: "_headerRowWidth"; value: headerRow.implicitWidth }
        Binding { target: root; property: "_headerRowHeight"; value: headerRow.implicitHeight }
        Binding { target: root; property: "_bodySlotWidth"; value: bodySlot.implicitWidth }
        Binding { target: root; property: "_bodySlotHeight"; value: bodySlot.implicitHeight }
        Binding { target: root; property: "_footerSlotWidth"; value: footerSlot.implicitWidth }
        Binding { target: root; property: "_footerSlotHeight"; value: footerSlot.implicitHeight }
        Binding { target: root; property: "_headerExtraCount"; value: headerExtraSlot.children.length }
        Binding { target: root; property: "_bodyCount"; value: bodySlot.children.length }
        Binding { target: root; property: "_footerCount"; value: footerSlot.children.length }

        Connections {
            target: root

            function onAboutToShow() {
                bodyFlick.contentY = 0;
            }
        }

        ColumnLayout {
            id: popCol

            anchors.fill: parent
            anchors.margins: root.contentPadding
            spacing: root.sectionSpacing

            RowLayout {
                id: headerRow

                Layout.fillWidth: true
                visible: root._hasHeader
                spacing: Theme.spacingSmall

                Column {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    visible: root.title.length > 0 || root.description.length > 0

                    Text {
                        width: parent.width
                        visible: root.title.length > 0
                        text: root.title
                        color: Theme.textColor
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeBase
                        font.weight: Font.Medium
                        renderType: Text.QtRendering
                    }

                    Text {
                        width: parent.width
                        visible: root.description.length > 0
                        text: root.description
                        color: Theme.mutedTextColor
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }
                }

                RowLayout {
                    id: headerExtraSlot

                    Layout.alignment: Qt.AlignTop
                    Layout.minimumHeight: root.closable ? 24 : 0
                    spacing: Theme.spacingXS
                    visible: root.showHeaderExtra && children.length > 0
                }

                Basic.AbstractButton {
                    id: closeBtn

                    visible: root.closable
                    enabled: root.closable
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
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
                        root.dismiss();
                        event.accepted = true;
                    }
                    Keys.onEnterPressed: event => {
                        if (!closeBtn.enabled)
                            return;
                        root.dismiss();
                        event.accepted = true;
                    }
                    onClicked: root.dismiss()

                    background: Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        radius: Theme.radiusSmall
                        color: closeBtn.hovered || closeBtn.pressed ? Theme.fillHover : "transparent"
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
                        size: 11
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
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: root._bodyViewportH
                visible: root._hasBody

                Flickable {
                    id: bodyFlick

                    anchors.fill: parent
                    clip: true
                    interactive: false
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: bodySlot.width
                    contentHeight: bodySlot.implicitHeight

                    SmoothWheelHandler {
                        id: bodyWheel

                        flickable: bodyFlick
                        chainToParent: false
                    }

                    ColumnLayout {
                        id: bodySlot

                        width: bodyFlick.width - (bodyRail.draggable ? 12 : 0)
                        spacing: Theme.spacingSmall
                    }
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
