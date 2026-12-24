pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Data table driven by declarative TableColumn children and plain JS row objects.
 * Features mirror shadcn/ui Data Table: sorting, column resizing, column visibility, pagination,
 * row selection with checkbox column and select-all, row actions, and empty state slots */
Item {
    id: root

    enum SelectionMode {
        None,
        Single,
        Multiple
    }

    enum Size {
        SM,
        MD
    }

    property var rows: []
    property int selectionMode: Table.SelectionMode.None
    property int selectedRow: -1
    property var selectedRows: []
    property int size: Table.MD
    property bool striped: false
    property bool showHeader: true
    property bool showBorders: true
    property bool showRowDividers: true
    property bool showColumnDividers: false
    property bool showCheckboxColumn: false
    property bool sortable: false
    property string sortKey: ""
    property bool sortDescending: false
    // Map of column key -> case-insensitive contains filter text
    property var columnFilters: ({})
    property bool paginated: false
    property int pageSize: 10
    property int currentPage: 0
    property bool rowClickable: false
    property bool keyboardNavigation: true
    property bool animatedSelection: true
    property real horizontalPadding: Theme.spacingMedium
    property string emptyText: qsTr("No data")
    property string emptyDescription: ""
    property Component emptyTemplate: null

    default property list<TableColumn> columns

    readonly property int rowCount: root.rows ? root.rows.length : 0
    readonly property int filteredRowCount: root._filteredRows.length
    readonly property int columnCount: root.columns.length
    readonly property int pageCount: root.paginated ? Math.max(1, Math.ceil(root._filteredRows.length / Math.max(1, root.pageSize))) : 1
    readonly property bool hasSelection: root.selectionMode === Table.SelectionMode.Multiple
        ? root.selectedRows.length > 0 : root.selectedRow >= 0
    readonly property int selectionCount: root.selectionMode === Table.SelectionMode.Multiple
        ? root.selectedRows.length : (root.selectedRow >= 0 ? 1 : 0)
    readonly property int _selectedVisibleCount: {
        const page = root._pageRows;
        let n = 0;
        for (let i = 0; i < page.length; ++i) {
            if (root.selectedRows.indexOf(page[i]) >= 0)
                n += 1;
        }
        return n;
    }
    readonly property bool allVisibleSelected: root.selectionMode === Table.SelectionMode.Multiple
        && root._pageRows.length > 0 && root._selectedVisibleCount === root._pageRows.length
    readonly property bool someVisibleSelected: root.selectionMode === Table.SelectionMode.Multiple
        && root._selectedVisibleCount > 0 && root._selectedVisibleCount < root._pageRows.length
    readonly property var visibleKeys: root._hiddenKeys.length === 0
        ? root.columns.map(c => c.key).filter(k => k.length > 0)
        : root.columns.map(c => c.key).filter(k => k.length > 0 && root._hiddenKeys.indexOf(k) < 0)
    readonly property var hiddenKeys: root._hiddenKeys

    signal rowClicked(int row, var data)
    signal rowDoubleClicked(int row, var data)
    signal rowHovered(int row, var data)
    signal selectionChanged(int row, var data)
    signal sortRequested(string key, bool descending)
    signal columnResized(string key, real width)
    signal columnVisibilityChanged(string key, bool visible)
    signal pageNavigated(int page)
    signal pageSizeSelected(int size)

    property int _focusRow: -1
    property bool _keyboardFocus: false
    property int _anchorRow: -1
    property var _columnOverrides: ({})
    property int _resizeIndex: -1
    property real _resizeStartSceneX: 0
    property real _resizeStartWidth: 0
    property int _resizePairIndex: -1
    property real _resizePairStartWidth: 0
    property var _resizePrevOverrides: ({})
    property bool _resizeDirty: false
    property var _hiddenKeys: []
    property int _hoverRow: -1

    readonly property int _rowHeight: root.size === Table.SM ? 28 : 34
    readonly property int _headerHeight: root.size === Table.SM ? 28 : 32
    readonly property int _paginationHeight: 44
    readonly property int _fontSize: root.size === Table.SM ? Theme.fontSizeSmall : Theme.fontSizeMedium
    readonly property int _checkboxColWidth: 34
    readonly property real _borderInset: root.showBorders ? Theme.hairlineWidth : 0

    readonly property color _headerFill: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.035)
        : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.025)
    readonly property color _headerTextColor: Theme.mutedTextColor
    readonly property color _dividerColor: Theme.hairline
    readonly property color _stripeFill: Theme.withAlpha(Theme.overlayTint, 0.018)
    readonly property color _hoverFill: Theme.fillFaint
    readonly property color _selectedFill: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.07)
        : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.05)
    readonly property color _selectedHoverFill: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.095)
        : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.075)
    readonly property color _focusRingFill: Theme.withAlpha(Theme.accentColor, Theme.isDark ? 0.06 : 0.045)

    // Visible source-row indices after filtering, sorting, and pagination
    readonly property var _filteredRows: root._buildFiltered()
    readonly property var _pageRows: {
        if (!root.paginated)
            return root._filteredRows;
        const start = Math.min(root.currentPage, root.pageCount - 1) * Math.max(1, root.pageSize);
        const end = Math.min(root._filteredRows.length, start + Math.max(1, root.pageSize));
        return root._filteredRows.slice(start, end);
    }
    readonly property var _viewRows: root._pageRows
    readonly property var _layout: root._computeLayout()

    readonly property real _totalWidth: {
        const widths = root._layout;
        let sum = 0;
        for (let i = 0; i < widths.length; ++i)
            sum += widths[i];
        return sum;
    }

    implicitWidth: 360
    implicitHeight: (root.showHeader ? root._headerHeight : 0)
        + Math.max(root._viewRows.length, 1) * (root._viewRows.length > 0 ? root._rowHeight : 120)
        + (root.paginated ? root._paginationHeight : 0)
        + root._borderInset * 2
    activeFocusOnTab: root.enabled && root.keyboardNavigation
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.Table
    Accessible.name: qsTr("Table with %1 rows").arg(root.rowCount)

    function _buildFiltered(): var {
        const src = root.rows ? root.rows : [];
        const order = [];
        const activeFilters = [];
        for (const key in root.columnFilters) {
            const text = root.columnFilters[key];
            if (text !== undefined && text !== null && String(text).trim().length > 0)
                activeFilters.push({ col: root._columnByKey(key), key: key, needle: String(text).trim().toLowerCase() });
        }
        for (let i = 0; i < src.length; ++i) {
            let match = true;
            for (let f = 0; f < activeFilters.length; ++f) {
                const af = activeFilters[f];
                const raw = af.col ? af.col.cellText(src[i], i) : String(src[i] && src[i][af.key] !== undefined ? src[i][af.key] : "");
                if (raw.toLowerCase().indexOf(af.needle) < 0) {
                    match = false;
                    break;
                }
            }
            if (match)
                order.push(i);
        }
        if (root.sortKey.length === 0)
            return order;
        const col = root._columnByKey(root.sortKey);
        const dir = root.sortDescending ? -1 : 1;
        order.sort((a, b) => {
            const va = col ? col.rawValue(src[a]) : src[a][root.sortKey];
            const vb = col ? col.rawValue(src[b]) : src[b][root.sortKey];
            if (col)
                return col.compare(va, vb, src[a], src[b]) * dir;
            if (va === vb)
                return 0;
            if (va === undefined || va === null)
                return dir;
            if (vb === undefined || vb === null)
                return -dir;
            if (typeof va === "number" && typeof vb === "number")
                return (va - vb) * dir;
            return String(va).localeCompare(String(vb), undefined, { numeric: true, sensitivity: "base" }) * dir;
        });
        return order;
    }

    // Widths are returned for every declared column index so hidden state never changes indices
    function _computeLayout(): var {
        const avail = Math.max(0, root.width - root._borderInset * 2
            - (root.showCheckboxColumn ? root._checkboxColWidth : 0));
        const widths = [];
        let fixedSum = 0;
        let weightSum = 0;
        for (let i = 0; i < root.columns.length; ++i) {
            const col = root.columns[i];
            if (root._hiddenKeys.indexOf(col.key) >= 0) {
                widths.push(0);
                continue;
            }
            const override = root._columnOverrides[col.key];
            if (typeof override === "number") {
                const w = Math.max(col.minWidth, Math.min(col.maxWidth, override));
                widths.push(w);
                fixedSum += w;
            } else if (col.width > 0) {
                const w = Math.max(col.minWidth, Math.min(col.maxWidth, col.width));
                widths.push(w);
                fixedSum += w;
            } else {
                widths.push(-1);
                weightSum += col._weight;
            }
        }
        const flexible = Math.max(0, avail - fixedSum);
        for (let i = 0; i < widths.length; ++i) {
            if (widths[i] >= 0)
                continue;
            const col = root.columns[i];
            const w = weightSum > 0 ? flexible * (col._weight / weightSum) : 0;
            widths[i] = Math.max(col.minWidth, Math.min(col.maxWidth, w));
        }
        return widths;
    }

    function _columnByKey(key: string): TableColumn {
        for (let i = 0; i < root.columns.length; ++i) {
            if (root.columns[i].key === key)
                return root.columns[i];
        }
        return null;
    }

    function _columnLeftEdge(index: int): real {
        let edge = root.showCheckboxColumn && root.selectionMode === Table.SelectionMode.Multiple
            ? root._checkboxColWidth : 0;
        for (let i = 0; i < index && i < root.columns.length; ++i) {
            if (root._hiddenKeys.indexOf(root.columns[i].key) < 0)
                edge += root._layout[i];
        }
        return edge;
    }

    function _columnRightEdge(index: int): real {
        return root._columnLeftEdge(index) + (index >= 0 && index < root.columns.length ? root._layout[index] : 0);
    }

    // Next visible column after index, or -1 when trailing
    function _nextVisibleColumn(index: int): int {
        for (let i = index + 1; i < root.columns.length; ++i) {
            if (root._hiddenKeys.indexOf(root.columns[i].key) < 0)
                return i;
        }
        return -1;
    }


    function _columnIndexOf(key: string): int {
        for (let i = 0; i < root.columns.length; ++i) {
            if (root.columns[i].key === key)
                return i;
        }
        return -1;
    }

    function isSelected(rowIndex: int): bool {
        if (root.selectionMode === Table.SelectionMode.Multiple)
            return root.selectedRows.indexOf(rowIndex) >= 0;
        return root.selectedRow === rowIndex;
    }

    function isColumnVisible(key: string): bool {
        return root._hiddenKeys.indexOf(key) < 0;
    }

    function setColumnVisible(key: string, visible: bool) {
        const idx = root._hiddenKeys.indexOf(key);
        if (visible && idx >= 0) {
            const next = root._hiddenKeys.slice();
            next.splice(idx, 1);
            root._hiddenKeys = next;
            root.columnVisibilityChanged(key, true);
        } else if (!visible && idx < 0) {
            const next = root._hiddenKeys.slice();
            next.push(key);
            root._hiddenKeys = next;
            root.columnVisibilityChanged(key, false);
        }
    }

    function toggleColumnVisible(key: string) {
        root.setColumnVisible(key, !root.isColumnVisible(key));
    }

    function selectRow(rowIndex: int) {
        if (root.selectionMode === Table.SelectionMode.None)
            return;
        if (rowIndex < 0 || rowIndex >= root.rowCount) {
            root.clearSelection();
            return;
        }
        if (root.selectionMode === Table.SelectionMode.Single) {
            if (root.selectedRow !== rowIndex) {
                root.selectedRow = rowIndex;
                root.selectionChanged(rowIndex, root.rows[rowIndex]);
            }
            return;
        }
        root._anchorRow = rowIndex;
        root.selectedRows = [rowIndex];
        root.selectionChanged(rowIndex, root.rows[rowIndex]);
    }

    function clearSelection() {
        if (root.selectionMode === Table.SelectionMode.Multiple) {
            if (root.selectedRows.length > 0) {
                root.selectedRows = [];
                root._anchorRow = -1;
                root.selectionChanged(-1, undefined);
            }
            return;
        }
        if (root.selectedRow !== -1) {
            root.selectedRow = -1;
            root._anchorRow = -1;
            root.selectionChanged(-1, undefined);
        }
    }

    function toggleRowSelection(rowIndex: int) {
        if (root.selectionMode === Table.SelectionMode.None)
            return;
        if (root.selectionMode === Table.SelectionMode.Single) {
            root.selectRow(root.selectedRow === rowIndex ? -1 : rowIndex);
            return;
        }
        const next = root.selectedRows.slice();
        const pos = next.indexOf(rowIndex);
        if (pos >= 0)
            next.splice(pos, 1);
        else
            next.push(rowIndex);
        next.sort((a, b) => a - b);
        root._anchorRow = rowIndex;
        root.selectedRows = next;
        root.selectionChanged(rowIndex, root.rows[rowIndex]);
    }

    function toggleAllVisibleSelection() {
        if (root.selectionMode !== Table.SelectionMode.Multiple)
            return;
        const page = root._pageRows;
        if (root.allVisibleSelected) {
            const next = root.selectedRows.filter(i => page.indexOf(i) < 0);
            root.selectedRows = next;
        } else {
            const set = {};
            for (let i = 0; i < root.selectedRows.length; ++i)
                set[root.selectedRows[i]] = true;
            for (let j = 0; j < page.length; ++j)
                set[page[j]] = true;
            const next = [];
            for (const k in set)
                next.push(Number(k));
            next.sort((a, b) => a - b);
            root.selectedRows = next;
        }
        root.selectionChanged(-1, undefined);
    }

    function toggleSort(key: string) {
        if (root.sortKey === key) {
            if (root.sortDescending) {
                root.sortKey = "";
                root.sortDescending = false;
            } else {
                root.sortDescending = true;
            }
        } else {
            root.sortKey = key;
            root.sortDescending = false;
        }
        root.currentPage = 0;
        root.sortRequested(root.sortKey, root.sortDescending);
    }

    function setSort(key: string, descending: bool) {
        root.sortKey = key;
        root.sortDescending = descending;
        root.currentPage = 0;
        root.sortRequested(root.sortKey, root.sortDescending);
    }

    function nextPage() {
        if (!root.paginated || root.currentPage >= root.pageCount - 1)
            return;
        root.currentPage += 1;
        root.pageNavigated(root.currentPage);
    }

    function previousPage() {
        if (!root.paginated || root.currentPage <= 0)
            return;
        root.currentPage -= 1;
        root.pageNavigated(root.currentPage);
    }

    function setPage(page: int) {
        if (!root.paginated)
            return;
        const clamped = Math.max(0, Math.min(root.pageCount - 1, page));
        if (root.currentPage === clamped)
            return;
        root.currentPage = clamped;
        root.pageNavigated(root.currentPage);
    }

    function setPageSize(size: int) {
        const next = Math.max(1, size);
        if (root.pageSize === next)
            return;
        root.pageSize = next;
        root.currentPage = 0;
        root.pageSizeSelected(next);
    }

    function setColumnWidth(key: string, width: real) {
        const col = root._columnByKey(key);
        if (!col)
            return;
        const next = {};
        for (const k in root._columnOverrides)
            next[k] = root._columnOverrides[k];
        next[key] = Math.max(col.minWidth, Math.min(col.maxWidth, width));
        root._columnOverrides = next;
    }

    function resetColumnWidths() {
        root._columnOverrides = {};
    }

    function setColumnFilter(key: string, text: string) {
        const next = {};
        for (const k in root.columnFilters)
            next[k] = root.columnFilters[k];
        if (text.length === 0)
            delete next[key];
        else
            next[key] = text;
        root.columnFilters = next;
        root.currentPage = 0;
    }

    function clearFilters() {
        root.columnFilters = ({});
        root.currentPage = 0;
    }

    function _selectAt(viewIndex: int, modifiers: int) {
        if (root.selectionMode === Table.SelectionMode.None)
            return;
        const srcIdx = root._viewRows[viewIndex];
        if (srcIdx === undefined)
            return;
        if (root.selectionMode === Table.SelectionMode.Single) {
            root.selectRow(srcIdx);
            return;
        }
        const toggle = (modifiers & (Qt.ControlModifier | Qt.MetaModifier)) !== 0;
        const range = (modifiers & Qt.ShiftModifier) !== 0 && root._anchorRow >= 0;
        let next;
        if (range) {
            const anchorView = root._viewRows.indexOf(root._anchorRow);
            if (anchorView >= 0) {
                const lo = Math.min(anchorView, viewIndex);
                const hi = Math.max(anchorView, viewIndex);
                next = [];
                for (let i = lo; i <= hi; ++i)
                    next.push(root._viewRows[i]);
                next.sort((a, b) => a - b);
                root.selectedRows = next;
                root.selectionChanged(srcIdx, root.rows[srcIdx]);
                return;
            }
        }
        if (toggle) {
            next = root.selectedRows.slice();
            const pos = next.indexOf(srcIdx);
            if (pos >= 0)
                next.splice(pos, 1);
            else
                next.push(srcIdx);
            next.sort((a, b) => a - b);
        } else {
            next = [srcIdx];
        }
        root._anchorRow = srcIdx;
        root.selectedRows = next;
        root.selectionChanged(srcIdx, root.rows[srcIdx]);
    }

    function _scrollToRow(viewIndex: int) {
        if (viewIndex < 0)
            return;
        const top = viewIndex * root._rowHeight;
        const bottom = top + root._rowHeight;
        if (top < bodyFlick.contentY) {
            vWheel.stop();
            bodyFlick.contentY = Math.max(0, top);
        } else if (bottom > bodyFlick.contentY + bodyFlick.height) {
            vWheel.stop();
            bodyFlick.contentY = Math.min(Math.max(0, bodyFlick.contentHeight - bodyFlick.height), bottom - bodyFlick.height);
        }
    }

    function _beginResize(index: int, sceneX: real) {
        root._resizeIndex = index;
        root._resizeStartSceneX = sceneX;
        root._resizeStartWidth = root._layout[index];
        root._resizePairIndex = root._nextVisibleColumn(index);
        root._resizePairStartWidth = root._resizePairIndex >= 0 ? root._layout[root._resizePairIndex] : 0;
        root._resizePrevOverrides = {};
        for (const k in root._columnOverrides)
            root._resizePrevOverrides[k] = root._columnOverrides[k];
        root._resizeDirty = false;
    }

    function _updateResize(sceneX: real) {
        if (root._resizeIndex < 0)
            return;
        const col = root.columns[root._resizeIndex];
        if (!col)
            return;
        let minW = col.minWidth;
        let maxW = col.maxWidth;
        const pairIdx = root._resizePairIndex;
        if (pairIdx >= 0) {
            const pairCol = root.columns[pairIdx];
            const pairTotal = root._resizeStartWidth + root._resizePairStartWidth;
            maxW = Math.min(maxW, pairTotal - pairCol.minWidth);
            minW = Math.max(minW, pairTotal - pairCol.maxWidth);
        }
        const raw = root._resizeStartWidth + sceneX - root._resizeStartSceneX;
        const width = Math.max(minW, Math.min(maxW, raw));
        const next = {};
        for (const k in root._resizePrevOverrides)
            next[k] = root._resizePrevOverrides[k];
        next[col.key] = width;
        // Shrink or grow the following column in lockstep so the divider tracks the pointer while the remaining columns keep their positions
        if (pairIdx >= 0) {
            const pairCol = root.columns[pairIdx];
            next[pairCol.key] = root._resizeStartWidth + root._resizePairStartWidth - width;
        }
        root._columnOverrides = next;
        root._resizeDirty = true;
    }

    function _endResize(canceled: bool) {
        const idx = root._resizeIndex;
        if (idx < 0)
            return;
        root._resizeIndex = -1;
        root._resizePairIndex = -1;
        if (canceled) {
            root._columnOverrides = root._resizePrevOverrides;
            root._resizeDirty = false;
            return;
        }
        if (root._resizeDirty && idx < root.columns.length)
            root.columnResized(root.columns[idx].key, root._layout[idx]);
        root._resizeDirty = false;
    }

    property int _lastFocusReason: Qt.OtherFocusReason

    onActiveFocusChanged: {
        if (!activeFocus) {
            root._keyboardFocus = false;
        } else {
            root._keyboardFocus = root._lastFocusReason !== Qt.MouseFocusReason;
            root._lastFocusReason = Qt.OtherFocusReason;
        }
    }

    onCurrentPageChanged: {
        if (root.currentPage !== Math.max(0, Math.min(root.pageCount - 1, root.currentPage)))
            root.currentPage = Math.max(0, Math.min(root.pageCount - 1, root.currentPage));
    }

    onRowsChanged: {
        if (root._focusRow >= root._viewRows.length)
            root._focusRow = root._viewRows.length - 1;
        if (root.selectedRow >= root.rowCount)
            root.selectedRow = -1;
        if (root._anchorRow >= root.rowCount)
            root._anchorRow = -1;
        if (root.selectedRows.length > 0) {
            const next = [];
            for (let i = 0; i < root.selectedRows.length; ++i) {
                if (root.selectedRows[i] < root.rowCount)
                    next.push(root.selectedRows[i]);
            }
            if (next.length !== root.selectedRows.length)
                root.selectedRows = next;
        }
    }

    Keys.onUpPressed: event => {
        if (!root.enabled || root._viewRows.length === 0)
            return;
        root._focusRow = Math.max(0, root._focusRow - 1);
        root._scrollToRow(root._focusRow);
        event.accepted = true;
    }

    Keys.onDownPressed: event => {
        if (!root.enabled || root._viewRows.length === 0)
            return;
        root._focusRow = Math.min(root._viewRows.length - 1, root._focusRow + 1);
        root._scrollToRow(root._focusRow);
        event.accepted = true;
    }

    Keys.onReturnPressed: event => {
        if (!root.enabled || root._focusRow < 0 || root._focusRow >= root._viewRows.length)
            return;
        if (root.selectionMode === Table.SelectionMode.Single)
            root._selectAt(root._focusRow, 0);
        const srcIdx = root._viewRows[root._focusRow];
        root.rowClicked(srcIdx, root.rows[srcIdx]);
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.enabled || root._focusRow < 0 || root._focusRow >= root._viewRows.length)
            return;
        if (root.selectionMode === Table.SelectionMode.Single)
            root._selectAt(root._focusRow, 0);
        const srcIdx = root._viewRows[root._focusRow];
        root.rowClicked(srcIdx, root.rows[srcIdx]);
        event.accepted = true;
    }

    Keys.onSpacePressed: event => {
        if (!root.enabled || root._focusRow < 0 || root._focusRow >= root._viewRows.length)
            return;
        root._selectAt(root._focusRow, root.selectionMode === Table.SelectionMode.Multiple ? Qt.ControlModifier : 0);
        event.accepted = true;
    }

    Keys.onPressed: event => {
        if (!root.enabled || root._viewRows.length === 0)
            return;
        const page = Math.max(1, Math.floor(bodyFlick.height / root._rowHeight));
        if (event.key === Qt.Key_Home) {
            root._focusRow = 0;
        } else if (event.key === Qt.Key_End) {
            root._focusRow = root._viewRows.length - 1;
        } else if (event.key === Qt.Key_PageDown) {
            root._focusRow = Math.min(root._viewRows.length - 1, root._focusRow + page);
        } else if (event.key === Qt.Key_PageUp) {
            root._focusRow = Math.max(0, root._focusRow - page);
        } else {
            return;
        }
        root._scrollToRow(root._focusRow);
        event.accepted = true;
    }

    SurfacePlate {
        anchors.fill: parent
        visible: root.showBorders
        radius: Theme.radiusMedium
        fillColor: Theme.surfaceColor
        borderColor: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.11 : 0.12)
        topSheen: Theme.isDark
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root._keyboardFocus && root.activeFocus
        antialiasing: true
        color: "transparent"
        border.width: 2
        border.color: Theme.accentBorderColor
        radius: Theme.radiusMedium + 2.5
    }

    Item {
        id: headerViewport

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root._borderInset
        anchors.rightMargin: root._borderInset
        anchors.topMargin: root._borderInset
        height: root.showHeader ? root._headerHeight : 0
        visible: root.showHeader
        clip: true

        Rectangle {
            anchors.fill: parent
            color: root._headerFill
        }

        Row {
            id: headerRow

            x: -bodyFlick.contentX
            height: parent.height

            Item {
                visible: root.showCheckboxColumn && root.selectionMode === Table.SelectionMode.Multiple
                width: visible ? root._checkboxColWidth : 0
                height: headerRow.height

                Checkbox {
                    id: headerCheckbox

                    anchors.centerIn: parent
                    size: Checkbox.SM
                    onClicked: root.toggleAllVisibleSelection()

                    Binding {
                        target: headerCheckbox
                        property: "checked"
                        value: root.allVisibleSelected
                        restoreMode: Binding.RestoreNone
                    }

                    Binding {
                        target: headerCheckbox
                        property: "indeterminate"
                        value: root.someVisibleSelected
                        restoreMode: Binding.RestoreNone
                    }

                }
            }

            Repeater {
                model: root.columns.length

                Item {
                    id: headerCell

                    required property int index

                    readonly property TableColumn col: root.columns[headerCell.index]
                    readonly property bool isSorted: root.sortKey === headerCell.col.key && root.sortKey.length > 0
                    readonly property bool hidden: root._hiddenKeys.indexOf(headerCell.col.key) >= 0

                    visible: !headerCell.hidden
                    width: headerCell.hidden ? 0 : root._layout[headerCell.index]
                    height: headerRow.height

                    HoverHandler {
                        id: headerHover

                        enabled: headerCell.col.sortable
                        cursorShape: headerCell.col.sortable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.rightMargin: headerCell.col.resizable ? 7 : 0
                        enabled: headerCell.col.sortable
                        onClicked: root.toggleSort(headerCell.col.key)
                    }

                    Loader {
                        id: headerLoader

                        visible: headerCell.col.headerTemplate !== null
                        anchors.fill: parent
                        anchors.leftMargin: root.horizontalPadding
                        anchors.rightMargin: root.horizontalPadding

                        property TableColumn headerColumn: headerCell.col
                        property bool sorted: headerCell.isSorted
                        property bool descending: root.sortDescending
                        property int sortState: headerCell.isSorted ? (root.sortDescending ? 2 : 1) : 0

                        Component.onCompleted: {
                            if (headerCell.col.headerTemplate !== null)
                                sourceComponent = headerCell.col.headerTemplate;
                        }
                        onHeaderColumnChanged: if (headerCell.col.headerTemplate !== null) sourceComponent = headerCell.col.headerTemplate

                        onLoaded: {
                            if (!item)
                                return;
                            if ("column" in item)
                                item.column = headerLoader.headerColumn;
                            if ("sorted" in item)
                                item.sorted = Qt.binding(() => headerLoader.sorted);
                            if ("sortState" in item)
                                item.sortState = Qt.binding(() => headerLoader.sortState);
                        }
                    }

                    Text {
                        visible: headerCell.col.headerTemplate === null
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: headerCell.isSorted ? sortGlyph.left : parent.right
                        anchors.leftMargin: root.horizontalPadding
                        anchors.rightMargin: headerCell.isSorted ? 4 : (headerCell.col.resizable ? 10 : root.horizontalPadding)
                        horizontalAlignment: headerCell.col.alignment
                        text: headerCell.col.title
                        color: headerCell.isSorted ? Theme.textColor : root._headerTextColor
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Medium
                        renderType: Text.QtRendering
                    }

                    MicroGlyph {
                        id: sortGlyph

                        visible: headerCell.col.headerTemplate === null && (headerCell.isSorted || headerCell.col.sortable)
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: headerCell.col.resizable ? 11 : root.horizontalPadding
                        kind: headerCell.isSorted ? MicroGlyph.ChevronDown : MicroGlyph.Sort
                        size: 12
                        color: headerCell.isSorted ? Theme.accentTextColor
                            : Theme.withAlpha(Theme.placeholderTextColor, headerHover.hovered ? 0.9 : 0.45)
                        rotation: headerCell.isSorted && !root.sortDescending ? 180 : 0
                    }
                }
            }
        }

        /* Dedicated resize overlay sits above every header cell so both halves of the column boundary are grabbable
         * regardless of adjacent cell paint order */
        Item {
            anchors.fill: parent
            z: 10

            Repeater {
                model: root.columns.length

                Item {
                    id: resizeCell

                    required property int index

                    readonly property TableColumn col: root.columns[resizeCell.index]
                    readonly property bool hidden: root._hiddenKeys.indexOf(resizeCell.col.key) >= 0

                    visible: !resizeCell.hidden && resizeCell.col.resizable
                    x: root._columnRightEdge(resizeCell.index) - 5 - bodyFlick.contentX
                    y: 0
                    width: 11
                    height: parent.height

                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.hairlineWidth
                        height: Math.max(0, parent.height - 12)
                        color: resizeHandle.containsMouse || root._resizeIndex === resizeCell.index
                            ? Theme.accentBorderColor
                            : Theme.hairline
                    }

                    MouseArea {
                        id: resizeHandle

                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        hoverEnabled: true
                        cursorShape: Qt.SplitHCursor
                        preventStealing: true

                        // Scene coordinates stay constant while the column width changes under the pointer
                        onPressed: mouse => root._beginResize(resizeCell.index, resizeHandle.mapToItem(null, mouse.x, 0).x)
                        onPositionChanged: mouse => {
                            if (pressed)
                                root._updateResize(resizeHandle.mapToItem(null, mouse.x, 0).x);
                        }
                        onReleased: root._endResize(false)
                        onCanceled: root._endResize(true)
                    }
                }
            }
        }

        Rectangle {
            visible: root.showRowDividers
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Theme.hairlineWidth
            color: root._dividerColor
        }
    }

    Item {
        id: bodyViewport

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerViewport.bottom
        anchors.bottom: paginationBar.top
        anchors.leftMargin: root._borderInset
        anchors.rightMargin: root._borderInset
        clip: true

        Flickable {
            id: bodyFlick

            anchors.fill: parent
            clip: true
            interactive: false
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: Math.max(width, root._totalWidth + (root.showCheckboxColumn ? root._checkboxColWidth : 0))
            contentHeight: rowsColumn.height

            SmoothWheelHandler {
                id: vWheel

                flickable: bodyFlick
                chainToParent: false
            }

            SmoothWheelHandler {
                id: hWheel

                flickable: bodyFlick
                orientation: Qt.Horizontal
                chainToParent: false
            }

            Column {
                id: rowsColumn

                width: bodyFlick.contentWidth

                Repeater {
                    id: rowRepeater

                    // Count-only model keeps delegates alive across sorts and filters so bindings update in place
                    model: root._viewRows.length

                    Item {
                        id: dataRow

                        required property int index

                        readonly property int sourceIndex: root._viewRows[dataRow.index]
                        readonly property var rowData: root.rows ? root.rows[dataRow.sourceIndex] : undefined
                        readonly property bool selected: root.isSelected(dataRow.sourceIndex)
                        readonly property bool focusedRow: root._keyboardFocus && root._focusRow === dataRow.index

                        width: rowsColumn.width
                        height: root._rowHeight

                        Rectangle {
                            anchors.fill: parent
                            color: {
                                if (dataRow.selected)
                                    return rowMouse.containsMouse ? root._selectedHoverFill : root._selectedFill;
                                if (rowMouse.containsMouse && root.enabled)
                                    return root._hoverFill;
                                if (root.striped && dataRow.index % 2 === 1)
                                    return root._stripeFill;
                                return "transparent";
                            }

                            Behavior on color {
                                enabled: root.animatedSelection && !Theme.paletteTransitioning
                                ColorAnimation {
                                    duration: Theme.durationFast
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }

                        Rectangle {
                            visible: dataRow.focusedRow
                            anchors.fill: parent
                            color: dataRow.selected ? "transparent" : root._focusRingFill
                            border.width: 1
                            border.color: Theme.accentBorderColor
                        }

                        Rectangle {
                            visible: root.showRowDividers && dataRow.index < root._viewRows.length - 1
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: Theme.hairlineWidth
                            color: root._dividerColor
                        }

                        MouseArea {
                            id: rowMouse

                            anchors.fill: parent
                            enabled: root.enabled
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: (root.selectionMode === Table.SelectionMode.Single || root.rowClickable)
                                ? Qt.PointingHandCursor : Qt.ArrowCursor

                            onEntered: {
                                root._hoverRow = dataRow.index;
                                root.rowHovered(dataRow.sourceIndex, dataRow.rowData);
                            }
                            onExited: {
                                if (root._hoverRow === dataRow.index)
                                    root._hoverRow = -1;
                            }

                            onClicked: mouse => {
                                root._focusRow = dataRow.index;
                                if (root.keyboardNavigation) {
                                    root._lastFocusReason = Qt.MouseFocusReason;
                                    root._keyboardFocus = false;
                                    root.forceActiveFocus(Qt.MouseFocusReason);
                                }
                                // Multiple selection is checkbox-driven only; row clicks just report
                                if (root.selectionMode === Table.SelectionMode.Single)
                                    root._selectAt(dataRow.index, mouse.modifiers);
                                if (root.rowClickable || root.selectionMode !== Table.SelectionMode.None)
                                    root.rowClicked(dataRow.sourceIndex, dataRow.rowData);
                            }

                            onDoubleClicked: root.rowDoubleClicked(dataRow.sourceIndex, dataRow.rowData)
                        }

                        Item {
                            visible: root.showCheckboxColumn && root.selectionMode === Table.SelectionMode.Multiple
                            x: 0
                            width: visible ? root._checkboxColWidth : 0
                            height: dataRow.height
                            z: 3

                            Checkbox {
                                id: rowCheckbox

                                anchors.centerIn: parent
                                size: Checkbox.SM
                                onClicked: root.toggleRowSelection(dataRow.sourceIndex)

                                Binding {
                                    target: rowCheckbox
                                    property: "checked"
                                    value: dataRow.selected
                                    restoreMode: Binding.RestoreNone
                                }
                            }
                        }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: root.showCheckboxColumn && root.selectionMode === Table.SelectionMode.Multiple
                                ? root._checkboxColWidth : 0

                            Repeater {
                                model: root.columns.length

                                Item {
                                    id: cellSlot

                                    required property int index

                                    readonly property TableColumn col: root.columns[cellSlot.index]
                                    readonly property bool hidden: root._hiddenKeys.indexOf(cellSlot.col.key) >= 0

                                    visible: !cellSlot.hidden
                                    width: cellSlot.hidden ? 0 : root._layout[cellSlot.index]
                                    height: dataRow.height

                                    Loader {
                                        id: cellLoader

                                        property var cellRow: dataRow.rowData
                                        property int cellRowIndex: dataRow.index
                                        property var cellColumn: cellSlot.col
                                        property int cellColumnIndex: cellSlot.index
                                        property var cellValue: cellSlot.col.rawValue(dataRow.rowData)

                                        anchors.fill: parent
                                        anchors.leftMargin: root.horizontalPadding
                                        anchors.rightMargin: cellSlot.col.resizable ? root.horizontalPadding + 3 : root.horizontalPadding

                                        sourceComponent: cellSlot.col.cellTemplate !== null ? cellSlot.col.cellTemplate : defaultCell

                                        onLoaded: {
                                            if (!item)
                                                return;
                                            if ("value" in item)
                                                item.value = Qt.binding(() => cellLoader.cellValue);
                                            if ("row" in item)
                                                item.row = Qt.binding(() => cellLoader.cellRow);
                                            if ("rowIndex" in item)
                                                item.rowIndex = Qt.binding(() => cellLoader.cellRowIndex);
                                            if ("column" in item)
                                                item.column = Qt.binding(() => cellLoader.cellColumn);
                                            if ("columnIndex" in item)
                                                item.columnIndex = Qt.binding(() => cellLoader.cellColumnIndex);
                                        }
                                    }

                                    Component {
                                        id: defaultCell

                                        Text {
                                            property var value: undefined
                                            property var row: undefined
                                            property int rowIndex: -1
                                            property var column: null
                                            property int columnIndex: -1

                                            anchors.fill: parent
                                            verticalAlignment: Text.AlignVCenter
                                            horizontalAlignment: cellSlot.col.alignment
                                            text: cellSlot.col.cellText(row, rowIndex)
                                            color: Theme.textColor
                                            elide: cellSlot.col.elide ? Text.ElideRight : Text.ElideNone
                                            font.family: cellSlot.col.mono ? Theme.monoFontFamily : Theme.fontFamily
                                            font.pixelSize: root._fontSize
                                            renderType: Text.QtRendering
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: root.showColumnDividers
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Theme.hairlineWidth
                            color: root._dividerColor
                        }
                    }
                }
            }
        }

        ScrollRail {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            flickable: bodyFlick
            wheelHandler: vWheel
            autoHide: true
            active: root._viewRows.length > 0 && bodyFlick.contentHeight > bodyFlick.height + 2
        }

        ScrollRail {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            orientation: Qt.Horizontal
            flickable: bodyFlick
            wheelHandler: hWheel
            autoHide: true
            active: root._totalWidth + (root.showCheckboxColumn ? root._checkboxColWidth : 0) > bodyFlick.width + 2
        }

        Item {
            anchors.fill: parent
            visible: root._viewRows.length === 0

            Loader {
                anchors.fill: parent
                sourceComponent: root.emptyTemplate !== null ? root.emptyTemplate : defaultEmpty
            }

            Component {
                id: defaultEmpty

                Item {
                    anchors.fill: parent

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.spacingXS

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.emptyText
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Medium
                            renderType: Text.QtRendering
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: root.emptyDescription.length > 0
                            text: root.emptyDescription
                            color: Theme.faintTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }
                    }
                }
            }
        }
    }

    Pagination {
        id: paginationBar

        visible: root.paginated
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: root._borderInset
        anchors.rightMargin: root._borderInset
        anchors.bottomMargin: root._borderInset
        height: visible ? root._paginationHeight : 0
        z: 10

        pageCount: root.pageCount
        currentPage: root.currentPage
        pageSize: root.pageSize
        totalCount: root.filteredRowCount
        selectionCount: root.selectionCount
        fillColor: root._headerFill
        dividerColor: root._dividerColor
        textColor: root._headerTextColor

        onPageChanged: page => root.setPage(page)

        onPageSizeSelected: size => root.setPageSize(size)
    }
}
