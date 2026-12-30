pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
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

    // Accepts plain strings or `{ value, label, description?, iconCode?, iconSource?, disabled? }` objects
    property var model: []
    property int currentIndex: -1
    property var currentValue: undefined
    property bool controlled: false
    property string placeholderText: qsTr("Select...")
    property int variant: Select.Filled
    property int size: Select.MD
    property bool invalid: false
    property bool clearable: false
    property bool pill: false
    property real radius: -1
    property int leadingIconCode: 0
    property url leadingIconSource
    property real maxPopupHeight: 240
    /* Optional row renderer replacing the default option look; the delegate receives the named roles
     * label, desc, iconCode, iconSource, selected, highlighted, disabled plus modelData and index */
    property Component optionDelegate: null

    readonly property bool popupOpen: root._popupOpen
    readonly property int count: root.model ? root.model.length : 0

    // Group-splicing contract shared with Input, Button, and ButtonGroupText
    readonly property string natiruGroupSlot: "input"
    property bool _inGroup: false
    property bool _flatLeft: false
    property bool _flatRight: false
    property bool _flatTop: false
    property bool _flatBottom: false
    property bool _hideLeftBorder: false
    property bool _hideRightBorder: false
    property bool _hideTopBorder: false
    property bool _hideBottomBorder: false
    readonly property int _effectiveIndex: {
        if (root.controlled && root.currentValue !== undefined) {
            const len = root._modelCount();
            for (let i = 0; i < len; ++i) {
                if (root._valueOf(root.model[i], i) === root.currentValue)
                    return i;
            }
            return -1;
        }
        return root.currentIndex;
    }
    readonly property var currentItem: (root._effectiveIndex >= 0 && root._effectiveIndex < root.count)
        ? root.model[root._effectiveIndex] : null
    readonly property string currentLabel: root._labelOf(root.currentItem)

    signal selected(var value, int index)
    signal cleared()

    property int _highlightedIndex: -1
    property bool _syncing: false
    property bool _ready: false
    property bool _openAbove: false
    property bool _openLeft: false
    property real _popupX: 0
    property real _popupY: 0
    property bool _popupOpen: false
    property real _popupSlide: 0
    property bool _popupHeldFocus: false
    property bool _keyboardFocus: false
    property bool _suppressNextToggle: false
    property bool _closingInternally: false
    property bool _popupPriming: false

    function open() {
        if (!root.enabled || root.count === 0)
            return;
        root._suppressNextToggle = false;
        root._popupPriming = true;
        try {
            root._positionPopup();
            root._highlightedIndex = root._effectiveIndex >= 0 ? root._effectiveIndex : root._firstEnabled();
            popup.open();
        } finally {
            root._popupPriming = false;
        }
        Qt.callLater(() => {
            root._ensureHighlightedVisible();
        });
    }

    function close() {
        if (!popup.visible)
            return;
        root._closingInternally = true;
        popup.close();
    }

    function toggle() {
        if (root._popupOpen) {
            root.close();
            return;
        }
        // CloseOnPressOutside closes the popup on press before the trigger emits clicked on release
        if (root._suppressNextToggle) {
            root._suppressNextToggle = false;
            return;
        }
        root.open();
    }

    function clear() {
        if (!root.controlled) {
            root._syncing = true;
            root.currentIndex = -1;
            root.currentValue = undefined;
            root._syncing = false;
        }
        root.cleared();
    }

    function _valueOf(entry: var, index: int): var {
        if (entry === null || entry === undefined)
            return undefined;
        if (typeof entry === "string" || typeof entry === "number" || typeof entry === "boolean")
            return entry;
        return entry.value !== undefined ? entry.value : (entry.label !== undefined ? entry.label : index);
    }

    function _labelOf(entry: var): string {
        if (entry === null || entry === undefined)
            return "";
        if (typeof entry === "string" || typeof entry === "number" || typeof entry === "boolean")
            return String(entry);
        return entry.label !== undefined ? String(entry.label) : (entry.value !== undefined ? String(entry.value) : "");
    }

    function _descOf(entry: var): string {
        if (!entry || typeof entry !== "object" || entry.description === undefined || entry.description === null)
            return "";
        return String(entry.description);
    }

    function _iconCodeOf(entry: var): int {
        if (!entry || typeof entry !== "object" || entry.iconCode === undefined)
            return 0;
        return Number(entry.iconCode);
    }

    function _iconSourceOf(entry: var): url {
        if (!entry || typeof entry !== "object" || !entry.iconSource)
            return "";
        return entry.iconSource;
    }

    function _disabledOf(entry: var): bool {
        return entry !== null && entry !== undefined && typeof entry === "object" && entry.disabled === true;
    }

    function _firstEnabled(): int {
        for (let i = 0; i < root.count; ++i) {
            if (!root._disabledOf(root.model[i]))
                return i;
        }
        return -1;
    }

    function _lastEnabled(): int {
        for (let i = root.count - 1; i >= 0; --i) {
            if (!root._disabledOf(root.model[i]))
                return i;
        }
        return -1;
    }

    function _stepHighlight(step: int) {
        if (root.count <= 0)
            return;
        const start = root._highlightedIndex >= 0 ? root._highlightedIndex : (step > 0 ? -1 : root.count);
        for (let offset = 1; offset <= root.count; ++offset) {
            const idx = (start + step * offset + root.count * 4) % root.count;
            if (!root._disabledOf(root.model[idx])) {
                root._highlightedIndex = idx;
                root._ensureHighlightedVisible();
                return;
            }
        }
    }

    function _typeAhead(ch: string) {
        const needle = ch.toLowerCase();
        const start = root._highlightedIndex >= 0 ? root._highlightedIndex : -1;
        for (let offset = 1; offset <= root.count; ++offset) {
            const idx = (start + offset) % root.count;
            const entry = root.model[idx];
            if (!root._disabledOf(entry) && root._labelOf(entry).toLowerCase().startsWith(needle)) {
                root._highlightedIndex = idx;
                root._ensureHighlightedVisible();
                return;
            }
        }
    }

    function _selectIndex(idx: int) {
        if (idx < 0 || idx >= root.count)
            return;
        const entry = root.model[idx];
        if (root._disabledOf(entry))
            return;
        const val = root._valueOf(entry, idx);
        if (!root.controlled) {
            root._syncing = true;
            root.currentIndex = idx;
            root.currentValue = val;
            root._syncing = false;
        }
        root.close();
        if (root._keyboardFocus)
            trigger.forceActiveFocus(Qt.TabFocusReason);
        root.selected(val, idx);
    }

    function _modelCount(): int {
        return root.model ? root.model.length : 0;
    }

    function _syncFromValue() {
        if (root._syncing || root.controlled)
            return;
        if (root.currentValue === undefined) {
            if (root._ready && root.currentIndex !== -1) {
                root._syncing = true;
                root.currentIndex = -1;
                root._syncing = false;
            }
            return;
        }
        const len = root._modelCount();
        for (let i = 0; i < len; ++i) {
            if (root._valueOf(root.model[i], i) === root.currentValue) {
                if (root.currentIndex !== i) {
                    root._syncing = true;
                    root.currentIndex = i;
                    root._syncing = false;
                }
                return;
            }
        }
        if (root.currentIndex !== -1) {
            root._syncing = true;
            root.currentIndex = -1;
            root._syncing = false;
        }
    }

    function _syncFromIndex() {
        if (root._syncing || root.controlled)
            return;
        const len = root._modelCount();
        const val = (root.currentIndex >= 0 && root.currentIndex < len)
            ? root._valueOf(root.model[root.currentIndex], root.currentIndex)
            : undefined;
        if (root.currentValue !== val) {
            root._syncing = true;
            root.currentValue = val;
            root._syncing = false;
        }
    }

    function _positionPopup() {
        const win = root.Window.window;
        const overlay = Basic.Overlay.overlay;
        const body = popupBodyLoader.item;
        const listColH = body ? body.listColHeight : 0;
        const estH = Math.min(root.maxPopupHeight, Math.max(40, listColH > 0 ? listColH + 10 : root.count * 34 + 10));
        if (!win || !overlay) {
            popup.parent = root;
            root._openAbove = false;
            root._openLeft = false;
            root._popupX = 0;
            root._popupY = root.height + 4;
            return;
        }
        popup.parent = overlay;
        const pos = root.mapToItem(overlay, 0, 0);
        const w = root.width;
        const margin = 8;
        const gap = 4;
        const spaceBelow = win.height - (pos.y + root.height + gap + margin);
        const spaceAbove = pos.y - gap - margin;
        const openAbove = spaceBelow < estH && spaceAbove > spaceBelow;
        const ty = openAbove ? (pos.y - gap - estH) : (pos.y + root.height + gap);
        root._openAbove = openAbove;
        root._openLeft = pos.x + w > win.width - margin;
        root._popupX = Math.round(Math.max(margin, Math.min(win.width - w - margin, pos.x)));
        root._popupY = Math.round(Math.max(margin, Math.min(win.height - estH - margin, ty)));
    }

    readonly property var _optionRows: {
        const items = root.model ? root.model : [];
        const out = [];
        for (let i = 0; i < items.length; ++i) {
            const entry = items[i];
            const iconCode = root._iconCodeOf(entry);
            const iconSource = root._iconSourceOf(entry).toString();
            out.push({
                modelData: entry,
                entry: entry,
                index: i,
                label: root._labelOf(entry),
                desc: root._descOf(entry),
                iconCode: iconCode,
                iconSource: iconSource,
                hasIcon: iconCode > 0 || iconSource.length > 0,
                disabled: root._disabledOf(entry),
                multiple: false
            });
        }
        return out;
    }

    component OptionRow: Item {
        id: optionRow

        required property var modelData
        required property var entry
        required property int index
        required property string label
        required property string desc
        required property int iconCode
        required property string iconSource
        required property bool hasIcon
        required property bool disabled
        required property bool multiple

        readonly property bool selected: optionRow.index === root._effectiveIndex
        readonly property bool highlighted: optionRow.index === root._highlightedIndex && !optionRow.disabled
        readonly property bool hasCustom: root.optionDelegate !== null
        property Item custom: null

        width: popupBodyLoader.item ? popupBodyLoader.item.rowWidth : 0
        height: optionRow.hasCustom
            ? (optionRow.custom !== null ? optionRow.custom.implicitHeight : 0)
            : (optionRow.desc.length > 0 ? 44 : 30)
        opacity: optionRow.disabled ? Theme.disabledOpacity : 1.0

        /* Single-instance model whose properties become the optionDelegate's named roles; Repeater
         * only initializes the required properties the delegate actually declares */
        QtObject {
            id: delegateContext

            property var modelData: optionRow.modelData
            property var entry: optionRow.entry
            property int index: optionRow.index
            property string label: optionRow.label
            property string desc: optionRow.desc
            property string description: optionRow.desc
            property int iconCode: optionRow.iconCode
            property string iconSource: optionRow.iconSource
            property bool hasIcon: optionRow.hasIcon
            property bool disabled: optionRow.disabled
            property bool selected: optionRow.selected
            property bool highlighted: optionRow.highlighted
            property bool multiple: false
        }

        // Default rendering is built as a separate Loader-free block guarded by custom === null
        Rectangle {
            anchors.fill: parent
            visible: !optionRow.hasCustom
            antialiasing: true
            radius: Theme.radiusSmall
            color: optionRow.highlighted ? Theme.fillHover : "transparent"

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: 90
                    easing.type: Easing.OutCubic
                }
            }
        }

        RowLayout {
            visible: !optionRow.hasCustom
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Icon {
                visible: optionRow.hasIcon
                Layout.alignment: Qt.AlignVCenter
                code: optionRow.iconCode
                source: optionRow.iconSource
                size: 14
                color: optionRow.selected || optionRow.highlighted ? Theme.textColor : Theme.mutedTextColor
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    verticalAlignment: Text.AlignVCenter
                    text: optionRow.label
                    color: optionRow.selected || optionRow.highlighted ? Theme.textColor : Theme.mutedTextColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: optionRow.selected ? Font.Medium : Font.Normal
                    renderType: Text.QtRendering
                }

                Text {
                    Layout.fillWidth: true
                    visible: optionRow.desc.length > 0
                    text: optionRow.desc
                    color: Theme.placeholderTextColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
            }

            MicroGlyph {
                visible: optionRow.selected
                Layout.alignment: Qt.AlignVCenter
                kind: MicroGlyph.Check
                size: 13
                color: Theme.accentTextColor
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !optionRow.disabled
            hoverEnabled: true
            cursorShape: optionRow.disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
            onEntered: root._highlightedIndex = optionRow.index
            onClicked: root._selectIndex(optionRow.index)
        }

        /* Custom delegates mount above the row hit area; Repeater owns their lifecycle */
        Repeater {
            id: customRepeater

            model: optionRow.hasCustom ? delegateContext : null
            delegate: root.optionDelegate

            onItemAdded: (index, item) => {
                optionRow.custom = item;
                item.width = Qt.binding(() => optionRow.width);
                item.height = Qt.binding(() => optionRow.height);
            }

            onItemRemoved: (index, item) => {
                if (optionRow.custom === item)
                    optionRow.custom = null;
            }
        }
    }

    function _ensureHighlightedVisible() {
        const body = popupBodyLoader.item;
        if (!body)
            return;
        const repeater = body.optionRepeater;
        const flick = body.popupFlick;
        if (root._highlightedIndex < 0 || root._highlightedIndex >= repeater.count)
            return;
        const row = repeater.itemAt(root._highlightedIndex);
        if (!row || flick.height <= 0)
            return;
        const maxY = Math.max(0, flick.contentHeight - flick.height);
        if (row.y < flick.contentY) {
            body.popupWheel.stop();
            flick.contentY = Math.max(0, row.y);
        } else if (row.y + row.height > flick.contentY + flick.height) {
            body.popupWheel.stop();
            flick.contentY = Math.min(maxY, row.y + row.height - flick.height);
        }
    }

    readonly property bool focused: root._keyboardFocus || root.popupOpen
    readonly property bool hovered: triggerHover.hovered && root.enabled
    readonly property bool interactive: root.enabled
    readonly property int _activeIconCode: {
        const itemCode = root._iconCodeOf(root.currentItem);
        return itemCode > 0 ? itemCode : root.leadingIconCode;
    }
    readonly property url _activeIconSource: {
        const itemSrc = root._iconSourceOf(root.currentItem);
        return itemSrc.toString().length > 0 ? itemSrc : root.leadingIconSource;
    }
    readonly property bool _showLeadingIcon: root._activeIconCode > 0 || root._activeIconSource.toString().length > 0
    readonly property bool _showClear: root.clearable && root.enabled && root._effectiveIndex >= 0

    property int targetHeight: chrome.targetHeight
    property int fontSize: chrome.fontSize
    property int iconSize: chrome.iconSize
    property int hPad: chrome.hPad
    property int contentGap: chrome.contentGap
    property int clearSize: chrome.clearSize
    property real baseRadius: chrome.baseRadius

    FieldChrome {
        id: chrome

        variant: root.variant
        size: root.size
        pill: root.pill
        explicitRadius: root.radius
        height: root.height
        enabled: root.enabled
        focused: root.focused
        hovered: root.hovered
        invalid: root.invalid
        readOnly: false
        inGroup: root._inGroup
    }

    readonly property bool _emphasizedBorder: chrome.emphasizedBorder

    // Public visual surface: subclasses override these 1-3 properties to restyle the trigger box
    property color fillColor: chrome.fillColor
    property color borderColor: chrome.borderColor
    property color iconColor: chrome.iconColor

    implicitWidth: 220
    implicitHeight: root.targetHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    z: root._inGroup ? ((root.focused || root._popupOpen) ? 3 : (root.invalid ? 2 : (root.hovered ? 1 : 0))) : 0
    Accessible.role: Accessible.ComboBox
    Accessible.name: root.currentLabel.length > 0 ? root.currentLabel : root.placeholderText

    Component.onCompleted: {
        const len = root._modelCount();
        if (!root.controlled) {
            if (root.currentValue !== undefined)
                root._syncFromValue();
            else if (root.currentIndex >= 0 && root.currentIndex < len)
                root._syncFromIndex();
            else if (root.currentIndex >= len)
                root.currentIndex = -1;
        }
        root._ready = true;
    }

    Component.onDestruction: {
        if (popup.visible)
            popup.close();
    }

    onHoveredChanged: {
        if (!root.hovered)
            root._suppressNextToggle = false;
    }
    onVisibleChanged: {
        if (!visible && popup.visible)
            root.close();
    }
    onEnabledChanged: {
        if (!enabled && popup.visible)
            root.close();
    }
    onModelChanged: {
        if (!root._ready || root.controlled)
            return;
        const len = root._modelCount();
        if (root.currentValue !== undefined) {
            root._syncFromValue();
        } else if (root.currentIndex >= 0 && root.currentIndex < len) {
            root._syncFromIndex();
        } else if (root.currentIndex >= len) {
            root._syncing = true;
            root.currentIndex = -1;
            root.currentValue = undefined;
            root._syncing = false;
        }
    }
    onCurrentValueChanged: {
        if (root._ready)
            root._syncFromValue();
    }
    onCurrentIndexChanged: {
        if (root._ready)
            root._syncFromIndex();
    }
    Item {
        id: trigger

        anchors.fill: parent
        focus: true
        activeFocusOnTab: root.enabled

        onActiveFocusChanged: {
            if (!activeFocus)
                root._keyboardFocus = false;
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                root._keyboardFocus = true;
        }

        HoverHandler {
            id: triggerHover

            enabled: root.enabled
            cursorShape: Qt.PointingHandCursor
        }

        Keys.onSpacePressed: event => {
            if (!root.enabled)
                return;
            root.toggle();
            event.accepted = true;
        }

        Keys.onReturnPressed: event => {
            if (!root.enabled)
                return;
            root.toggle();
            event.accepted = true;
        }

        Keys.onEnterPressed: event => {
            if (!root.enabled)
                return;
            root.toggle();
            event.accepted = true;
        }

        Keys.onDownPressed: event => {
            if (!root.enabled)
                return;
            root.open();
            event.accepted = true;
        }

        Keys.onUpPressed: event => {
            if (!root.enabled)
                return;
            root.open();
            event.accepted = true;
        }

        SurfacePlate {
            id: triggerPlate

            anchors.fill: parent
            fillColor: root.fillColor
            borderColor: root.borderColor
            radius: root.baseRadius
            topSheen: chrome.showTopSheen
            flatLeft: root._flatLeft
            flatRight: root._flatRight
            flatTop: root._flatTop
            flatBottom: root._flatBottom
            drawTop: !root._hideTopBorder || root._emphasizedBorder
            drawRight: !root._hideRightBorder || root._emphasizedBorder
            drawBottom: !root._hideBottomBorder || root._emphasizedBorder
            drawLeft: !root._hideLeftBorder || root._emphasizedBorder
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.enabled
            cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                trigger.forceActiveFocus(Qt.MouseFocusReason);
                root.toggle();
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.hPad
            anchors.rightMargin: root.hPad
            spacing: root.contentGap

            Icon {
                visible: root._showLeadingIcon
                Layout.alignment: Qt.AlignVCenter
                code: root._activeIconCode
                source: root._activeIconSource
                size: root.iconSize
                color: root.iconColor
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: root._effectiveIndex >= 0 ? root.currentLabel : root.placeholderText
                color: root._effectiveIndex >= 0 ? Theme.textColor : Theme.placeholderTextColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                renderType: Text.QtRendering
            }

            Item {
                visible: root._showClear
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: root.clearSize
                Layout.preferredHeight: root.clearSize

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
                    size: root.size === Select.SM ? 9 : 10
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

            MicroGlyph {
                Layout.alignment: Qt.AlignVCenter
                kind: MicroGlyph.ChevronDown
                size: 13
                color: root.iconColor
                rotation: root.popupOpen ? 180 : 0

                Behavior on rotation {
                    RotationAnimator {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    Basic.Popup {
        id: popup

        readonly property int _pad: 4
        readonly property real _contentH: Math.min(root.maxPopupHeight - _pad * 2, popupBodyLoader.item ? popupBodyLoader.item.listColHeight : 0)

        x: root._popupX
        y: root._popupY + root._popupSlide
        width: root.width
        height: Math.max(36, _contentH + _pad * 2)
        padding: _pad
        modal: false
        focus: true
        transformOrigin: {
            if (root._openAbove)
                return root._openLeft ? Item.BottomRight : Item.BottomLeft;
            return root._openLeft ? Item.TopRight : Item.TopLeft;
        }
        closePolicy: Basic.Popup.CloseOnEscape | Basic.Popup.CloseOnPressOutside
        onAboutToShow: {
            root._popupOpen = true;
            root._popupHeldFocus = false;
        }
        onAboutToHide: {
            root._popupOpen = false;
            if ((popupBodyLoader.item && popupBodyLoader.item.activeFocus) || popup.activeFocus)
                root._popupHeldFocus = true;
            if (root._closingInternally) {
                root._closingInternally = false;
                root._suppressNextToggle = false;
                return;
            }
            root._suppressNextToggle = triggerHover.hovered;
        }
        onClosed: {
            root._popupOpen = false;
            root._popupSlide = 0;
            if (root._popupHeldFocus && root._keyboardFocus) {
                root._popupHeldFocus = false;
                trigger.forceActiveFocus(Qt.PopupFocusReason);
            } else {
                root._popupHeldFocus = false;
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
                    property: "_popupSlide"
                    from: root._openAbove ? 6 : -6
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
                    property: "_popupSlide"
                    to: root._openAbove ? 4 : -4
                    duration: Theme.durationPopupOut
                    easing.type: Easing.OutCubic
                }
            }
        }

        background: Item {
            Loader {
                anchors.fill: parent
                active: popup.visible || root._popupPriming
                sourceComponent: Component {
                    Item {
                        ShadowFrame {
                            anchors.fill: parent
                            radius: Theme.radiusMedium
                        }

                        SurfacePlate {
                            id: popupPlate

                            anchors.fill: parent
                            fillColor: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor
                            borderColor: Theme.hairline
                            radius: Theme.radiusMedium
                            topSheen: Theme.isDark
                        }
                    }
                }
            }
        }

        contentItem: Item {
            Loader {
                id: popupBodyLoader

                anchors.fill: parent
                active: popup.visible || root._popupPriming
                sourceComponent: Component {
                    Item {
                        id: popupBody

                        focus: true

                        readonly property real listColHeight: listCol ? listCol.implicitHeight : 0
                        readonly property real rowWidth: listCol ? listCol.width : 0
                        readonly property alias optionRepeater: optionRepeater
                        readonly property alias popupFlick: popupFlick
                        readonly property alias popupWheel: popupWheel

                        Keys.onDownPressed: event => {
                            root._stepHighlight(1);
                            event.accepted = true;
                        }

                        Keys.onUpPressed: event => {
                            root._stepHighlight(-1);
                            event.accepted = true;
                        }

                        Keys.onReturnPressed: event => {
                            if (root._highlightedIndex >= 0)
                                root._selectIndex(root._highlightedIndex);
                            event.accepted = true;
                        }

                        Keys.onEnterPressed: event => {
                            if (root._highlightedIndex >= 0)
                                root._selectIndex(root._highlightedIndex);
                            event.accepted = true;
                        }

                        Keys.onSpacePressed: event => {
                            if (root._highlightedIndex >= 0)
                                root._selectIndex(root._highlightedIndex);
                            event.accepted = true;
                        }

                        Keys.onEscapePressed: event => {
                            popup.close();
                            trigger.forceActiveFocus(Qt.MouseFocusReason);
                            event.accepted = true;
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Home) {
                                root._highlightedIndex = root._firstEnabled();
                                root._ensureHighlightedVisible();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_End) {
                                root._highlightedIndex = root._lastEnabled();
                                root._ensureHighlightedVisible();
                                event.accepted = true;
                            } else if (event.text.length === 1 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                                root._typeAhead(event.text);
                                event.accepted = true;
                            }
                        }

                        Flickable {
                            id: popupFlick

                            anchors.fill: parent
                            clip: true
                            interactive: false
                            boundsBehavior: Flickable.StopAtBounds
                            contentWidth: listCol.width
                            contentHeight: listCol.implicitHeight

                            SmoothWheelHandler {
                                id: popupWheel

                                flickable: popupFlick
                                chainToParent: false
                            }

                            Column {
                                id: listCol

                                width: popupFlick.width - (popupRail.draggable ? 12 : 0)
                                spacing: 2

                                Repeater {
                                    id: optionRepeater

                                    model: root._optionRows
                                    delegate: OptionRow {}
                                }
                            }
                        }

                        ScrollRail {
                            id: popupRail

                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            flickable: popupFlick
                            wheelHandler: popupWheel
                            idleOpacity: 0.55
                        }
                    }
                }
            }
        }
    }
}
