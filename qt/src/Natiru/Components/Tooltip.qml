pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Templates as T
import Natiru.Core

// Hover tooltip attached to parent or explicit target with viewport flip and optional shortcut hint
Basic.Popup {
    id: root

    // Values match QQuickPopup::TransformOrigin so unqualified N.Tooltip.Bottom/Left/Right never diverge from scoped lookups
    enum Placement {
        Top = 1,
        Left = 3,
        Right = 5,
        Bottom = 7
    }

    property string text: ""
    property string shortcut: ""
    property Item target: null
    property int placement: Tooltip.Top
    property int delay: 420
    property int offset: 7
    property real maxWidth: 260

    component TipContent: Item {
        required property TextMetrics tipMetricsRef
        required property Text tipTextRef
        required property Item kbdChipRef
    }

    readonly property TipContent _content: contentLoader.status === Loader.Ready ? contentLoader.item as TipContent : null
    readonly property Text _tipText: root._content ? root._content.tipTextRef : null
    readonly property TextMetrics _tipMetrics: root._content ? root._content.tipMetricsRef : null
    readonly property Item _kbdChip: root._content ? root._content.kbdChipRef : null
    readonly property real _textW: root.text.length > 0 && root._tipText && root._tipMetrics
        ? Math.ceil(Math.min(root._tipText.contentWidth > 0 ? root._tipText.contentWidth : root._tipMetrics.advanceWidth, root.maxWidth))
        : 0
    readonly property real _kbdW: root.shortcut.length > 0 && root._kbdChip ? root._kbdChip.implicitWidth : 0
    readonly property real _contentW: root._textW + (root._textW > 0 && root._kbdW > 0 ? 8 : 0) + root._kbdW
    readonly property real _contentH: Math.max(
        root.text.length > 0 && root._tipText && root._tipMetrics
            ? Math.ceil(root._tipText.contentHeight > 0 ? root._tipText.contentHeight : root._tipMetrics.height) : 0,
        root._kbdW > 0 && root._kbdChip ? root._kbdChip.implicitHeight : 0)

    readonly property int _top: Tooltip.Top
    readonly property int _bottom: Tooltip.Bottom
    readonly property int _left: Tooltip.Left
    readonly property int _right: Tooltip.Right
    readonly property bool _hasContent: root.text.length > 0 || root.shortcut.length > 0
    // Guard against callers binding `target: parent`, which re-evaluates to Overlay.overlay once reparented
    readonly property Item _anchor: (root.target && root.target !== Basic.Overlay.overlay) ? root.target : root._declaredParent

    property Item _declaredParent: null
    property HoverHandler _hoverHandler: null
    property int _resolvedPlacement: Tooltip.Top
    property real _slideX: 0
    property real _slideY: 0
    property real _baseX: 0
    property real _baseY: 0

    property bool _positioned: false
    property bool _pointerHovered: false
    property bool _anchorFocused: false
    property bool _pointerPressed: false
    property bool _instantHide: false

    function showNow() {
        if (!root.enabled || !root._hasContent)
            return;
        delayTimer.stop();
        root._positionAndOpen();
    }

    function hideNow() {
        delayTimer.stop();
        if (root.visible) {
            root._instantHide = true;
            root.close();
        }
    }

    function _hideAnimated() {
        delayTimer.stop();
        root._instantHide = false;
        if (root.visible)
            root.close();
    }

    function _isKeyboardFocused(): bool {
        const anchor = root._anchor;
        if (!anchor || !anchor.activeFocus)
            return false;
        const ctrl = anchor as T.Control;
        if (ctrl)
            return ctrl.visualFocus;
        return !root._pointerPressed;
    }

    function _updateFocusState() {
        root._anchorFocused = root._isKeyboardFocused();
        if (root.enabled && root._hasContent)
            root._syncShow();
        else
            root.hideNow();
    }

    function _detachHover() {
        if (root._hoverHandler) {
            root._hoverHandler.destroy();
            root._hoverHandler = null;
        }
        root._pointerHovered = false;
        root._anchorFocused = false;
    }

    function _attachHover() {
        root._detachHover();
        const anchor = root._anchor;
        if (!anchor)
            return;
        root._hoverHandler = hoverComp.createObject(anchor);
        root._anchorFocused = root._isKeyboardFocused();
    }

    function _syncShow() {
        if (root._pointerHovered || root._anchorFocused) {
            if (root.delay <= 0)
                root._positionAndOpen();
            else
                delayTimer.restart();
        } else {
            root._hideAnimated();
        }
    }

    function _computePosition(): bool {
        const anchor = root._anchor;
        if (!anchor || !anchor.visible)
            return false;
        const win = anchor.Window.window;
        if (!win)
            return false;
        const overlay = Basic.Overlay.overlay;
        if (!overlay)
            return false;

        root.parent = overlay;

        const w = Math.max(24, root._contentW + 18);
        const h = Math.max(24, root._contentH + 10);
        const pos = anchor.mapToItem(overlay, 0, 0);
        const gap = root.offset;
        const margin = 8;

        let side = root.placement;
        if (side === root._top && pos.y - gap - h < margin && pos.y + anchor.height + gap + h <= win.height - margin)
            side = root._bottom;
        else if (side === root._bottom && pos.y + anchor.height + gap + h > win.height - margin && pos.y - gap - h >= margin)
            side = root._top;
        else if (side === root._left && pos.x - gap - w < margin && pos.x + anchor.width + gap + w <= win.width - margin)
            side = root._right;
        else if (side === root._right && pos.x + anchor.width + gap + w > win.width - margin && pos.x - gap - w >= margin)
            side = root._left;

        root._resolvedPlacement = side;

        let tx = 0;
        let ty = 0;
        if (side === root._top) {
            tx = pos.x + (anchor.width - w) * 0.5;
            ty = pos.y - gap - h;
        } else if (side === root._bottom) {
            tx = pos.x + (anchor.width - w) * 0.5;
            ty = pos.y + anchor.height + gap;
        } else if (side === root._left) {
            tx = pos.x - gap - w;
            ty = pos.y + (anchor.height - h) * 0.5;
        } else {
            tx = pos.x + anchor.width + gap;
            ty = pos.y + (anchor.height - h) * 0.5;
        }

        root._baseX = Math.round(Math.max(margin, Math.min(win.width - w - margin, tx)));
        root._baseY = Math.round(Math.max(margin, Math.min(win.height - h - margin, ty)));
        return true;
    }

    property bool _preparing: false

    function _positionAndOpen() {
        if (!root.enabled || !root._hasContent)
            return;
        root._preparing = true;
        try {
            if (!root._computePosition())
                return;
            root._positioned = true;
            root.open();
        } finally {
            root._preparing = false;
        }
    }

    x: root._baseX + root._slideX
    y: root._baseY + root._slideY
    padding: 0
    leftInset: 0
    rightInset: 0
    topInset: 0
    bottomInset: 0
    modal: false
    focus: false
    closePolicy: Basic.Popup.CloseOnEscape
    transformOrigin: {
        if (root._resolvedPlacement === root._top)
            return Item.Bottom;
        if (root._resolvedPlacement === root._bottom)
            return Item.Top;
        if (root._resolvedPlacement === root._left)
            return Item.Right;
        return Item.Left;
    }

    Component.onCompleted: {
        if (root.parent && root.parent !== Basic.Overlay.overlay)
            root._declaredParent = root.parent;
        root._attachHover();
    }

    Component.onDestruction: {
        delayTimer.stop();
        root._detachHover();
    }

    onTargetChanged: {
        if (root.target === Basic.Overlay.overlay)
            return;
        root._attachHover();
    }
    onEnabledChanged: {
        if (!root.enabled)
            root.hideNow();
    }
    onAboutToShow: {
        if (!root._positioned) {
            root._preparing = true;
            root._computePosition();
            root._preparing = false;
        }
    }
    onClosed: {
        root._instantHide = false;
        root._positioned = false;
        root._slideX = 0;
        root._slideY = 0;
    }

    Timer {
        id: delayTimer

        interval: Math.max(0, root.delay)
        onTriggered: {
            if (root._pointerHovered || root._anchorFocused)
                root._positionAndOpen();
        }
    }

    Connections {
        target: root._anchor as T.Control

        function onVisualFocusChanged() {
            root._updateFocusState();
        }
    }

    Connections {
        target: root._anchor

        function onActiveFocusChanged() {
            root._updateFocusState();
        }
        function onVisibleChanged() {
            if (!root._anchor || !root._anchor.visible)
                root.hideNow();
        }
        function onXChanged() {
            if (root.visible || delayTimer.running)
                root.hideNow();
        }
        function onYChanged() {
            if (root.visible || delayTimer.running)
                root.hideNow();
        }
    }

    Component {
        id: hoverComp

        HoverHandler {
            enabled: root.enabled && root._hasContent
            acceptedDevices: PointerDevice.Mouse | PointerDevice.Stylus

            onHoveredChanged: {
                root._pointerHovered = hovered && point.pressedButtons === Qt.NoButton;
                root._syncShow();
            }

            onPointChanged: {
                const pressed = point.pressedButtons !== Qt.NoButton;
                root._pointerPressed = pressed;
                if (pressed) {
                    root._pointerHovered = false;
                    root._anchorFocused = false;
                    root.hideNow();
                }
            }

            onEnabledChanged: {
                if (!enabled)
                    root._pointerPressed = false;
            }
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
                from: 0.94
                to: 1.0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideX"
                from: root._resolvedPlacement === root._left ? 4 : (root._resolvedPlacement === root._right ? -4 : 0)
                to: 0
                duration: Theme.durationPopupIn
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root
                property: "_slideY"
                from: root._resolvedPlacement === root._top ? 4 : (root._resolvedPlacement === root._bottom ? -4 : 0)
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
                duration: root._instantHide ? 0 : Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                to: 0.96
                duration: root._instantHide ? 0 : Theme.durationPopupOut
                easing.type: Easing.OutCubic
            }
        }
    }

    background: Item {
        Loader {
            id: backgroundLoader

            anchors.fill: parent
            active: root.visible || root._preparing
            sourceComponent: backgroundComponent
        }
    }

    contentItem: Item {
        implicitWidth: root._content ? root._content.implicitWidth : 0
        implicitHeight: root._content ? root._content.implicitHeight : 0

        Loader {
            id: contentLoader

            anchors.fill: parent
            active: root.visible || root._preparing
            sourceComponent: contentComponent
        }
    }

    Component {
        id: backgroundComponent

        Item {
            ShadowFrame {
                anchors.fill: parent
                radius: Theme.radiusSmall
            }

            SurfacePlate {
                id: tipPlate

                anchors.fill: parent
                fillColor: Theme.isDark
                    ? Theme.mix(Theme.elevatedColor, Theme.textColor, 0.045)
                    : Theme.inverseSurfaceColor
                borderColor: Theme.isDark
                    ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.17)
                    : Theme.inverseBorderColor
                radius: Theme.radiusSmall
                topSheen: Theme.isDark
            }
        }
    }

    Component {
        id: contentComponent

        TipContent {
            tipMetricsRef: tipMetrics
            tipTextRef: tipText
            kbdChipRef: kbdChip

            implicitWidth: Math.max(24, root._contentW + 18)
            implicitHeight: Math.max(24, root._contentH + 10)

            TextMetrics {
                id: tipMetrics

                font: tipText.font
                text: root.text
            }

            // Wrapped text sits at fixed maxWidth for layout while the popup hugs its actual contentWidth
            Text {
                id: tipText

                x: 9
                anchors.verticalCenter: parent.verticalCenter
                text: root.text
                visible: root.text.length > 0
                width: Math.ceil(Math.min(tipMetrics.advanceWidth, root.maxWidth))
                wrapMode: Text.Wrap
                color: Theme.isDark ? Theme.textColor : Theme.inverseTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                renderType: Text.QtRendering
            }

            Rectangle {
                id: kbdChip

                x: 9 + root._textW + (root._textW > 0 ? 8 : 0)
                anchors.verticalCenter: parent.verticalCenter
                visible: root.shortcut.length > 0
                implicitHeight: kbdKeys.implicitHeight + 4
                implicitWidth: kbdKeys.implicitWidth + 8
                antialiasing: true
                radius: 4
                color: Theme.withAlpha(Theme.inverseTextColor, 0.11)
                border.width: Theme.hairlineWidth
                border.color: Theme.withAlpha(Theme.inverseTextColor, 0.12)

                Kbd {
                    id: kbdKeys

                    anchors.centerIn: parent
                    size: Kbd.SM
                    text: root.shortcut
                    fillColor: "transparent"
                    textColor: Theme.withAlpha(Theme.inverseTextColor, 0.78)
                }
            }
        }
    }
}
