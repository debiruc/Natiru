pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

FocusScope {
    id: root

    enum Variant {
        Filled,
        Outline,
        Ghost
    }

    enum Size {
        SM,
        MD,
        LG
    }

    enum Resize {
        ResizeNone,
        ResizeVertical,
        ResizeBoth
    }

    property int variant: TextArea.Filled
    property int size: TextArea.MD
    property alias text: editor.text
    property string placeholderText: ""
    property bool invalid: false
    property bool readOnly: false
    property bool mono: false
    property real radius: -1
    property int resize: TextArea.ResizeVertical
    property bool autoResize: false
    property int minRows: 3
    property int maxRows: 8
    property real minHeight: -1
    property real maxHeight: -1
    property real minWidth: 160
    property real maxWidth: -1
    property int maximumLength: -1
    property bool showCount: false
    property bool clearable: false
    property alias wrapMode: editor.wrapMode
    property bool tabChangesFocus: true
    property bool selectAllOnFocus: false
    property alias cursorPosition: editor.cursorPosition

    readonly property bool editing: editor.activeFocus
    readonly property int length: editor.text.length
    readonly property int lineCount: editor.lineCount
    readonly property bool resizing: gripArea.pressed

    property real _manualHeight: -1
    property real _manualWidth: -1
    property bool _clampingText: false
    property bool _dirtySinceFocus: false
    property string _lastText: ""

    signal textEdited(string text)
    signal editingFinished()
    signal cleared()

    function focusInput() {
        editor.forceActiveFocus();
    }

    function selectAll() {
        editor.selectAll();
    }

    function clear() {
        editor.text = "";
        root._lastText = "";
        root._dirtySinceFocus = true;
        vWheel.stop();
        hWheel.stop();
        flick.contentY = 0;
        flick.contentX = 0;
        root.cleared();
        editor.forceActiveFocus();
    }

    function append(value: string) {
        editor.append(value);
    }

    function insert(position: int, value: string) {
        editor.insert(position, value);
    }

    function resetSize() {
        root._manualHeight = -1;
        root._manualWidth = -1;
    }

    function _ensureCursorVisible() {
        if (!editor.activeFocus || flick.height <= 0)
            return;
        const rect = editor.cursorRectangle;
        const padY = 4;
        const maxY = Math.max(0, flick.contentHeight - flick.height);
        if (rect.y < flick.contentY + padY) {
            vWheel.stop();
            flick.contentY = Math.max(0, rect.y - padY);
        } else if (rect.y + rect.height > flick.contentY + flick.height - padY) {
            vWheel.stop();
            flick.contentY = Math.min(maxY, rect.y + rect.height - flick.height + padY);
        }
        if (root._horizontalScroll && flick.width > 0) {
            const padX = 8;
            const maxX = Math.max(0, flick.contentWidth - flick.width);
            if (rect.x < flick.contentX + padX) {
                hWheel.stop();
                flick.contentX = Math.max(0, rect.x - padX);
            } else if (rect.x + rect.width > flick.contentX + flick.width - padX) {
                hWheel.stop();
                flick.contentX = Math.min(maxX, rect.x + rect.width - flick.width + padX);
            }
        }
    }

    readonly property bool _isFilled: root.variant === TextArea.Filled
    readonly property bool _isOutline: root.variant === TextArea.Outline
    readonly property bool _isGhost: root.variant === TextArea.Ghost
    readonly property bool focused: editor.activeFocus
    readonly property bool hovered: boxHover.hovered && root.enabled
    readonly property bool interactive: root.enabled
    readonly property bool _showClear: root.clearable && root.enabled && !root.readOnly && editor.text.length > 0
    readonly property bool _showGrip: root.resize !== TextArea.ResizeNone && root.enabled
    readonly property bool _horizontalScroll: editor.wrapMode === TextEdit.NoWrap
    readonly property bool _showTopSheen: root._isFilled && root.enabled && !root.readOnly && !root.focused && !root.invalid
    readonly property bool _atLimit: root.maximumLength > 0 && editor.text.length >= root.maximumLength

    property int fontSize: root.size === TextArea.LG ? Theme.fontSizeBase
        : (root.size === TextArea.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    property int hPad: root.size === TextArea.LG ? 13 : (root.size === TextArea.SM ? 9 : 11)
    property int vPad: root.size === TextArea.LG ? 10 : (root.size === TextArea.SM ? 7 : 8)
    property int clearSize: root.size === TextArea.SM ? 16 : 18
    readonly property int _footerHeight: root.showCount ? 22 : 0
    property real baseRadius: root.radius >= 0 ? root.radius
        : (root.size === TextArea.SM ? Theme.radiusSmall : Theme.radiusMedium)

    readonly property real _lineHeight: Math.max(16, Math.ceil(fontMetrics.height))
    readonly property real _chromeHeight: root.vPad * 2 + root._footerHeight
    readonly property real _minH: root.minHeight > 0
        ? root.minHeight
        : root._chromeHeight + root._lineHeight * Math.max(1, root.minRows)
    readonly property real _autoMaxH: root.maxHeight > 0
        ? Math.max(root._minH, root.maxHeight)
        : (root.maxRows > 0
           ? root._chromeHeight + root._lineHeight * Math.max(root.minRows, root.maxRows)
           : 100000)
    readonly property real _manualMaxH: root.maxHeight > 0 ? Math.max(root._minH, root.maxHeight) : 100000
    readonly property real _contentDesiredH: Math.ceil(Math.max(root._lineHeight, editor.paintedHeight)) + root._chromeHeight

    readonly property real _targetHeight: {
        if (root._manualHeight > 0)
            return Math.max(root._minH, Math.min(root._manualMaxH, root._manualHeight));
        if (root.autoResize)
            return Math.max(root._minH, Math.min(root._autoMaxH, root._contentDesiredH));
        return root._minH;
    }

    readonly property real _targetWidth: root._manualWidth > 0
        ? Math.max(root.minWidth, root.maxWidth > 0 ? Math.min(root.maxWidth, root._manualWidth) : root._manualWidth)
        : 280

    readonly property real _rightInset: root._showClear
        ? root.hPad + root.clearSize + 6
        : root.hPad
    readonly property real _bottomInset: root.showCount
        ? root._footerHeight + 4
        : root.vPad

    property color fillColor: {
        if (!root.enabled)
            return root._isGhost ? "transparent" : Theme.fillFaint;
        if (root.readOnly) {
            if (root._isGhost)
                return "transparent";
            return Theme.isDark
                ? Theme.mix(Theme.surfaceColor, Theme.canvasColor, 0.44)
                : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.016);
        }
        if (root._isGhost)
            return root.focused || root.hovered ? Theme.fillFaint : "transparent";
        if (root._isOutline) {
            if (!Theme.isDark)
                return Theme.surfaceColor;
            if (root.focused)
                return Theme.mix(Theme.canvasColor, Theme.textColor, 0.04);
            return root.hovered
                ? Theme.mix(Theme.canvasColor, Theme.textColor, 0.025)
                : Theme.canvasColor;
        }
        if (Theme.isDark) {
            if (root.focused)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.052);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, root.hovered ? 0.068 : 0.040);
        }
        if (root.focused)
            return Theme.surfaceColor;
        return Theme.mix(Theme.surfaceColor, Theme.textColor, root.hovered ? 0.058 : 0.038);
    }

    property color borderColor: {
        if (root._isGhost && !root.focused && !root.invalid)
            return "transparent";
        if (root.invalid) {
            const weight = root.focused
                ? (Theme.isDark ? 0.78 : 0.86)
                : (root.hovered ? (Theme.isDark ? 0.64 : 0.72) : (Theme.isDark ? 0.50 : 0.60));
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, weight);
        }
        if (root.focused) {
            if (root.readOnly)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.24 : 0.26);
            return Theme.mix(Theme.surfaceColor, Theme.accentColor, Theme.isDark ? 0.72 : 0.84);
        }
        if (root.readOnly)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.06 : 0.08);
        if (root._isOutline) {
            const w = root.hovered ? (Theme.isDark ? 0.20 : 0.24) : (Theme.isDark ? 0.13 : 0.15);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, w);
        }
        const restWeight = root.hovered ? (Theme.isDark ? 0.16 : 0.18) : (Theme.isDark ? 0.085 : 0.095);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, restWeight);
    }

    property color countColor: {
        if (root.invalid || root._atLimit)
            return Theme.dangerColor;
        return root.focused ? Theme.placeholderTextColor : Theme.faintTextColor;
    }

    property color gripColor: {
        if (gripArea.pressed)
            return Theme.accentTextColor;
        if (gripArea.containsMouse)
            return Theme.mutedTextColor;
        return Theme.faintTextColor;
    }

    implicitWidth: root._targetWidth
    implicitHeight: root._targetHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.EditableText
    Accessible.name: root.placeholderText

    onFocusedChanged: {
        if (root.focused) {
            vRail.reveal();
            hRail.reveal();
        }
    }
    onHoveredChanged: {
        if (root.hovered) {
            vRail.reveal();
            hRail.reveal();
        }
    }

    FontMetrics {
        id: fontMetrics

        font: editor.font
    }

    HoverHandler {
        id: boxHover

        enabled: root.enabled
        cursorShape: Qt.IBeamCursor
    }

    SurfacePlate {
        id: framePlate

        anchors.fill: parent
        fillColor: root.fillColor
        borderColor: root.borderColor
        radius: root.baseRadius
        topSheen: root._showTopSheen
    }

    // Focuses the editor and places the caret when clicking padding or empty space below the last line
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.IBeamCursor : Qt.ArrowCursor
        onPressed: mouse => {
            editor.forceActiveFocus();
            const mapped = editor.mapFromItem(root, mouse.x, mouse.y);
            editor.cursorPosition = editor.positionAt(mapped.x, mapped.y);
            mouse.accepted = false;
        }
    }

    Flickable {
        id: flick

        anchors.fill: parent
        anchors.leftMargin: root.hPad
        anchors.rightMargin: root._rightInset
        anchors.topMargin: root.vPad
        anchors.bottomMargin: root._bottomInset
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: root._horizontalScroll ? Math.max(width, Math.ceil(editor.paintedWidth) + 4) : width
        contentHeight: Math.max(height, Math.ceil(editor.paintedHeight))

        SmoothWheelHandler {
            id: vWheel

            flickable: flick
        }

        SmoothWheelHandler {
            id: hWheel

            flickable: flick
            orientation: Qt.Horizontal
        }

        Text {
            x: 0
            y: 0
            width: flick.width
            visible: editor.text.length === 0 && editor.preeditText.length === 0 && root.placeholderText.length > 0
            text: root.placeholderText
            color: Theme.placeholderTextColor
            wrapMode: Text.Wrap
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            renderType: Text.QtRendering
        }

        TextEdit {
            id: editor

            width: root._horizontalScroll ? Math.max(flick.width, Math.ceil(paintedWidth) + 4) : flick.width
            height: Math.max(flick.height, Math.ceil(paintedHeight))
            focus: true
            activeFocusOnTab: root.enabled
            enabled: root.enabled
            readOnly: root.readOnly
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            color: root.readOnly ? Theme.mutedTextColor : Theme.textColor
            selectionColor: Theme.withAlpha(Theme.accentColor, Theme.isDark ? 0.34 : 0.22)
            selectedTextColor: Theme.isDark ? Theme.brightTextColor : Theme.textColor
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            renderType: Text.QtRendering
            cursorDelegate: TextCaret {}

            onActiveFocusChanged: {
                if (activeFocus) {
                    root._dirtySinceFocus = false;
                    root._lastText = editor.text;
                    if (root.selectAllOnFocus)
                        selectAll();
                } else if (root._dirtySinceFocus) {
                    root._dirtySinceFocus = false;
                    root.editingFinished();
                }
            }

            onTextChanged: {
                if (root._clampingText)
                    return;
                if (root.maximumLength >= 0 && editor.text.length > root.maximumLength) {
                    root._clampingText = true;
                    const clampedCursor = Math.min(editor.cursorPosition, root.maximumLength);
                    editor.text = editor.text.slice(0, root.maximumLength);
                    editor.cursorPosition = clampedCursor;
                    root._clampingText = false;
                }
                if (editor.activeFocus && editor.text !== root._lastText) {
                    root._lastText = editor.text;
                    root._dirtySinceFocus = true;
                    root.textEdited(editor.text);
                } else {
                    root._lastText = editor.text;
                }
            }

            onCursorRectangleChanged: root._ensureCursorVisible()

            Keys.onTabPressed: event => {
                if (!root.tabChangesFocus) {
                    event.accepted = false;
                    return;
                }
                const next = root.nextItemInFocusChain(true);
                if (next && next !== root && next !== editor)
                    next.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            }

            Keys.onBacktabPressed: event => {
                if (!root.tabChangesFocus) {
                    event.accepted = false;
                    return;
                }
                const prev = root.nextItemInFocusChain(false);
                if (prev && prev !== root && prev !== editor)
                    prev.forceActiveFocus(Qt.BacktabFocusReason);
                event.accepted = true;
            }
        }
    }

    ScrollRail {
        id: vRail

        anchors.right: parent.right
        anchors.rightMargin: 1
        anchors.top: parent.top
        anchors.topMargin: root._showClear ? root.vPad + root.clearSize + 4 : 4
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.showCount ? root._footerHeight : (root._showGrip ? 18 : 4)
        flickable: flick
        wheelHandler: vWheel
        autoHide: true
        z: 4
    }

    ScrollRail {
        id: hRail

        anchors.left: parent.left
        anchors.leftMargin: root.hPad
        anchors.right: parent.right
        anchors.rightMargin: root._showGrip ? 20 : root.hPad
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.showCount ? root._footerHeight : 2
        orientation: Qt.Horizontal
        flickable: flick
        wheelHandler: hWheel
        active: root._horizontalScroll
        autoHide: true
        z: 4
    }

    Item {
        visible: root._showClear
        anchors.right: parent.right
        anchors.rightMargin: root.hPad - 2
        anchors.top: parent.top
        anchors.topMargin: root.vPad
        width: root.clearSize
        height: root.clearSize
        z: 5

        Rectangle {
            anchors.fill: parent
            antialiasing: true
            radius: height * 0.5
            color: clearArea.pressed ? Theme.fillPressed : (clearArea.containsMouse ? Theme.fillHover : Theme.fillFaint)

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        MicroGlyph {
            anchors.centerIn: parent
            kind: MicroGlyph.Close
            size: root.size === TextArea.SM ? 9 : 10
            color: clearArea.containsMouse ? Theme.textColor : Theme.placeholderTextColor
        }

        MouseArea {
            id: clearArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clear()
        }
    }

    Text {
        visible: root.showCount
        anchors.right: parent.right
        anchors.rightMargin: root._showGrip ? 22 : root.hPad
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        text: root.maximumLength > 0
            ? (editor.text.length + " / " + root.maximumLength)
            : String(editor.text.length)
        color: root.countColor
        font.family: Theme.monoFontFamily
        font.pixelSize: Theme.fontSizeMicro
        renderType: Text.QtRendering
        z: 5

        Behavior on color {
            enabled: !Theme.paletteTransitioning
            ColorAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Item {
        visible: root._showGrip
        opacity: (!root._isGhost || root.hovered || root.focused || gripArea.containsMouse || gripArea.pressed) ? 1.0 : 0.0
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: 18
        height: 18
        z: 6

        Behavior on opacity {
            OpacityAnimator {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        MicroGlyph {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 4
            anchors.bottomMargin: 4
            kind: MicroGlyph.ResizeGrip
            size: 10
            color: root.gripColor
        }

        // Maps drag delta in window coordinates because resizing moves the grip's own local origin
        MouseArea {
            id: gripArea

            property real startSceneX: 0
            property real startSceneY: 0
            property real startWidth: 0
            property real startHeight: 0

            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            acceptedButtons: Qt.LeftButton
            cursorShape: root.resize === TextArea.ResizeBoth ? Qt.SizeFDiagCursor : Qt.SizeVerCursor

            onPressed: mouse => {
                const p = gripArea.mapToItem(null, mouse.x, mouse.y);
                gripArea.startSceneX = p.x;
                gripArea.startSceneY = p.y;
                gripArea.startWidth = root.width;
                gripArea.startHeight = root.height;
            }

            onPositionChanged: mouse => {
                if (!gripArea.pressed)
                    return;
                const p = gripArea.mapToItem(null, mouse.x, mouse.y);
                const dy = p.y - gripArea.startSceneY;
                root._manualHeight = Math.max(root._minH, Math.min(root._manualMaxH, gripArea.startHeight + dy));
                if (root.resize === TextArea.ResizeBoth) {
                    const dx = p.x - gripArea.startSceneX;
                    const maxW = root.maxWidth > 0 ? root.maxWidth : 100000;
                    root._manualWidth = Math.max(root.minWidth, Math.min(maxW, gripArea.startWidth + dx));
                }
            }

            onDoubleClicked: root.resetSize()
        }
    }
}
