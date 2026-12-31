pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

/* Searchable single- and multi-select combobox with multi-token filtering, section grouping,
 * removable tag chips, optional creatable entries, keyboard navigation, and ScrollRail overflow */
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

    // Accepts plain values or `{ value, label, description?, group?, keywords?, iconCode?, iconSource?, disabled? }`
    property var model: []
    property bool multiple: false
    property int currentIndex: -1
    property var currentValue: undefined
    property var selectedValues: []
    property bool controlled: false
    property int maxVisibleTags: 3
    property int maxSelections: -1
    property bool closeOnSelect: !root.multiple
    property bool showFooter: root.multiple

    property string searchText: ""
    property bool filterLocally: true
    property var filterFunction: null
    property bool clearSearchOnClose: true
    property bool creatable: false
    property string createPrefix: qsTr("Create")
    property bool loading: false

    property string placeholderText: qsTr("Select...")
    property string searchPlaceholderText: qsTr("Search...")
    property string emptyText: qsTr("No matching results")
    property int variant: Combobox.Filled
    property int size: Combobox.MD
    property bool invalid: false
    property bool clearable: false
    property bool pill: false
    property real radius: -1
    property int leadingIconCode: 0
    property url leadingIconSource
    property real maxPopupHeight: 280
    property real minPopupWidth: 0
    /* Optional row renderer for option rows (group and create rows keep built-in rendering); the delegate
     * receives the named roles label, desc, iconCode, iconSource, hasIcon, selected, highlighted, disabled,
     * multiple, plus modelData and index */
    property Component optionDelegate: null

    readonly property bool popupOpen: root._popupOpen
    readonly property int count: root.model ? root.model.length : 0
    readonly property int _effectiveIndex: {
        if (root.controlled && !root.multiple && root.currentValue !== undefined) {
            const len = root._modelCount();
            for (let i = 0; i < len; ++i) {
                if (root._valueOf(root.model[i], i) === root.currentValue)
                    return i;
            }
            return -1;
        }
        return root.currentIndex;
    }
    readonly property var currentItem: (!root.multiple && root._effectiveIndex >= 0 && root._effectiveIndex < root.count)
        ? root.model[root._effectiveIndex] : null
    readonly property string currentLabel: root._labelOf(root.currentItem)
    readonly property int selectedCount: root.multiple
        ? (root.selectedValues ? root.selectedValues.length : 0)
        : (root._effectiveIndex >= 0 ? 1 : 0)
    readonly property var selectedItems: {
        if (!root.multiple)
            return root.currentItem !== null ? [root.currentItem] : [];
        const vals = root.selectedValues ? root.selectedValues : [];
        const items = root.model ? root.model : [];
        const out = [];
        for (let i = 0; i < vals.length; ++i) {
            const v = vals[i];
            let found = null;
            for (let j = 0; j < items.length; ++j) {
                if (root._valueOf(items[j], j) === v) {
                    found = {
                        value: v,
                        label: root._labelOf(items[j]),
                        iconCode: root._iconCodeOf(items[j]),
                        iconSource: root._iconSourceOf(items[j])
                    };
                    break;
                }
            }
            if (!found) {
                found = {
                    value: v,
                    label: String(v),
                    iconCode: 0,
                    iconSource: ""
                };
            }
            out.push(found);
        }
        return out;
    }

    signal selected(var value, int index)
    signal selectionChanged(var values)
    signal itemToggled(var value, bool checked)
    signal created(string text)
    signal cleared()

    property int _highlightedRow: -1
    property bool _syncing: false
    property bool _ready: false
    property bool _openAbove: false
    property bool _openLeft: false
    property real _popupX: 0
    property real _popupY: 0
    property bool _popupHeldFocus: false
    property bool _keyboardFocus: false
    property bool _popupOpen: false
    property real _popupSlide: 0
    property bool _suppressNextToggle: false
    property bool _closingInternally: false

    readonly property var _visibleTags: root.multiple
        ? root.selectedItems.slice(0, Math.max(0, root.maxVisibleTags))
        : []
    readonly property int _overflowTagCount: root.multiple
        ? Math.max(0, root.selectedItems.length - root._visibleTags.length)
        : 0

    readonly property var _flatEntries: {
        const items = root.model ? root.model : [];
        const rawQuery = root.searchText ? root.searchText : "";
        const query = rawQuery.trim();
        const tokens = query.length > 0 ? query.toLowerCase().split(/\s+/) : [];
        const useCustom = typeof root.filterFunction === "function";

        const matched = [];
        let hasGroups = false;
        for (let i = 0; i < items.length; ++i) {
            const entry = items[i];
            let keep = true;
            if (root.filterLocally && query.length > 0) {
                if (useCustom) {
                    keep = Boolean(root.filterFunction(entry, query));
                } else {
                    const hay = (root._labelOf(entry) + " "
                        + root._descOf(entry) + " "
                        + root._groupOf(entry) + " "
                        + root._keywordsOf(entry)).toLowerCase();
                    for (let t = 0; t < tokens.length; ++t) {
                        if (hay.indexOf(tokens[t]) === -1) {
                            keep = false;
                            break;
                        }
                    }
                }
            }
            if (keep) {
                const grp = root._groupOf(entry);
                if (grp.length > 0)
                    hasGroups = true;
                matched.push({ modelIndex: i, entry: entry, group: grp });
            }
        }

        const out = [];
        if (!hasGroups) {
            for (let i = 0; i < matched.length; ++i) {
                out.push({
                    kind: "option",
                    modelIndex: matched[i].modelIndex,
                    entry: matched[i].entry,
                    label: root._labelOf(matched[i].entry)
                });
            }
        } else {
            const ungrouped = [];
            const groupOrder = [];
            const groupMap = {};
            for (let i = 0; i < matched.length; ++i) {
                const g = matched[i].group;
                if (g.length === 0) {
                    ungrouped.push(matched[i]);
                } else {
                    if (!groupMap[g]) {
                        groupMap[g] = [];
                        groupOrder.push(g);
                    }
                    groupMap[g].push(matched[i]);
                }
            }
            for (let i = 0; i < ungrouped.length; ++i) {
                out.push({
                    kind: "option",
                    modelIndex: ungrouped[i].modelIndex,
                    entry: ungrouped[i].entry,
                    label: root._labelOf(ungrouped[i].entry)
                });
            }
            for (let gIdx = 0; gIdx < groupOrder.length; ++gIdx) {
                const name = groupOrder[gIdx];
                out.push({
                    kind: "group",
                    modelIndex: -1,
                    entry: null,
                    label: name,
                    first: out.length === 0
                });
                const bucket = groupMap[name];
                for (let j = 0; j < bucket.length; ++j) {
                    out.push({
                        kind: "option",
                        modelIndex: bucket[j].modelIndex,
                        entry: bucket[j].entry,
                        label: root._labelOf(bucket[j].entry)
                    });
                }
            }
        }

        if (root.creatable && !root.loading && query.length > 0) {
            const lowerQ = query.toLowerCase();
            let exactExists = false;
            for (let i = 0; i < items.length; ++i) {
                const lbl = root._labelOf(items[i]).toLowerCase();
                const val = String(root._valueOf(items[i], i)).toLowerCase();
                if (lbl === lowerQ || val === lowerQ) {
                    exactExists = true;
                    break;
                }
            }
            if (!exactExists) {
                out.push({
                    kind: "create",
                    modelIndex: -1,
                    entry: null,
                    label: query,
                    hasPrev: out.length > 0
                });
            }
        }

        return out;
    }

    readonly property bool _hasDisplayResults: root._flatEntries.length > 0

    /* Row role snapshot feeding the default entry row and custom optionDelegate instances; dynamic
     * hover/selection state lives on EntryRow so pointer moves never rebuild the Repeater */
    readonly property var _rowModels: {
        const list = root._flatEntries;
        const out = [];
        for (let i = 0; i < list.length; ++i) {
            const row = list[i];
            const isOption = row.kind === "option";
            const entry = isOption ? row.entry : null;
            const iconCode = isOption ? root._iconCodeOf(entry) : 0;
            const iconSource = isOption ? root._iconSourceOf(entry).toString() : "";
            out.push({
                modelData: row,
                data: row,
                index: i,
                kind: row.kind,
                isGroup: row.kind === "group",
                isCreate: row.kind === "create",
                isOption: isOption,
                first: row.first === true,
                hasPrev: row.hasPrev === true,
                label: isOption ? root._labelOf(entry) : String(row.label),
                desc: isOption ? root._descOf(entry) : "",
                iconCode: iconCode,
                iconSource: iconSource,
                hasIcon: iconCode > 0 || iconSource.length > 0,
                entryDisabled: isOption && root._disabledOf(entry),
                multiple: root.multiple,
                modelIndex: row.modelIndex,
                entry: entry
            });
        }
        return out;
    }

    component EntryRow: Item {
        id: entryRow

        required property var modelData
        required property int index
        required property string kind
        required property bool isGroup
        required property bool isCreate
        required property bool isOption
        required property bool first
        required property bool hasPrev
        required property string label
        required property string desc
        required property int iconCode
        required property string iconSource
        required property bool hasIcon
        required property bool entryDisabled
        required property bool multiple
        required property int modelIndex
        required property var entry

        readonly property bool itemDisabled: entryRow.isOption
            && (entryRow.entryDisabled || root._isRowLimitBlocked(entryRow.entry, entryRow.modelIndex))
        readonly property bool itemSelected: entryRow.isOption
            && (root.multiple
                ? root._isValueSelected(root._valueOf(entryRow.entry, entryRow.modelIndex))
                : (entryRow.modelIndex === root._effectiveIndex))
        readonly property bool itemHighlighted: root !== null && !entryRow.isGroup && !entryRow.itemDisabled
            && entryRow.index === root._highlightedRow
        readonly property bool hasItemIcon: entryRow.hasIcon
        readonly property string itemLabel: entryRow.label
        readonly property string itemDesc: entryRow.desc
        readonly property int itemIconCode: entryRow.iconCode
        readonly property url itemIconSource: entryRow.iconSource

        readonly property bool hasCustom: root.optionDelegate !== null && entryRow.isOption
        property Item custom: null

        width: root._popupBody ? root._popupBody.listColRef.width : 0
        height: entryRow.hasCustom
            ? (entryRow.custom !== null ? entryRow.custom.implicitHeight : 0)
            : (entryRow.isGroup
               ? (entryRow.first ? 22 : 28)
               : (entryRow.isCreate ? (entryRow.hasPrev ? 36 : 30) : (entryRow.itemDesc.length > 0 ? 44 : 30)))
        opacity: entryRow.itemDisabled ? Theme.disabledOpacity : 1.0

        /* Single-instance model whose properties become the optionDelegate's named roles; Repeater
         * only initializes the required properties the delegate actually declares */
        QtObject {
            id: delegateContext

            property var modelData: entryRow.modelData
            property var data: entryRow.modelData
            property var entry: entryRow.entry
            property int index: entryRow.index
            property string kind: entryRow.kind
            property bool isGroup: entryRow.isGroup
            property bool isCreate: entryRow.isCreate
            property bool isOption: entryRow.isOption
            property bool first: entryRow.first
            property bool hasPrev: entryRow.hasPrev
            property string label: entryRow.label
            property string desc: entryRow.desc
            property string description: entryRow.desc
            property int iconCode: entryRow.iconCode
            property string iconSource: entryRow.iconSource
            property bool hasIcon: entryRow.hasIcon
            property bool disabled: entryRow.itemDisabled
            property bool selected: entryRow.itemSelected
            property bool highlighted: entryRow.itemHighlighted
            property bool multiple: entryRow.multiple
            property int modelIndex: entryRow.modelIndex
        }

        Text {
            visible: !entryRow.hasCustom && entryRow.isGroup
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            anchors.bottomMargin: 3
            text: entryRow.itemLabel.toUpperCase()
            color: Theme.faintTextColor
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMicro - 1
            font.weight: Font.Medium
            font.letterSpacing: 0.5
            renderType: Text.QtRendering
        }

        Divider {
            visible: !entryRow.hasCustom && entryRow.isCreate && entryRow.hasPrev
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            anchors.topMargin: 2
        }

        Rectangle {
            visible: !entryRow.hasCustom && !entryRow.isGroup
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: (entryRow.isCreate && entryRow.hasPrev) ? 6 : 0
            antialiasing: true
            radius: Theme.radiusSmall
            color: entryRow.itemHighlighted ? Theme.fillHover : Theme.withAlpha(Theme.textColor, 0)

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: 90
                    easing.type: Easing.OutCubic
                }
            }
        }

        RowLayout {
            visible: !entryRow.hasCustom && entryRow.isOption
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 8

            Rectangle {
                visible: root.multiple
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 15
                Layout.preferredHeight: 15
                antialiasing: true
                radius: 4
                color: entryRow.itemSelected ? Theme.accentColor : "transparent"
                border.width: entryRow.itemSelected ? 0 : Theme.hairlineWidth
                border.color: entryRow.itemHighlighted
                    ? Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.36 : 0.40)
                    : Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.24 : 0.26)

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }

                MicroGlyph {
                    anchors.centerIn: parent
                    visible: entryRow.itemSelected
                    kind: MicroGlyph.Check
                    size: 10
                    color: Theme.brightTextColor
                }
            }

            Icon {
                visible: entryRow.hasItemIcon
                Layout.alignment: Qt.AlignVCenter
                code: entryRow.itemIconCode
                source: entryRow.itemIconSource
                size: 14
                color: entryRow.itemSelected || entryRow.itemHighlighted ? Theme.textColor : Theme.mutedTextColor
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    verticalAlignment: Text.AlignVCenter
                    text: entryRow.itemLabel
                    color: entryRow.itemSelected || entryRow.itemHighlighted ? Theme.textColor : Theme.mutedTextColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: entryRow.itemSelected ? Font.Medium : Font.Normal
                    renderType: Text.QtRendering
                }

                Text {
                    Layout.fillWidth: true
                    visible: entryRow.itemDesc.length > 0
                    text: entryRow.itemDesc
                    color: Theme.placeholderTextColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
            }

            MicroGlyph {
                visible: !root.multiple && entryRow.itemSelected
                Layout.alignment: Qt.AlignVCenter
                kind: MicroGlyph.Check
                size: 13
                color: Theme.accentTextColor
            }
        }

        RowLayout {
            visible: !entryRow.hasCustom && entryRow.isCreate
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: entryRow.hasPrev ? 6 : 0
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 7

            MicroGlyph {
                Layout.alignment: Qt.AlignVCenter
                kind: MicroGlyph.Plus
                size: 13
                color: Theme.isDark ? Theme.accentTextColor : Theme.accentColor
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: root.createPrefix + " \"" + entryRow.itemLabel + "\""
                color: Theme.textColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                renderType: Text.QtRendering
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: !entryRow.isGroup && !entryRow.itemDisabled
            enabled: visible
            hoverEnabled: true
            cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
            onEntered: {
                if (root)
                    root._highlightedRow = entryRow.index;
            }
            onExited: {
                if (root && root._highlightedRow === entryRow.index)
                    root._highlightedRow = -1;
            }
            onClicked: {
                if (root)
                    root._activateRow(entryRow.index);
            }
        }

        /* Custom delegates mount above the row hit area; Repeater owns their lifecycle */
        Repeater {
            id: customRepeater

            model: entryRow.hasCustom ? delegateContext : null
            delegate: root.optionDelegate

            onItemAdded: (index, item) => {
                entryRow.custom = item;
                item.width = Qt.binding(() => entryRow.width);
                item.height = Qt.binding(() => entryRow.height);
            }

            onItemRemoved: (index, item) => {
                if (entryRow.custom === item)
                    entryRow.custom = null;
            }
        }
    }

    component PopupBody: Item {
        required property Input searchFieldRef
        required property Column listColRef
        required property Repeater rowRepeaterRef
        required property Flickable popupFlickRef
        required property SmoothWheelHandler popupWheelRef
    }

    readonly property PopupBody _popupBody: popupBodyLoader.status === Loader.Ready ? popupBodyLoader.item as PopupBody : null
    property bool _popupPriming: false

    // Editing the lazy input must not remove the caller's searchText binding
    PropertyAction {
        id: updateSearch
        target: root
        property: "searchText"
    }

    function _setSearchText(text: string) {
        if (root.searchText === text)
            return;
        updateSearch.value = text;
        updateSearch.restart();
    }

    function _syncSearchField(text) {
        const body = root._popupBody;
        if (body && body.searchFieldRef.text !== text)
            body.searchFieldRef.text = text;
    }

    function _focusSearch() {
        const body = root._popupBody;
        if (!body)
            return;
        body.searchFieldRef.focusInput();
        body.searchFieldRef.selectAll();
    }

    onSearchTextChanged: root._syncSearchField(root.searchText)

    function open() {
        if (!root.enabled)
            return;
        root._suppressNextToggle = false;
        root._keyboardFocus = trigger.visualFocus;
        root._popupPriming = true;
        try {
            root._positionPopup();
            root._highlightedRow = root._initialHighlightRow();
            popup.open();
        } finally {
            root._popupPriming = false;
        }
        Qt.callLater(() => {
            root._syncSearchField(root.searchText);
            root._focusSearch();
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
        if (root.multiple) {
            if (root.selectedCount === 0)
                return;
            if (!root.controlled)
                root.selectedValues = [];
            root.selectionChanged([]);
            root.cleared();
            return;
        }
        if (!root.controlled) {
            root._syncing = true;
            root.currentIndex = -1;
            root.currentValue = undefined;
            root._syncing = false;
        }
        root.cleared();
    }

    function toggleValue(val) {
        if (!root.multiple)
            return;
        const curr = root.selectedValues ? root.selectedValues : [];
        const idx = curr.indexOf(val);
        if (idx >= 0) {
            const next = curr.slice(0, idx).concat(curr.slice(idx + 1));
            if (!root.controlled)
                root.selectedValues = next;
            root.itemToggled(val, false);
            root.selectionChanged(next);
            return;
        }
        if (root.maxSelections > 0 && curr.length >= root.maxSelections)
            return;
        const next = curr.concat([val]);
        if (!root.controlled)
            root.selectedValues = next;
        root.itemToggled(val, true);
        root.selectionChanged(next);
    }

    function removeValue(val) {
        if (!root.multiple)
            return;
        const curr = root.selectedValues ? root.selectedValues : [];
        const idx = curr.indexOf(val);
        if (idx < 0)
            return;
        const next = curr.slice(0, idx).concat(curr.slice(idx + 1));
        if (!root.controlled)
            root.selectedValues = next;
        root.itemToggled(val, false);
        root.selectionChanged(next);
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

    function _groupOf(entry: var): string {
        if (!entry || typeof entry !== "object" || entry.group === undefined || entry.group === null)
            return "";
        return String(entry.group);
    }

    function _keywordsOf(entry: var): string {
        if (!entry || typeof entry !== "object" || entry.keywords === undefined || entry.keywords === null)
            return "";
        if (Array.isArray(entry.keywords))
            return entry.keywords.join(" ");
        return String(entry.keywords);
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

    function _isValueSelected(val: var): bool {
        if (!root.multiple)
            return root._effectiveIndex >= 0 && root.currentValue === val;
        const curr = root.selectedValues ? root.selectedValues : [];
        return curr.indexOf(val) >= 0;
    }

    function _isRowLimitBlocked(entry: var, modelIdx: int): bool {
        if (!root.multiple || root.maxSelections <= 0)
            return false;
        if (root.selectedCount < root.maxSelections)
            return false;
        return !root._isValueSelected(root._valueOf(entry, modelIdx));
    }

    function _isRowSelectable(rowIdx: int): bool {
        const list = root._flatEntries;
        if (rowIdx < 0 || rowIdx >= list.length)
            return false;
        const row = list[rowIdx];
        if (row.kind === "group")
            return false;
        if (row.kind === "create")
            return true;
        if (root._disabledOf(row.entry))
            return false;
        if (root._isRowLimitBlocked(row.entry, row.modelIndex))
            return false;
        return true;
    }

    function _firstSelectableRow(): int {
        const list = root._flatEntries;
        for (let i = 0; i < list.length; ++i) {
            if (root._isRowSelectable(i))
                return i;
        }
        return -1;
    }

    function _lastSelectableRow(): int {
        const list = root._flatEntries;
        for (let i = list.length - 1; i >= 0; --i) {
            if (root._isRowSelectable(i))
                return i;
        }
        return -1;
    }

    function _initialHighlightRow(): int {
        if (!root.multiple && root._effectiveIndex >= 0) {
            const list = root._flatEntries;
            for (let i = 0; i < list.length; ++i) {
                if (list[i].kind === "option" && list[i].modelIndex === root._effectiveIndex && root._isRowSelectable(i))
                    return i;
            }
        }
        return root._firstSelectableRow();
    }

    function _stepHighlight(step: int) {
        const list = root._flatEntries;
        const n = list.length;
        if (n <= 0)
            return;
        const start = root._highlightedRow >= 0 ? root._highlightedRow : (step > 0 ? -1 : n);
        for (let offset = 1; offset <= n; ++offset) {
            const idx = (start + step * offset + n * 4) % n;
            if (root._isRowSelectable(idx)) {
                root._highlightedRow = idx;
                root._ensureHighlightedVisible();
                return;
            }
        }
    }

    function _activateRow(rowIdx: int) {
        if (!root._isRowSelectable(rowIdx))
            return;
        const row = root._flatEntries[rowIdx];
        if (row.kind === "create") {
            const createdText = row.label;
            root._setSearchText("");
            root.created(createdText);
            if (root.closeOnSelect) {
                root.close();
                if (root._keyboardFocus)
                    trigger.forceActiveFocus(Qt.TabFocusReason);
            }
            return;
        }
        const mIdx = row.modelIndex;
        const val = root._valueOf(row.entry, mIdx);
        if (root.multiple) {
            root.toggleValue(val);
            if (root.closeOnSelect) {
                root.close();
                if (root._keyboardFocus)
                    trigger.forceActiveFocus(Qt.TabFocusReason);
            }
            return;
        }
        if (!root.controlled) {
            root._syncing = true;
            root.currentIndex = mIdx;
            root.currentValue = val;
            root._syncing = false;
        }
        if (root.closeOnSelect) {
            root.close();
            if (root._keyboardFocus)
                trigger.forceActiveFocus(Qt.TabFocusReason);
        }
        root.selected(val, mIdx);
    }

    function _modelCount(): int {
        return root.model ? root.model.length : 0;
    }

    function _syncFromValue() {
        if (root._syncing || root.multiple || root.controlled)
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
        if (root._syncing || root.multiple || root.controlled)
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
        const popW = Math.max(root.width, root.minPopupWidth);
        const body = root._popupBody;
        const listColH = body ? body.listColRef.implicitHeight : 0;
        const listH = listColH > 0 ? listColH : Math.max(44, root._flatEntries.length * 32);
        const chromeH = 38 + 10 + (root._showMultiFooter ? 30 : 0);
        const estH = Math.min(root.maxPopupHeight, listH + chromeH);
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
        const margin = 8;
        const gap = 4;
        const spaceBelow = win.height - (pos.y + root.height + gap + margin);
        const spaceAbove = pos.y - gap - margin;
        const openAbove = spaceBelow < estH && spaceAbove > spaceBelow;
        const ty = openAbove ? (pos.y - gap - estH) : (pos.y + root.height + gap);
        root._openAbove = openAbove;
        root._openLeft = pos.x + popW > win.width - margin;
        root._popupX = Math.round(Math.max(margin, Math.min(win.width - popW - margin, pos.x)));
        root._popupY = Math.round(Math.max(margin, Math.min(win.height - estH - margin, ty)));
    }

    function _ensureHighlightedVisible() {
        const body = root._popupBody;
        if (!body)
            return;
        const repeater = body.rowRepeaterRef;
        const flick = body.popupFlickRef;
        if (root._highlightedRow < 0 || root._highlightedRow >= repeater.count)
            return;
        const row = repeater.itemAt(root._highlightedRow);
        if (!row || flick.height <= 0)
            return;
        const maxY = Math.max(0, flick.contentHeight - flick.height);
        if (row.y < flick.contentY) {
            body.popupWheelRef.stop();
            flick.contentY = Math.max(0, row.y);
        } else if (row.y + row.height > flick.contentY + flick.height) {
            body.popupWheelRef.stop();
            flick.contentY = Math.min(maxY, row.y + row.height - flick.height);
        }
    }

    readonly property bool focused: trigger.visualFocus || root.popupOpen
    readonly property bool hovered: triggerHover.hovered && root.enabled
    readonly property bool interactive: root.enabled
    readonly property int _activeIconCode: {
        const itemCode = !root.multiple ? root._iconCodeOf(root.currentItem) : 0;
        return itemCode > 0 ? itemCode : root.leadingIconCode;
    }
    readonly property url _activeIconSource: {
        const itemSrc = !root.multiple ? root._iconSourceOf(root.currentItem) : "";
        return itemSrc.toString().length > 0 ? itemSrc : root.leadingIconSource;
    }
    readonly property bool _showLeadingIcon: root._activeIconCode > 0 || root._activeIconSource.toString().length > 0
    readonly property bool _showClear: root.clearable && root.enabled && root.selectedCount > 0
    readonly property bool _showMultiFooter: root.multiple && root.showFooter && root.selectedCount > 0

    property int targetHeight: chrome.targetHeight
    property int fontSize: chrome.fontSize
    property int iconSize: chrome.iconSize
    property int hPad: chrome.hPad
    property int contentGap: chrome.contentGap
    property int clearSize: chrome.clearSize
    property int tagHeight: root.size === Combobox.LG ? 24 : (root.size === Combobox.SM ? 20 : 22)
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
    }

    // Public visual surface: subclasses override these 1-3 properties to restyle the trigger box
    property color fillColor: chrome.fillColor
    property color borderColor: chrome.borderColor
    property color iconColor: chrome.iconColor

    implicitWidth: 260
    implicitHeight: root.targetHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.ComboBox
    Accessible.name: !root.multiple && root.currentLabel.length > 0 ? root.currentLabel : root.placeholderText

    Component.onCompleted: {
        const len = root._modelCount();
        if (!root.multiple && !root.controlled) {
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
        if (!root._ready || root.multiple || root.controlled)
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
    on_FlatEntriesChanged: {
        if (!root._popupOpen)
            return;
        root._highlightedRow = root._firstSelectableRow();
        const body = root._popupBody;
        if (body) {
            body.popupWheelRef.stop();
            body.popupFlickRef.contentY = 0;
        }
    }
    Basic.Control {
        id: trigger

        anchors.fill: parent
        focus: true
        activeFocusOnTab: root.enabled

        HoverHandler {
            id: triggerHover

            enabled: root.enabled
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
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

        Keys.onPressed: event => {
            if (!root.enabled)
                return;
            if (event.text.length === 1 && event.text >= " "
                    && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                root._setSearchText(event.text);
                root.open();
                event.accepted = true;
            }
        }

        SurfacePlate {
            id: triggerPlate

            anchors.fill: parent
            fillColor: root.fillColor
            borderColor: root.borderColor
            radius: root.baseRadius
            topSheen: chrome.showTopSheen
        }

        MouseArea {
            anchors.fill: parent
            visible: root.enabled
            enabled: root.enabled
            cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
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
                visible: !root.multiple || root.selectedCount === 0
                text: (!root.multiple && root._effectiveIndex >= 0) ? root.currentLabel : root.placeholderText
                color: (!root.multiple && root._effectiveIndex >= 0) ? Theme.textColor : Theme.placeholderTextColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: root.fontSize
                renderType: Text.QtRendering
            }

            Item {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: root.tagHeight
                visible: root.multiple && root.selectedCount > 0
                clip: true

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Repeater {
                        model: root._visibleTags

                        Rectangle {
                            id: tagChip

                            required property var modelData

                            height: root.tagHeight
                            width: chipRow.implicitWidth + 10
                            antialiasing: true
                            radius: root.pill ? height * 0.5 : Math.max(4, Theme.radiusSmall - 1)
                            color: Theme.isDark
                                ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.11)
                                : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.08)
                            border.width: Theme.hairlineWidth
                            border.color: Theme.hairline

                            Row {
                                id: chipRow

                                anchors.centerIn: parent
                                spacing: 4

                                Text {
                                    id: chipLabel

                                    anchors.verticalCenter: parent.verticalCenter
                                    text: tagChip.modelData.label
                                    width: Math.min(implicitWidth, 108)
                                    elide: Text.ElideRight
                                    color: Theme.textColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.size === Combobox.LG ? Theme.fontSizeSmall : Theme.fontSizeMicro
                                    font.weight: Font.Medium
                                    renderType: Text.QtRendering
                                }

                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 12
                                    height: 12

                                    MicroGlyph {
                                        anchors.centerIn: parent
                                        kind: MicroGlyph.Close
                                        size: 8
                                        color: chipCloseArea.containsMouse ? Theme.textColor : Theme.mutedTextColor
                                    }

                                    MouseArea {
                                        id: chipCloseArea

                                        anchors.fill: parent
                                        anchors.margins: -3
                                        visible: root.enabled
                                        enabled: root.enabled
                                        hoverEnabled: true
                                        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.removeValue(tagChip.modelData.value)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: root._overflowTagCount > 0
                        height: root.tagHeight
                        width: overflowText.implicitWidth + 12
                        antialiasing: true
                        radius: root.pill ? height * 0.5 : Math.max(4, Theme.radiusSmall - 1)
                        color: Theme.isDark
                            ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.11)
                            : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.08)
                        border.width: Theme.hairlineWidth
                        border.color: Theme.hairline

                        Text {
                            id: overflowText

                            anchors.centerIn: parent
                            text: "+" + root._overflowTagCount
                            color: Theme.isDark ? Theme.accentTextColor : Theme.accentColor
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.fontSizeMicro
                            font.weight: Font.Medium
                            renderType: Text.QtRendering
                        }
                    }
                }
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
                    size: root.size === Combobox.SM ? 9 : 10
                    color: clearArea.containsMouse ? Theme.textColor : Theme.placeholderTextColor
                }

                MouseArea {
                    id: clearArea

                    anchors.fill: parent
                    visible: root._showClear
                    enabled: root._showClear
                    hoverEnabled: true
                    cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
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

        readonly property int _searchH: 36
        readonly property int _footerH: root._showMultiFooter ? 30 : 0
        readonly property real _listChrome: _searchH + Theme.hairlineWidth + 8 + (_footerH > 0 ? (_footerH + Theme.hairlineWidth) : 0)
        readonly property real _maxListH: Math.max(56, root.maxPopupHeight - _listChrome)
        readonly property real _desiredListH: root._hasDisplayResults && root._popupBody ? root._popupBody.listColRef.implicitHeight : 54
        readonly property real _listViewportH: Math.min(_maxListH, _desiredListH)

        x: root._popupX
        y: root._popupY + root._popupSlide
        width: Math.max(root.width, root.minPopupWidth)
        height: Math.round(_listChrome + _listViewportH)
        padding: 0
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
        onOpened: {
            root._syncSearchField(root.searchText);
            root._focusSearch();
        }
        onAboutToHide: {
            root._popupOpen = false;
            if ((root._popupBody && root._popupBody.activeFocus) || popup.activeFocus)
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
            if (root.clearSearchOnClose && root.searchText.length > 0)
                root._setSearchText("");
            if (root._popupHeldFocus && root._keyboardFocus) {
                root._popupHeldFocus = false;
                trigger.forceActiveFocus(Qt.TabFocusReason);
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
                    PopupBody {
                        searchFieldRef: searchField
                        listColRef: listCol
                        rowRepeaterRef: rowRepeater
                        popupFlickRef: popupFlick
                        popupWheelRef: popupWheel

                        Component.onCompleted: searchField.text = root.searchText

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: popup._searchH

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 0

                                    Input {
                                        id: searchField

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        embedded: true
                                        showSearchGlyph: true
                                        size: Input.SM
                                        placeholderText: root.searchPlaceholderText
                                        clearable: true
                                        selectAllOnFocus: false

                                        onTextChanged: root._setSearchText(text)
                                        onKeyPressed: event => {
                                            if (event.key === Qt.Key_Down) {
                                                root._stepHighlight(1);
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Up) {
                                                root._stepHighlight(-1);
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                                if (root._highlightedRow >= 0)
                                                    root._activateRow(root._highlightedRow);
                                                event.accepted = true;
                                            } else if (event.key === Qt.Key_Escape) {
                                                popup.close();
                                                trigger.forceActiveFocus(Qt.MouseFocusReason);
                                                event.accepted = true;
                                            } else if (searchField.text.length === 0 && event.key === Qt.Key_Home) {
                                                root._highlightedRow = root._firstSelectableRow();
                                                root._ensureHighlightedVisible();
                                                event.accepted = true;
                                            } else if (searchField.text.length === 0 && event.key === Qt.Key_End) {
                                                root._highlightedRow = root._lastSelectableRow();
                                                root._ensureHighlightedVisible();
                                                event.accepted = true;
                                            }
                                        }
                                    }

                                    Spinner {
                                        visible: root.loading
                                        Layout.preferredWidth: 18
                                        Layout.preferredHeight: 18
                                        size: Spinner.XS
                                        tone: Spinner.Muted
                                        running: root.loading && root._popupOpen
                                    }
                                }
                            }

                            Divider {
                                Layout.fillWidth: true
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.margins: 4

                                Text {
                                    anchors.centerIn: parent
                                    visible: !root._hasDisplayResults && !root.loading
                                    text: root.emptyText
                                    color: Theme.placeholderTextColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeSmall
                                    renderType: Text.QtRendering
                                }

                                Row {
                                    anchors.centerIn: parent
                                    visible: !root._hasDisplayResults && root.loading
                                    spacing: 8

                                    Spinner {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: Spinner.XS
                                        tone: Spinner.Muted
                                        running: parent.visible && root._popupOpen
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: qsTr("Loading...")
                                        color: Theme.mutedTextColor
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        renderType: Text.QtRendering
                                    }
                                }

                                Flickable {
                                    id: popupFlick

                                    anchors.fill: parent
                                    visible: root._hasDisplayResults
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
                                            id: rowRepeater

                                            model: root._rowModels
                                            delegate: EntryRow {}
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

                            Divider {
                                Layout.fillWidth: true
                                visible: root._showMultiFooter
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredHeight: popup._footerH
                                visible: root._showMultiFooter

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10

                                    Text {
                                        text: root.maxSelections > 0
                                            ? qsTr("%1 / %2 selected").arg(root.selectedCount).arg(root.maxSelections)
                                            : qsTr("%1 selected").arg(root.selectedCount)
                                        color: Theme.placeholderTextColor
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeMicro
                                        renderType: Text.QtRendering
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: qsTr("Clear")
                                        color: footerClearArea.containsMouse ? Theme.textColor : Theme.mutedTextColor
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeMicro
                                        font.weight: Font.Medium
                                        renderType: Text.QtRendering

                                        MouseArea {
                                            id: footerClearArea

                                            anchors.fill: parent
                                            anchors.margins: -4
                                            visible: root._showMultiFooter
                                            enabled: visible
                                            hoverEnabled: true
                                            cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.clear()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
