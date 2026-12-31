pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

/* Date-range picker with animated month switching, hover range preview, optional scrollable clock
 * columns + direct clock inputs, rolling recent-hours input, and activity date markers */
Item {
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

    property string startDate: ""
    property string endDate: ""
    property string startTime: "00:00"
    property string endTime: "24:00"
    property int recentHours: 0
    property bool showTime: true
    property int minuteStep: 15
    property bool autoApply: !root.showTime
    property bool showRecentHours: false
    property bool disableFuture: false
    property string minDate: ""
    property string maxDate: ""
    // Optional array of "YYYY-MM-DD" strings painted with a 3px indicator dot under each day
    property var markedDates: []
    // Set false when an external segmented bar or button owns the trigger and binds anchorItem
    property bool showTrigger: true
    property Item anchorItem: null
    property int popupAlignment: Qt.AlignLeft
    property string placeholderText: qsTr("Select date range")
    property int variant: DateRangePicker.Filled
    property int size: DateRangePicker.MD
    property bool clearable: true
    property bool invalid: false
    property bool pill: false
    property real radius: -1

    readonly property bool popupOpen: root._popupOpen
    readonly property bool hasSelection: root.startDate.length > 0 || root.recentHours > 0
    readonly property string displayText: {
        if (root.recentHours > 0 && root.startDate.length === 0)
            return qsTr("Last %1h").arg(root.recentHours);
        if (root.startDate.length === 0)
            return root.placeholderText;
        const e = root.endDate.length > 0 ? root.endDate : root.startDate;
        if (root.startDate === e)
            return root.startDate;
        if (root.startDate.slice(0, 4) === e.slice(0, 4))
            return root.startDate.slice(5) + " – " + e.slice(5);
        return root.startDate + " – " + e;
    }

    signal rangeApplied(string startDate, string endDate, string startTime, string endTime)
    signal recentHoursApplied(int hours)
    signal cleared()
    signal monthNavigated(int year, int month)

    property var _today: new Date()
    readonly property int _todayYear: root._today.getFullYear()
    readonly property int _todayMonth: root._today.getMonth()
    readonly property int _todayDay: root._today.getDate()
    readonly property string _todayIso: root._isoFor(root._todayYear, root._todayMonth + 1, root._todayDay)
    readonly property string _effectiveMaxDate: {
        if (root.disableFuture && root.maxDate.length > 0)
            return root.maxDate < root._todayIso ? root.maxDate : root._todayIso;
        if (root.disableFuture)
            return root._todayIso;
        return root.maxDate;
    }

    property int _viewYear: root._todayYear
    property int _viewMonth: root._todayMonth
    property string _draftStart: ""
    property string _draftEnd: ""
    property string _draftStartTime: "00:00"
    property string _draftEndTime: "24:00"
    property string _committedStartTime: "00:00"
    property string _committedEndTime: "24:00"
    property bool _editingEndTime: false
    property bool _selectingEnd: false
    property bool _timeTouched: false
    property bool _popupOpen: false
    property bool _openAbove: false
    property bool _openLeft: false
    property real _baseX: 0
    property real _baseY: 0
    property real _slideY: 0
    property bool _suppressNextToggle: false
    property bool _closingInternally: false
    property bool _popupHeldFocus: false

    readonly property bool focused: triggerItem.activeFocus || root._popupOpen
    readonly property bool hovered: triggerHover.hovered && root.enabled
    readonly property bool interactive: root.enabled
    readonly property bool _showClear: root.clearable && root.enabled && root.hasSelection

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
    }

    // Public visual surface: subclasses override these 1-3 properties to restyle the trigger box
    property color fillColor: chrome.fillColor
    property color borderColor: chrome.borderColor
    property color iconColor: chrome.iconColor

    readonly property color _popoverBg: Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor
    readonly property real _popoverWidth: root.showTime ? 438 : 308

    readonly property int _activeClockHour: {
        const s = root._editingEndTime ? root._draftEndTime : root._draftStartTime;
        const p = s.split(":");
        return p.length === 2 ? parseInt(p[0], 10) : 0;
    }
    readonly property int _activeClockMinute: {
        const s = root._editingEndTime ? root._draftEndTime : root._draftStartTime;
        const p = s.split(":");
        return p.length === 2 ? parseInt(p[1], 10) : 0;
    }
    readonly property bool _canApply: root._draftStart.length > 0 || root._timeTouched
    readonly property string _hintText: {
        if (root._selectingEnd)
            return qsTr("Select end date");
        if (root._draftStart.length > 0 && root._draftEnd.length > 0)
            return root._draftStart === root._draftEnd ? root._draftStart : (root._draftStart + " – " + root._draftEnd);
        return qsTr("Select start date, then end date");
    }

    function open() {
        root.openPicker();
    }

    function close() {
        root.closePicker();
    }

    component PickerBody: Item {
        required property CalendarPanel calendarPanelRef
        required property TimeColumns rangeTimeColsRef
        required property Input startTimeInputRef
        required property Input endTimeInputRef
        required property Input recentInputRef
    }

    readonly property PickerBody _body: popBodyLoader.status === Loader.Ready ? popBodyLoader.item as PickerBody : null
    readonly property CalendarPanel _calendarPanel: root._body ? root._body.calendarPanelRef : null
    readonly property TimeColumns _timeCols: root._body ? root._body.rangeTimeColsRef : null
    readonly property Input _startTimeInput: root._body ? root._body.startTimeInputRef : null
    readonly property Input _endTimeInput: root._body ? root._body.endTimeInputRef : null
    readonly property Input _recentInput: root._body ? root._body.recentInputRef : null
    property bool _popupPriming: false

    function openPicker() {
        if (!root.enabled)
            return;
        const now = new Date();
        root._today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        if (root.startDate.length > 0) {
            root._draftStart = root.startDate;
            root._draftEnd = root.endDate.length > 0 ? root.endDate : root.startDate;
            root._draftStartTime = root._parseClock(root.startTime, "00:00", false);
            root._draftEndTime = root._parseClock(root.endTime, "24:00", true);
        } else {
            root._draftStart = "";
            root._draftEnd = "";
            root._draftStartTime = "00:00";
            root._draftEndTime = "24:00";
        }
        root._committedStartTime = root._draftStartTime;
        root._committedEndTime = root._draftEndTime;
        root._editingEndTime = false;
        root._selectingEnd = false;
        root._timeTouched = false;
        root._popupPriming = true;
        try {
            if (root._startTimeInput)
                root._startTimeInput.text = root._draftStartTime;
            if (root._endTimeInput)
                root._endTimeInput.text = root._draftEndTime;
            if (root._recentInput)
                root._recentInput.text = root.recentHours > 0 ? String(root.recentHours) : "";

            const refIso = root._draftEnd.length > 0 ? root._draftEnd : root._todayIso;
            const ref = root._parseIso(refIso);
            root._viewYear = ref.getFullYear();
            root._viewMonth = ref.getMonth();
            if (root._calendarPanel)
                root._calendarPanel.resetAnimation();
            root.monthNavigated(root._viewYear, root._viewMonth + 1);

            root._suppressNextToggle = false;
            root._positionPopover();
            popover.open();
        } finally {
            root._popupPriming = false;
        }
        Qt.callLater(() => {
            if (root.showTime && root._timeCols)
                root._timeCols.scrollToSelection();
        });
    }

    function closePicker() {
        if (!popover.visible)
            return;
        root._closingInternally = true;
        popover.close();
    }

    function toggle() {
        if (root._popupOpen) {
            root.closePicker();
            return;
        }
        // CloseOnPressOutside closes the popup on press before the trigger emits clicked on release
        if (root._suppressNextToggle) {
            root._suppressNextToggle = false;
            return;
        }
        root.openPicker();
    }

    function clear() {
        root.startDate = "";
        root.endDate = "";
        root.startTime = "00:00";
        root.endTime = "24:00";
        root.recentHours = 0;
        root._draftStart = "";
        root._draftEnd = "";
        root._selectingEnd = false;
        root.cleared();
    }

    function _isoFor(year: int, month: int, day: int): string {
        const m = String(month).padStart(2, "0");
        const d = String(day).padStart(2, "0");
        return year + "-" + m + "-" + d;
    }

    function _parseIso(iso: string): var {
        const parts = iso.split("-");
        if (parts.length !== 3)
            return new Date(root._todayYear, root._todayMonth, root._todayDay);
        return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    }

    function _parseClock(raw: var, fallback: string, allowEndOfDay: bool): string {
        const trimmed = String(raw || "").trim();
        if (trimmed.length === 0)
            return fallback;
        let h = -1;
        let m = 0;
        if (trimmed.indexOf(":") >= 0) {
            const parts = trimmed.split(":");
            if (parts.length !== 2 || parts[0].length === 0)
                return fallback;
            h = parseInt(parts[0], 10);
            m = parts[1].length > 0 ? parseInt(parts[1], 10) : 0;
        } else if (/^[0-9]+$/.test(trimmed)) {
            if (trimmed.length <= 2) {
                h = parseInt(trimmed, 10);
                m = 0;
            } else if (trimmed.length === 3) {
                h = parseInt(trimmed.slice(0, 1), 10);
                m = parseInt(trimmed.slice(1), 10);
            } else if (trimmed.length === 4) {
                h = parseInt(trimmed.slice(0, 2), 10);
                m = parseInt(trimmed.slice(2), 10);
            } else {
                return fallback;
            }
        } else {
            return fallback;
        }
        if (isNaN(h) || isNaN(m) || h < 0 || m < 0)
            return fallback;
        if (allowEndOfDay && h === 24 && m === 0)
            return "24:00";
        if (h > 23)
            return allowEndOfDay ? "24:00" : "23:59";
        m = Math.min(59, m);
        return String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0");
    }

    function _commitStartClock() {
        const input = root._startTimeInput;
        const normalized = root._parseClock(input ? input.text : root._committedStartTime, root._committedStartTime, false);
        if (input)
            input.text = normalized;
        if (normalized !== root._committedStartTime) {
            root._committedStartTime = normalized;
            root._draftStartTime = normalized;
            root._timeTouched = true;
            if (!root._editingEndTime && root._timeCols)
                root._timeCols.scrollToSelection();
        }
    }

    function _commitEndClock() {
        const input = root._endTimeInput;
        const normalized = root._parseClock(input ? input.text : root._committedEndTime, root._committedEndTime, true);
        if (input)
            input.text = normalized;
        if (normalized !== root._committedEndTime) {
            root._committedEndTime = normalized;
            root._draftEndTime = normalized;
            root._timeTouched = true;
            if (root._editingEndTime && root._timeCols)
                root._timeCols.scrollToSelection();
        }
    }

    function _stepClock(isEnd: bool, deltaHours: int) {
        const input = isEnd ? root._endTimeInput : root._startTimeInput;
        const current = root._parseClock(input ? input.text : (isEnd ? root._committedEndTime : root._committedStartTime),
            isEnd ? "24:00" : "00:00", isEnd);
        const parts = current.split(":");
        let h = parseInt(parts[0], 10);
        const m = parseInt(parts[1], 10);
        if (isEnd && m === 0)
            h = ((h + deltaHours) % 25 + 25) % 25;
        else
            h = ((h + deltaHours) % 24 + 24) % 24;
        const next = String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0");
        if (isEnd) {
            if (input)
                input.text = next;
            root._commitEndClock();
        } else {
            if (input)
                input.text = next;
            root._commitStartClock();
        }
    }

    function _applyColumnTime(h: int, m: int) {
        const formatted = String(h).padStart(2, "0") + ":" + String(m).padStart(2, "0");
        if (root._editingEndTime) {
            if (root._endTimeInput)
                root._endTimeInput.text = formatted;
            root._committedEndTime = formatted;
            root._draftEndTime = formatted;
        } else {
            if (root._startTimeInput)
                root._startTimeInput.text = formatted;
            root._committedStartTime = formatted;
            root._draftStartTime = formatted;
        }
        root._timeTouched = true;
    }

    function _selectClockSlot(isEnd: bool) {
        if (root._editingEndTime === isEnd)
            return;
        root._editingEndTime = isEnd;
        Qt.callLater(() => {
            if (root._timeCols)
                root._timeCols.scrollToSelection();
        });
    }

    function _positionPopover() {
        const anchor = root.anchorItem ? root.anchorItem : root;
        const win = anchor.Window.window;
        const overlay = Basic.Overlay.overlay;
        if (!win || !overlay)
            return;

        popover.parent = overlay;

        const w = root._popoverWidth;
        const h = Math.max(240, root._body ? root._body.implicitHeight : 0);
        const pos = anchor.mapToItem(overlay, 0, 0);
        const margin = 8;
        const gap = 6;

        const useRight = root.popupAlignment === Qt.AlignRight;
        let tx = useRight ? (pos.x + anchor.width - w) : pos.x;
        let openLeft = useRight;
        if (tx + w > win.width - margin) {
            tx = win.width - w - margin;
            openLeft = true;
        }
        if (tx < margin) {
            tx = margin;
            openLeft = false;
        }

        const spaceBelow = win.height - (pos.y + anchor.height + gap + margin);
        const spaceAbove = pos.y - gap - margin;
        const openAbove = spaceBelow < h && spaceAbove > spaceBelow;
        const ty = openAbove ? (pos.y - gap - h) : (pos.y + anchor.height + gap);

        root._openAbove = openAbove;
        root._openLeft = openLeft;
        root._baseX = Math.round(tx);
        root._baseY = Math.round(Math.max(margin, Math.min(win.height - h - margin, ty)));
    }

    function _applyRange(aIso: string, bIso: string) {
        if (root.showTime) {
            root._commitStartClock();
            root._commitEndClock();
        }
        const s = aIso <= bIso ? aIso : bIso;
        const e = aIso <= bIso ? bIso : aIso;
        const st = root.showTime ? root._parseClock(root._draftStartTime, "00:00", false) : "00:00";
        const et = root.showTime ? root._parseClock(root._draftEndTime, "24:00", true) : "24:00";
        root.startDate = s;
        root.endDate = e;
        root.startTime = st;
        root.endTime = et;
        root.recentHours = 0;
        root.rangeApplied(s, e, st, et);
        root.closePicker();
    }

    function _applyRecentHours() {
        const text = root._recentInput ? root._recentInput.text.trim() : "";
        const hours = Number(text);
        if (text.length === 0 || !Number.isInteger(hours) || hours < 1)
            return;
        const clamped = Math.min(8760, hours);
        root.recentHours = clamped;
        root.startDate = "";
        root.endDate = "";
        root.recentHoursApplied(clamped);
        root.closePicker();
    }

    function _handleConfirm() {
        if (root.showRecentHours && root._recentInput && root._recentInput.editing) {
            root._applyRecentHours();
            return;
        }
        if (root.showTime) {
            root._commitStartClock();
            root._commitEndClock();
        }
        if (root._draftStart.length > 0) {
            root._applyRange(root._draftStart, root._draftEnd.length > 0 ? root._draftEnd : root._draftStart);
            return;
        }
        if (root._timeTouched)
            root._applyRange(root._todayIso, root._todayIso);
    }

    function _selectIso(iso: string) {
        if (iso.length === 0)
            return;
        const body = root._body;
        if (body && (!root._calendarPanel || !root._calendarPanel.activeFocus))
            body.forceActiveFocus();
        if (!root._selectingEnd) {
            root._draftStart = iso;
            root._draftEnd = "";
            root._selectingEnd = true;
            return;
        }
        const first = root._draftStart;
        if (!first) {
            root._draftStart = iso;
            root._draftEnd = "";
            return;
        }
        const s = iso < first ? iso : first;
        const e = iso < first ? first : iso;
        root._draftStart = s;
        root._draftEnd = e;
        root._selectingEnd = false;
        if (root.autoApply)
            root._applyRange(s, e);
    }

    implicitWidth: root.showTrigger ? 228 : 0
    implicitHeight: root.showTrigger ? root.targetHeight : 0
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.ComboBox
    Accessible.name: root.displayText

    onHoveredChanged: {
        if (!root.hovered)
            root._suppressNextToggle = false;
    }
    onVisibleChanged: {
        if (!visible && popover.visible)
            root.closePicker();
    }
    onEnabledChanged: {
        if (!enabled && popover.visible)
            root.closePicker();
    }
    Component.onDestruction: {
        if (popover.visible)
            popover.close();
    }

    Item {
        id: triggerItem

        anchors.fill: parent
        visible: root.showTrigger
        activeFocusOnTab: root.showTrigger && root.enabled

        HoverHandler {
            id: triggerHover

            enabled: root.showTrigger && root.enabled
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
            root.openPicker();
            event.accepted = true;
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
            visible: root.showTrigger && root.enabled
            enabled: root.showTrigger && root.enabled
            cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                triggerItem.forceActiveFocus(Qt.MouseFocusReason);
                root.toggle();
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.hPad
            anchors.rightMargin: root.hPad
            spacing: root.contentGap

            MicroGlyph {
                Layout.alignment: Qt.AlignVCenter
                kind: MicroGlyph.Calendar
                size: root.iconSize
                color: root.hasSelection ? Theme.textColor : root.iconColor
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                verticalAlignment: Text.AlignVCenter
                text: root.displayText
                color: root.hasSelection ? Theme.textColor : Theme.placeholderTextColor
                elide: Text.ElideRight
                font.family: root.hasSelection ? Theme.monoFontFamily : Theme.fontFamily
                font.pixelSize: root.hasSelection ? Math.max(Theme.fontSizeMicro, root.fontSize - 1) : root.fontSize
                font.weight: root.hasSelection ? Font.Medium : Font.Normal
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
                    size: root.size === DateRangePicker.SM ? 9 : 10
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
                rotation: root._popupOpen ? 180 : 0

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
        id: popover

        x: root._baseX
        y: root._baseY + root._slideY
        width: root._popoverWidth
        height: root._body ? root._body.implicitHeight : 0
        padding: 0
        modal: false
        focus: true
        closePolicy: Basic.Popup.CloseOnEscape | Basic.Popup.CloseOnPressOutside
        transformOrigin: {
            if (root._openAbove)
                return root._openLeft ? Item.BottomRight : Item.BottomLeft;
            return root._openLeft ? Item.TopRight : Item.TopLeft;
        }

        onAboutToShow: {
            root._popupOpen = true;
            root._popupHeldFocus = false;
        }
        onOpened: {
            if (root.showTime && root._timeCols)
                root._timeCols.scrollToSelection();
        }
        onAboutToHide: {
            root._popupOpen = false;
            if (!root._closingInternally)
                root._popupHeldFocus = Boolean(popover.activeFocus || (root._body && root._body.activeFocus));
            if (root._closingInternally) {
                root._closingInternally = false;
                root._suppressNextToggle = false;
                return;
            }
            root._suppressNextToggle = root.showTrigger && triggerHover.hovered;
        }
        onClosed: {
            root._popupOpen = false;
            root._slideY = 0;
            if (root._calendarPanel)
                root._calendarPanel.clearHover();
            if (root._popupHeldFocus && root.showTrigger && root.enabled) {
                root._popupHeldFocus = false;
                triggerItem.forceActiveFocus(Qt.PopupFocusReason);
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
                    property: "_slideY"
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
                    property: "_slideY"
                    to: root._openAbove ? 4 : -4
                    duration: Theme.durationPopupOut
                    easing.type: Easing.OutCubic
                }
            }
        }

        background: Item {
            Loader {
                anchors.fill: parent
                active: popover.visible || root._popupPriming
                sourceComponent: Component {
                    Item {
                        ShadowFrame {
                            anchors.fill: parent
                            radius: Theme.radiusCard
                            elevation: 2
                        }

                        SurfacePlate {
                            id: popoverPlate

                            anchors.fill: parent
                            fillColor: root._popoverBg
                            borderColor: Theme.hairline
                            radius: Theme.radiusCard
                            topSheen: Theme.isDark
                        }
                    }
                }
            }
        }

        contentItem: Item {
            implicitWidth: root._body ? root._body.implicitWidth : root._popoverWidth
            implicitHeight: root._body ? root._body.implicitHeight : 0

            Loader {
                id: popBodyLoader

                anchors.fill: parent
                focus: true
                active: popover.visible || root._popupPriming
                sourceComponent: Component {
                    PickerBody {
                        focus: true
                        implicitWidth: root._popoverWidth
                        implicitHeight: popColumn ? popColumn.implicitHeight : 0
                        calendarPanelRef: calendarPanel
                        rangeTimeColsRef: rangeTimeCols
                        startTimeInputRef: startTimeInput
                        endTimeInputRef: endTimeInput
                        recentInputRef: recentInput

                        Keys.onEscapePressed: event => {
                            root.closePicker();
                            event.accepted = true;
                        }
                        Keys.onReturnPressed: event => {
                            root._handleConfirm();
                            event.accepted = true;
                        }
                        Keys.onEnterPressed: event => {
                            root._handleConfirm();
                            event.accepted = true;
                        }

                        Column {
                            id: popColumn

                            width: parent.width

                            Item {
                                visible: root.showRecentHours
                                width: parent.width
                                height: visible ? 50 : 0

                                Input {
                                    id: recentInput

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    size: Input.SM
                                    mono: true
                                    suffixText: qsTr("hours")
                                    maximumLength: 4
                                    selectAllOnFocus: true
                                    placeholderText: qsTr("Recent hours...")
                                    onTextEdited: value => {
                                        const clean = value.replace(/[^0-9]/g, "").slice(0, 4);
                                        if (clean !== recentInput.text)
                                            recentInput.text = clean;
                                    }
                                    onAccepted: root._applyRecentHours()
                                }
                            }

                            Divider {
                                visible: root.showRecentHours
                                width: parent.width
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 0

                                CalendarPanel {
                                    id: calendarPanel

                                    Layout.preferredWidth: 308
                                    viewYear: root._viewYear
                                    viewMonth: root._viewMonth
                                    todayYear: root._todayYear
                                    todayMonth: root._todayMonth
                                    todayIso: root._todayIso
                                    rangeMode: true
                                    startIso: root._draftStart
                                    endIso: root._draftEnd
                                    selectingEnd: root._selectingEnd
                                    minDate: root.minDate
                                    maxDate: root._effectiveMaxDate
                                    markedDates: root.markedDates
                                    surfaceColor: root._popoverBg

                                    onMonthChanged: (year, month) => {
                                        root._viewYear = year;
                                        root._viewMonth = month - 1;
                                        root.monthNavigated(year, month);
                                        Qt.callLater(root._positionPopover);
                                    }
                                    onDayClicked: iso => root._selectIso(iso)
                                }

                                Divider {
                                    visible: root.showTime
                                    Layout.fillHeight: true
                                    orientation: Divider.Vertical
                                }

                                ColumnLayout {
                                    visible: root.showTime
                                    Layout.preferredWidth: 129
                                    Layout.fillHeight: true
                                    spacing: 0

                                    // Compact Start / End slot switch for the right-hand time columns
                                    Item {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 38

                                        Rectangle {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            anchors.topMargin: 8
                                            anchors.bottomMargin: 4
                                            antialiasing: true
                                            radius: Theme.radiusSmall
                                            color: Theme.fillFaint

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.margins: 2
                                                spacing: 2

                                                Item {
                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true
                                                    Layout.preferredWidth: 1

                                                    Rectangle {
                                                        anchors.fill: parent
                                                        antialiasing: true
                                                        radius: Theme.radiusSmall - 2
                                                        color: !root._editingEndTime ? root._popoverBg : (startSlotArea.containsMouse ? Theme.fillHover : "transparent")
                                                        border.width: !root._editingEndTime ? Theme.hairlineWidth : 0
                                                        border.color: Theme.hairline
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: qsTr("Start")
                                                        color: !root._editingEndTime ? Theme.textColor : Theme.mutedTextColor
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontSizeMicro
                                                        font.weight: !root._editingEndTime ? Font.Medium : Font.Normal
                                                        renderType: Text.QtRendering
                                                    }

                                                    MouseArea {
                                                        id: startSlotArea

                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root._selectClockSlot(false)
                                                    }
                                                }

                                                Item {
                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true
                                                    Layout.preferredWidth: 1

                                                    Rectangle {
                                                        anchors.fill: parent
                                                        antialiasing: true
                                                        radius: Theme.radiusSmall - 2
                                                        color: root._editingEndTime ? root._popoverBg : (endSlotArea.containsMouse ? Theme.fillHover : "transparent")
                                                        border.width: root._editingEndTime ? Theme.hairlineWidth : 0
                                                        border.color: Theme.hairline
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: qsTr("End")
                                                        color: root._editingEndTime ? Theme.textColor : Theme.mutedTextColor
                                                        font.family: Theme.fontFamily
                                                        font.pixelSize: Theme.fontSizeMicro
                                                        font.weight: root._editingEndTime ? Font.Medium : Font.Normal
                                                        renderType: Text.QtRendering
                                                    }

                                                    MouseArea {
                                                        id: endSlotArea

                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root._selectClockSlot(true)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    TimeColumns {
                                        id: rangeTimeCols

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        hour: root._activeClockHour
                                        minute: root._activeClockMinute
                                        minuteStep: root.minuteStep
                                        allowEndOfDay: root._editingEndTime
                                        onTimePicked: (h, m) => root._applyColumnTime(h, m)
                                    }
                                }
                            }

                            Divider {
                                visible: root.showTime
                                width: parent.width
                            }

                            Item {
                                visible: root.showTime
                                width: parent.width
                                height: visible ? 48 : 0

                                RowLayout {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    spacing: 8

                                    Input {
                                        id: startTimeInput

                                        Layout.preferredWidth: 82
                                        size: Input.SM
                                        mono: true
                                        horizontalAlignment: TextInput.AlignHCenter
                                        maximumLength: 5
                                        selectAllOnFocus: true
                                        placeholderText: "00:00"
                                        onEditingChanged: {
                                            if (editing)
                                                root._selectClockSlot(false);
                                        }
                                        onTextEdited: value => {
                                            const clean = value.replace(/[^0-9:]/g, "").slice(0, 5);
                                            if (clean !== startTimeInput.text)
                                                startTimeInput.text = clean;
                                            root._timeTouched = true;
                                        }
                                        onEditingFinished: root._commitStartClock()
                                        onAccepted: root._handleConfirm()
                                        Keys.onUpPressed: event => {
                                            root._stepClock(false, 1);
                                            event.accepted = true;
                                        }
                                        Keys.onDownPressed: event => {
                                            root._stepClock(false, -1);
                                            event.accepted = true;
                                        }

                                        WheelHandler {
                                            onWheel: wheel => {
                                                root._selectClockSlot(false);
                                                root._stepClock(false, wheel.angleDelta.y < 0 ? -1 : 1);
                                                wheel.accepted = true;
                                            }
                                        }
                                    }

                                    Text {
                                        text: "—"
                                        color: Theme.placeholderTextColor
                                        font.family: Theme.monoFontFamily
                                        font.pixelSize: Theme.fontSizeSmall
                                        renderType: Text.QtRendering
                                    }

                                    Input {
                                        id: endTimeInput

                                        Layout.preferredWidth: 82
                                        size: Input.SM
                                        mono: true
                                        horizontalAlignment: TextInput.AlignHCenter
                                        maximumLength: 5
                                        selectAllOnFocus: true
                                        placeholderText: "24:00"
                                        onEditingChanged: {
                                            if (editing)
                                                root._selectClockSlot(true);
                                        }
                                        onTextEdited: value => {
                                            const clean = value.replace(/[^0-9:]/g, "").slice(0, 5);
                                            if (clean !== endTimeInput.text)
                                                endTimeInput.text = clean;
                                            root._timeTouched = true;
                                        }
                                        onEditingFinished: root._commitEndClock()
                                        onAccepted: root._handleConfirm()
                                        Keys.onUpPressed: event => {
                                            root._stepClock(true, 1);
                                            event.accepted = true;
                                        }
                                        Keys.onDownPressed: event => {
                                            root._stepClock(true, -1);
                                            event.accepted = true;
                                        }

                                        WheelHandler {
                                            onWheel: wheel => {
                                                root._selectClockSlot(true);
                                                root._stepClock(true, wheel.angleDelta.y < 0 ? -1 : 1);
                                                wheel.accepted = true;
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root._hintText
                                        color: Theme.placeholderTextColor
                                        elide: Text.ElideRight
                                        horizontalAlignment: Text.AlignRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeMicro
                                        renderType: Text.QtRendering
                                    }

                                    Button {
                                        enabled: root._canApply
                                        text: qsTr("Apply")
                                        size: Button.XS
                                        variant: Button.Primary
                                        onClicked: root._handleConfirm()
                                    }
                                }
                            }

                            Item {
                                visible: !root.showTime
                                width: parent.width
                                height: visible ? 28 : 0

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 14
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root._hintText
                                    color: Theme.placeholderTextColor
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMicro
                                    renderType: Text.QtRendering
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
