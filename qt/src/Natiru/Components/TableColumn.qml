pragma ComponentBehavior: Bound

import QtQuick

/* Declarative column definition for Table.
 * `key` selects the property read from each row object; `width` is fixed when > 0, or flexible
 * (sharing remaining table width by `stretch`) when 0. `width: 0, stretch: 1` and negative
 * widths are interchangeable shorthand for weighted columns.
 * `sort` selects the built-in comparator: "auto" (numbers or localeCompare), "text" (case-insensitive
 * locale compare), "number", or a JS function (a, b, rowA, rowB) returning a negative/zero/positive value.
 * `cellTemplate` optionally supplies a custom cell renderer. The root item of the template may
 * declare any of `value`, `row`, `rowIndex`, `column`, and `columnIndex` as properties; Table
 * fills those that exist when the cell loads */
QtObject {
    id: root

    property string key: ""
    property string title: ""
    property real width: 0
    property real stretch: 1
    property real minWidth: 48
    property real maxWidth: Number.POSITIVE_INFINITY
    property int alignment: Qt.AlignLeft
    property bool sortable: false
    property var sort: "auto"
    property bool mono: false
    property bool elide: true
    property bool resizable: true
    property Component headerTemplate: null
    property Component cellTemplate: null
    property var formatter: null

    readonly property real _weight: Math.max(0.0001, root.width < 0 ? -root.width : root.stretch)

    function rawValue(row: var): var {
        if (row === null || row === undefined)
            return undefined;
        if (typeof row === "object" && root.key.length > 0)
            return row[root.key];
        return root.key.length > 0 ? undefined : row;
    }

    function cellText(row: var, rowIndex: int): string {
        const raw = root.rawValue(row);
        if (typeof root.formatter === "function")
            return String(root.formatter.call(root, raw === undefined ? "" : raw, row, rowIndex));
        return raw === undefined || raw === null ? "" : String(raw);
    }

    function compare(a: var, b: var, rowA: var, rowB: var): real {
        const cmp = root._compareBase(a, b, rowA, rowB);
        return cmp < 0 ? -1 : (cmp > 0 ? 1 : 0);
    }

    function _compareBase(a: var, b: var, rowA: var, rowB: var): real {
        if (typeof root.sort === "function") {
            const res = Number(root.sort.call(root, a, b, rowA, rowB));
            return isNaN(res) ? 0 : res;
        }
        if (a === b)
            return 0;
        if (a === undefined || a === null)
            return 1;
        if (b === undefined || b === null)
            return -1;
        if (root.sort === "number" || (root.sort === "auto" && typeof a === "number" && typeof b === "number")) {
            const na = Number(a);
            const nb = Number(b);
            if (!isNaN(na) && !isNaN(nb))
                return na - nb;
        }
        return String(a).localeCompare(String(b), undefined, { numeric: true, sensitivity: "base" });
    }
}
