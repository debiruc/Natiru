pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Natiru.Core

/* Shared month-navigation bar and animated 7-column day grid used by DatePicker and DateRangePicker */
Item {
    id: root

    property int viewYear: 2026
    property int viewMonth: 0
    property int todayYear: 2026
    property int todayMonth: 0
    property string todayIso: ""
    property bool rangeMode: false
    property string startIso: ""
    property string endIso: ""
    property bool selectingEnd: false
    property string minDate: ""
    property string maxDate: ""
    property var markedDates: []
    property color surfaceColor: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor

    signal dayClicked(string iso)
    signal monthChanged(int year, int month)

    property string _hoverIso: ""
    property string _focusIso: ""
    property bool _keyboardFocus: false
    property real _gridSlideX: 0
    property real _gridOpacity: 1.0
    property real _titleOpacity: 1.0
    property int _animDir: 1

    readonly property color _rangeFill: Theme.mix(root.surfaceColor, Theme.accentColor, Theme.isDark ? 0.19 : 0.13)
    readonly property color _previewFill: Theme.mix(root.surfaceColor, Theme.textColor, Theme.isDark ? 0.08 : 0.06)
    readonly property color _cellHoverFill: Theme.mix(root.surfaceColor, Theme.textColor, Theme.isDark ? 0.09 : 0.07)

    function isoFor(year: int, month: int, day: int): string {
        const m = String(month).padStart(2, "0");
        const d = String(day).padStart(2, "0");
        return year + "-" + m + "-" + d;
    }

    function clearHover() {
        root._hoverIso = "";
    }

    function resetAnimation() {
        monthAnim.stop();
        root._gridSlideX = 0;
        root._gridOpacity = 1.0;
        root._titleOpacity = 1.0;
    }

    function _playMonthTransition(dir: int) {
        root._animDir = dir >= 0 ? 1 : -1;
        monthAnim.restart();
    }

    function stepMonth(delta: int) {
        let year = root.viewYear;
        let month = root.viewMonth + delta;
        if (month < 0) {
            month = 11;
            --year;
        } else if (month > 11) {
            month = 0;
            ++year;
        }
        const monthStart = root.isoFor(year, month + 1, 1);
        const monthEnd = root.isoFor(year, month + 1, new Date(year, month + 1, 0).getDate());
        if (delta > 0 && root.maxDate.length > 0 && monthStart > root.maxDate)
            return;
        if (delta < 0 && root.minDate.length > 0 && monthEnd < root.minDate)
            return;
        root._hoverIso = "";
        root._playMonthTransition(delta);
        root.monthChanged(year, month + 1);
    }

    function jumpToToday() {
        const curTotal = root.viewYear * 12 + root.viewMonth;
        const targetTotal = root.todayYear * 12 + root.todayMonth;
        if (curTotal === targetTotal)
            return;
        root._hoverIso = "";
        root._playMonthTransition(targetTotal > curTotal ? 1 : -1);
        root.monthChanged(root.todayYear, root.todayMonth + 1);
    }

    function _todayInMonth(): string {
        if (root.viewYear === root.todayYear && root.viewMonth === root.todayMonth)
            return root.todayIso;
        return root.isoFor(root.viewYear, root.viewMonth + 1, 1);
    }

    function _isIsoInView(iso: string): bool {
        if (iso.length !== 10)
            return false;
        return iso.slice(0, 7) === (root.viewYear + "-" + String(root.viewMonth + 1).padStart(2, "0"));
    }

    function _clampIso(iso: string): string {
        if (root.minDate.length > 0 && iso < root.minDate)
            return root.minDate;
        if (root.maxDate.length > 0 && iso > root.maxDate)
            return root.maxDate;
        return iso;
    }

    function _isoAddDays(iso: string, delta: int): string {
        const parts = iso.split("-");
        if (parts.length !== 3)
            return iso;
        const d = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]) + delta);
        return root.isoFor(d.getFullYear(), d.getMonth() + 1, d.getDate());
    }

    function _ensureFocusIso() {
        if (root._focusIso.length === 0 || !root._isIsoInView(root._focusIso)) {
            const base = root.startIso.length > 0 && root._isIsoInView(root.startIso) ? root.startIso : root._todayInMonth();
            root._focusIso = root._clampIso(base);
        }
    }

    function ensureFocusIso() {
        root._ensureFocusIso();
    }

    function _moveFocus(deltaDays: int, deltaMonths: int) {
        root._ensureFocusIso();
        let iso = root._focusIso;
        if (deltaMonths !== 0) {
            const parts = iso.split("-");
            const d = new Date(Number(parts[0]), Number(parts[1]) - 1 + deltaMonths, Math.min(Number(parts[2]), 28));
            iso = root._clampIso(root.isoFor(d.getFullYear(), d.getMonth() + 1, d.getDate()));
            const curTotal = root.viewYear * 12 + root.viewMonth;
            const targetTotal = d.getFullYear() * 12 + d.getMonth();
            if (targetTotal !== curTotal) {
                root._playMonthTransition(targetTotal > curTotal ? 1 : -1);
                root.monthChanged(d.getFullYear(), d.getMonth() + 1);
            }
        } else {
            iso = root._clampIso(root._isoAddDays(iso, deltaDays));
            const y = Number(iso.slice(0, 4));
            const m = Number(iso.slice(5, 7)) - 1;
            const curTotal = root.viewYear * 12 + root.viewMonth;
            const targetTotal = y * 12 + m;
            if (targetTotal !== curTotal) {
                root._playMonthTransition(targetTotal > curTotal ? 1 : -1);
                root.monthChanged(y, m + 1);
            }
        }
        root._focusIso = iso;
    }

    function _activateFocusedDay() {
        root._ensureFocusIso();
        if (root._focusIso.length === 0)
            return;
        const cells = root._cells;
        for (let i = 0; i < cells.length; ++i) {
            const c = cells[i];
            if (!c.blank && !c.disabled && c.iso === root._focusIso) {
                root.dayClicked(c.iso);
                return;
            }
        }
        root.dayClicked(root._focusIso);
    }

    function _buildCells(): var {
        const first = new Date(root.viewYear, root.viewMonth, 1);
        const leadingBlanks = (first.getDay() + 6) % 7;
        const daysInMonth = new Date(root.viewYear, root.viewMonth + 1, 0).getDate();
        const totalCells = Math.ceil((leadingBlanks + daysInMonth) / 7) * 7;
        const cells = [];

        const aStart = root.startIso;
        const aEnd = root.rangeMode ? root.endIso : root.startIso;
        const normStart = (aStart && aEnd && aEnd < aStart) ? aEnd : aStart;
        const normEnd = (aStart && aEnd) ? (aEnd < aStart ? aStart : aEnd) : "";
        const previewEnd = (root.rangeMode && root.selectingEnd && aStart && !aEnd
            && root._hoverIso.length > 0 && root._hoverIso !== aStart) ? root._hoverIso : "";
        const previewLow = previewEnd ? (previewEnd < aStart ? previewEnd : aStart) : "";
        const previewHigh = previewEnd ? (previewEnd < aStart ? aStart : previewEnd) : "";
        const marked = Array.isArray(root.markedDates) ? root.markedDates : [];

        for (let i = 0; i < totalCells; ++i) {
            const dayNum = i - leadingBlanks + 1;
            if (dayNum < 1 || dayNum > daysInMonth) {
                cells.push({
                    "blank": true,
                    "iso": "",
                    "day": 0,
                    "disabled": true,
                    "isToday": false,
                    "hasData": false,
                    "edge": false,
                    "inRange": false,
                    "previewRange": false,
                    "isStart": false,
                    "isEnd": false
                });
                continue;
            }
            const iso = root.isoFor(root.viewYear, root.viewMonth + 1, dayNum);
            const tooLate = root.maxDate.length > 0 && iso > root.maxDate;
            const tooEarly = root.minDate.length > 0 && iso < root.minDate;
            const disabled = tooLate || tooEarly;
            const isToday = iso === root.todayIso;
            let edge = false;
            let inRange = false;
            let previewRange = false;
            let isStart = false;
            let isEnd = false;
            if (normStart && normEnd) {
                isStart = iso === normStart;
                isEnd = iso === normEnd;
                edge = isStart || isEnd;
                inRange = root.rangeMode && iso > normStart && iso < normEnd;
            } else if (normStart) {
                isStart = iso === normStart;
                isEnd = iso === normStart;
                edge = isStart;
                previewRange = previewEnd.length > 0 && iso >= previewLow && iso <= previewHigh;
            }
            cells.push({
                "blank": false,
                "iso": iso,
                "day": dayNum,
                "disabled": disabled,
                "isToday": isToday,
                "hasData": !disabled && marked.indexOf(iso) >= 0,
                "edge": edge,
                "inRange": inRange,
                "previewRange": previewRange,
                "isStart": isStart,
                "isEnd": isEnd
            });
        }
        return cells;
    }

    readonly property var _cells: {
        void root.viewYear;
        void root.viewMonth;
        void root.startIso;
        void root.endIso;
        void root.selectingEnd;
        void root._hoverIso;
        void root.markedDates;
        void root.minDate;
        void root.maxDate;
        void root.rangeMode;
        return root._buildCells();
    }
    readonly property int _gridRows: Math.max(1, Math.ceil(root._cells.length / 7))
    readonly property real _gridTargetH: root._gridRows * 34 + Math.max(0, root._gridRows - 1) * 4
    readonly property bool _nextMonthDisabled: {
        if (root.maxDate.length === 0)
            return false;
        let ny = root.viewYear;
        let nm = root.viewMonth + 1;
        if (nm > 11) {
            nm = 0;
            ++ny;
        }
        return root.isoFor(ny, nm + 1, 1) > root.maxDate;
    }
    readonly property bool _prevMonthDisabled: {
        if (root.minDate.length === 0)
            return false;
        let py = root.viewYear;
        let pm = root.viewMonth - 1;
        if (pm < 0) {
            pm = 11;
            --py;
        }
        return root.isoFor(py, pm + 1, new Date(py, pm + 1, 0).getDate()) < root.minDate;
    }
    readonly property bool _isCurrentMonth: root.viewYear === root.todayYear && root.viewMonth === root.todayMonth

    implicitWidth: 308
    implicitHeight: panelCol.implicitHeight
    focus: true
    activeFocusOnTab: true
    Accessible.role: Accessible.Grouping
    Accessible.name: qsTr("Calendar")

    onViewYearChanged: if (root.activeFocus) root._ensureFocusIso()
    onViewMonthChanged: if (root.activeFocus) root._ensureFocusIso()

    onActiveFocusChanged: {
        if (activeFocus) {
            root._keyboardFocus = true;
            root._ensureFocusIso();
        } else {
            root._keyboardFocus = false;
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left) {
            root._moveFocus(-1, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            root._moveFocus(1, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            root._moveFocus(-7, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            root._moveFocus(7, 0);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageUp) {
            root._moveFocus(0, -1);
            event.accepted = true;
        } else if (event.key === Qt.Key_PageDown) {
            root._moveFocus(0, 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root._activateFocusedDay();
            event.accepted = true;
        } else if (event.key === Qt.Key_Space) {
            root._activateFocusedDay();
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            root._focusIso = root.isoFor(root.viewYear, root.viewMonth + 1, 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            const days = new Date(root.viewYear, root.viewMonth + 1, 0).getDate();
            root._focusIso = root.isoFor(root.viewYear, root.viewMonth + 1, days);
            event.accepted = true;
        }
    }

    ParallelAnimation {
        id: monthAnim

        NumberAnimation {
            target: root
            property: "_gridSlideX"
            from: root._animDir * 22
            to: 0
            duration: 185
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "_gridOpacity"
            from: 0.25
            to: 1.0
            duration: 165
            easing.type: Easing.OutCubic
        }

        NumberAnimation {
            target: root
            property: "_titleOpacity"
            from: 0.35
            to: 1.0
            duration: 150
            easing.type: Easing.OutCubic
        }
    }

    Column {
        id: panelCol

        width: root.width

        Item {
            width: parent.width
            height: 44

            Item {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                height: 28

                Item {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    opacity: root._prevMonthDisabled ? Theme.disabledOpacity : 1.0
                    focus: !root._prevMonthDisabled
                    activeFocusOnTab: !root._prevMonthDisabled
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Previous month")

                    Keys.onReturnPressed: event => { root.stepMonth(-1); event.accepted = true }
                    Keys.onEnterPressed: event => { root.stepMonth(-1); event.accepted = true }
                    Keys.onSpacePressed: event => { root.stepMonth(-1); event.accepted = true }

                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        radius: Theme.radiusSmall
                        color: prevArea.containsMouse && !root._prevMonthDisabled ? Theme.fillHover : "transparent"

                        Behavior on color {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -1
                        antialiasing: true
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accentBorderColor
                        radius: Theme.radiusSmall + 1
                        visible: parent.activeFocus && root._keyboardFocus
                    }

                    Shape {
                        anchors.centerIn: parent
                        width: 13
                        height: 13
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: prevArea.containsMouse && !root._prevMonthDisabled ? Theme.textColor : Theme.mutedTextColor
                            strokeWidth: 1.4
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin

                            PathMove { x: 8.1; y: 3.2 }
                            PathLine { x: 4.9; y: 6.5 }
                            PathLine { x: 8.1; y: 9.8 }
                        }
                    }

                    MouseArea {
                        id: prevArea

                        anchors.fill: parent
                        visible: !root._prevMonthDisabled
                        enabled: !root._prevMonthDisabled
                        hoverEnabled: true
                        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.stepMonth(-1)
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.viewYear + "-" + String(root.viewMonth + 1).padStart(2, "0")
                        color: Theme.textColor
                        opacity: root._titleOpacity
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.fontSizeBase
                        font.weight: Font.DemiBold
                        renderType: Text.QtRendering
                    }

                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root._isCurrentMonth
                        width: jumpText.implicitWidth + 10
                        height: 20
                        focus: visible
                        activeFocusOnTab: visible
                        Accessible.role: Accessible.Button
                        Accessible.name: jumpText.text
                        Accessible.description: qsTr("Jump to today")

                        Keys.onReturnPressed: event => { root.jumpToToday(); event.accepted = true }
                        Keys.onEnterPressed: event => { root.jumpToToday(); event.accepted = true }
                        Keys.onSpacePressed: event => { root.jumpToToday(); event.accepted = true }

                        Rectangle {
                            anchors.fill: parent
                            antialiasing: true
                            radius: 4
                            color: jumpArea.containsMouse ? Theme.fillHover : "transparent"
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -1
                            antialiasing: true
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accentBorderColor
                            radius: 5
                            visible: parent.activeFocus && root._keyboardFocus
                        }

                        Text {
                            id: jumpText

                            anchors.centerIn: parent
                            text: qsTr("Today")
                            color: jumpArea.containsMouse ? Theme.textColor : Theme.placeholderTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMicro
                            renderType: Text.QtRendering
                        }

                        MouseArea {
                            id: jumpArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.jumpToToday()
                        }
                    }
                }

                Item {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    opacity: root._nextMonthDisabled ? Theme.disabledOpacity : 1.0
                    focus: !root._nextMonthDisabled
                    activeFocusOnTab: !root._nextMonthDisabled
                    Accessible.role: Accessible.Button
                    Accessible.name: qsTr("Next month")

                    Keys.onReturnPressed: event => { root.stepMonth(1); event.accepted = true }
                    Keys.onEnterPressed: event => { root.stepMonth(1); event.accepted = true }
                    Keys.onSpacePressed: event => { root.stepMonth(1); event.accepted = true }

                    Rectangle {
                        anchors.fill: parent
                        antialiasing: true
                        radius: Theme.radiusSmall
                        color: nextArea.containsMouse && !root._nextMonthDisabled ? Theme.fillHover : "transparent"

                        Behavior on color {
                            enabled: !Theme.paletteTransitioning
                            ColorAnimation {
                                duration: Theme.durationFast
                                easing.type: Easing.OutCubic
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -1
                        antialiasing: true
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.accentBorderColor
                        radius: Theme.radiusSmall + 1
                        visible: parent.activeFocus && root._keyboardFocus
                    }

                    Shape {
                        anchors.centerIn: parent
                        width: 13
                        height: 13
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: nextArea.containsMouse && !root._nextMonthDisabled ? Theme.textColor : Theme.mutedTextColor
                            strokeWidth: 1.4
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin

                            PathMove { x: 4.9; y: 3.2 }
                            PathLine { x: 8.1; y: 6.5 }
                            PathLine { x: 4.9; y: 9.8 }
                        }
                    }

                    MouseArea {
                        id: nextArea

                        anchors.fill: parent
                        visible: !root._nextMonthDisabled
                        enabled: !root._nextMonthDisabled
                        hoverEnabled: true
                        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.stepMonth(1)
                    }
                }
            }
        }

        Row {
            x: 14
            width: parent.width - 28
            height: 22

            Repeater {
                model: [qsTr("Mo"), qsTr("Tu"), qsTr("We"), qsTr("Th"), qsTr("Fr"), qsTr("Sa"), qsTr("Su")]

                Text {
                    required property string modelData

                    width: (panelCol.width - 28) / 7
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Theme.placeholderTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }
        }

        Item {
            width: parent.width
            height: 4
        }

        Item {
            x: 14
            width: parent.width - 28
            height: root._gridTargetH
            clip: true

            Behavior on height {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Grid {
                x: root._gridSlideX
                width: parent.width
                opacity: root._gridOpacity
                columns: 7
                columnSpacing: 0
                rowSpacing: 4

                Repeater {
                    model: root._cells

                    Item {
                        id: dayCell

                        required property var modelData

                        readonly property bool interactive: !dayCell.modelData.blank && !dayCell.modelData.disabled
                        readonly property bool isRangeStart: dayCell.modelData.isStart && !dayCell.modelData.isEnd
                        readonly property bool isRangeEnd: dayCell.modelData.isEnd && !dayCell.modelData.isStart
                        readonly property bool keyFocused: root._keyboardFocus && !dayCell.modelData.blank
                            && !dayCell.modelData.disabled && dayCell.modelData.iso === root._focusIso

                        width: (panelCol.width - 28) / 7
                        height: 34

                        // Half-cell connector strip bridging start/end caps into the flat middle range band
                        Rectangle {
                            anchors.left: dayCell.isRangeEnd ? parent.left : undefined
                            anchors.right: dayCell.isRangeStart ? parent.right : undefined
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * 0.5
                            visible: !dayCell.modelData.blank && (dayCell.isRangeStart || dayCell.isRangeEnd)
                            color: root._rangeFill
                        }

                        Rectangle {
                            visible: !dayCell.modelData.blank
                            anchors.fill: parent
                            antialiasing: true
                            radius: dayCell.modelData.edge ? Theme.radiusMedium
                                : (dayCell.modelData.inRange || dayCell.modelData.previewRange ? 0 : Theme.radiusMedium)
                            color: {
                                if (dayCell.modelData.edge)
                                    return Theme.accentColor;
                                if (dayCell.modelData.inRange)
                                    return root._rangeFill;
                                if (dayCell.modelData.previewRange)
                                    return root._previewFill;
                                if (dayCell.keyFocused)
                                    return root._cellHoverFill;
                                if (dayHover.hovered && dayCell.interactive)
                                    return root._cellHoverFill;
                                return "transparent";
                            }
                        }

                        Rectangle {
                            visible: dayCell.keyFocused
                            anchors.fill: parent
                            anchors.margins: 1
                            antialiasing: true
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accentBorderColor
                            radius: Theme.radiusMedium
                        }

                        Text {
                            visible: !dayCell.modelData.blank
                            anchors.centerIn: parent
                            text: dayCell.modelData.blank ? "" : String(dayCell.modelData.day)
                            color: {
                                if (dayCell.modelData.edge)
                                    return Theme.brightTextColor;
                                if (dayCell.modelData.disabled)
                                    return Theme.faintTextColor;
                                if (dayCell.modelData.isToday)
                                    return Theme.accentTextColor;
                                return Theme.textColor;
                            }
                            opacity: dayCell.modelData.disabled ? 0.42 : 1.0
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: (dayCell.modelData.edge || dayCell.modelData.isToday) ? Font.DemiBold : Font.Normal
                            renderType: Text.QtRendering
                        }

                        Rectangle {
                            visible: !dayCell.modelData.blank && dayCell.modelData.hasData && !dayCell.modelData.edge
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            antialiasing: true
                            width: 3
                            height: 3
                            radius: 1.5
                            color: dayCell.modelData.isToday
                                ? Theme.accentTextColor
                                : (Theme.isDark ? Theme.withAlpha(Theme.overlayTint, 0.38) : Theme.withAlpha(Theme.overlayTint, 0.32))
                        }

                        HoverHandler {
                            id: dayHover

                            enabled: dayCell.interactive
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onHoveredChanged: {
                                if (dayHover.hovered)
                                    root._hoverIso = dayCell.modelData.iso;
                                else if (root._hoverIso === dayCell.modelData.iso)
                                    root._hoverIso = "";
                            }
                        }

                        TapHandler {
                            enabled: dayCell.interactive
                            onTapped: root.dayClicked(dayCell.modelData.iso)
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 10
        }
    }
}
