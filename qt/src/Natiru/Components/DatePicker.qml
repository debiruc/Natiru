pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

/* Standalone single-date and date-time picker with animated month switching,
 * scrollable Hour/Minute columns, direct clock input, and SurfacePlate trigger */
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

    property string date: ""
    property string time: "09:00"
    property bool showTime: false
    property int minuteStep: 5
    property bool disableFuture: false
    property string minDate: ""
    property string maxDate: ""
    property var markedDates: []
    property bool showTrigger: true
    property Item anchorItem: null
    property int popupAlignment: Qt.AlignLeft
    property string placeholderText: root.showTime ? qsTr("Select date & time") : qsTr("Select date")
    property int variant: DatePicker.Filled
    property int size: DatePicker.MD
    property bool clearable: true
    property bool invalid: false
    property bool pill: false
    property real radius: -1

    readonly property bool popupOpen: root._popupOpen
    readonly property bool hasSelection: root.date.length > 0
    readonly property string displayText: {
        if (!root.hasSelection)
            return root.placeholderText;
        if (root.showTime)
            return root.date + " " + root._parseClock(root.time, "09:00");
        return root.date;
    }

    signal picked(string date, string time)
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
    property string _draftDate: ""
    property int _draftHour: 9
    property int _draftMinute: 0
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
    readonly property real _popoverWidth: root.showTime ? 434 : 308

    function open() {
        if (!root.enabled)
            return;
        const now = new Date();
        root._today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        root._draftDate = root.date;
        const clock = root._parseClock(root.time, "09:00");
        const parts = clock.split(":");
        root._draftHour = parseInt(parts[0], 10);
        root._draftMinute = parseInt(parts[1], 10);
        timeInput.text = clock;

        const refIso = root._draftDate.length > 0 ? root._draftDate : root._todayIso;
        const ref = root._parseIso(refIso);
        root._viewYear = ref.getFullYear();
        root._viewMonth = ref.getMonth();
        calendarPanel.resetAnimation();
        root.monthNavigated(root._viewYear, root._viewMonth + 1);

        root._suppressNextToggle = false;
        root._positionPopover();
        popover.open();
        Qt.callLater(() => {
            if (root.showTime)
                timeCols.scrollToSelection();
        });
    }

    function close() {
        if (!popover.visible)
            return;
        root._closingInternally = true;
        popover.close();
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
        root.date = "";
        root._draftDate = "";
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

    function _formatClock(h: int, m: int): string {
        return String(Math.max(0, Math.min(23, h))).padStart(2, "0") + ":" + String(Math.max(0, Math.min(59, m))).padStart(2, "0");
    }

    function _parseClock(raw: var, fallback: string): string {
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
        h = Math.min(23, h);
        m = Math.min(59, m);
        return root._formatClock(h, m);
    }

    function _setDraftTime(h: int, m: int) {
        root._draftHour = Math.max(0, Math.min(23, h));
        root._draftMinute = Math.max(0, Math.min(59, m));
        timeInput.text = root._formatClock(root._draftHour, root._draftMinute);
    }

    function _commitTimeInput() {
        const fallback = root._formatClock(root._draftHour, root._draftMinute);
        const normalized = root._parseClock(timeInput.text, fallback);
        const parts = normalized.split(":");
        root._setDraftTime(parseInt(parts[0], 10), parseInt(parts[1], 10));
        timeCols.scrollToSelection();
    }

    function _stepHour(delta: int) {
        const nextH = ((root._draftHour + delta) % 24 + 24) % 24;
        root._setDraftTime(nextH, root._draftMinute);
        timeCols.scrollToSelection();
    }

    function _pickNow() {
        const now = new Date();
        const iso = root._isoFor(now.getFullYear(), now.getMonth() + 1, now.getDate());
        const clamped = (root.minDate.length > 0 && iso < root.minDate) ? root.minDate
            : ((root._effectiveMaxDate.length > 0 && iso > root._effectiveMaxDate) ? root._effectiveMaxDate : iso);
        root._draftDate = clamped;
        const ref = root._parseIso(clamped);
        if (ref.getFullYear() !== root._viewYear || ref.getMonth() !== root._viewMonth) {
            root._viewYear = ref.getFullYear();
            root._viewMonth = ref.getMonth();
            root.monthNavigated(root._viewYear, root._viewMonth + 1);
        }
        root._setDraftTime(now.getHours(), now.getMinutes());
        timeCols.scrollToSelection();
    }

    function _applySelection() {
        if (root.showTime)
            root._commitTimeInput();
        const chosenDate = root._draftDate.length > 0 ? root._draftDate : root._todayIso;
        const chosenTime = root.showTime ? root._formatClock(root._draftHour, root._draftMinute) : root.time;
        root.date = chosenDate;
        root.time = chosenTime;
        root.picked(chosenDate, chosenTime);
        root.close();
    }

    function _positionPopover() {
        const anchor = root.anchorItem ? root.anchorItem : root;
        const win = anchor.Window.window;
        const overlay = Basic.Overlay.overlay;
        if (!win || !overlay)
            return;

        popover.parent = overlay;

        const w = root._popoverWidth;
        const h = Math.max(240, popCol.implicitHeight);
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

    implicitWidth: root.showTrigger ? (root.showTime ? 220 : 184) : 0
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
            root.close();
    }
    onEnabledChanged: {
        if (!enabled && popover.visible)
            root.close();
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
                kind: root.showTime ? MicroGlyph.Clock : MicroGlyph.Calendar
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
                    size: root.size === DatePicker.SM ? 9 : 10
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
        height: popCol.implicitHeight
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
            if (root.showTime)
                timeCols.scrollToSelection();
        }
        onAboutToHide: {
            root._popupOpen = false;
            if (!root._closingInternally)
                root._popupHeldFocus = Boolean(popover.activeFocus || popBody.activeFocus);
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
            calendarPanel.clearHover();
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

        contentItem: Item {
            id: popBody

            focus: true
            implicitWidth: root._popoverWidth
            implicitHeight: popCol.implicitHeight

            Keys.onEscapePressed: event => {
                root.close();
                event.accepted = true;
            }
            Keys.onReturnPressed: event => {
                root._applySelection();
                event.accepted = true;
            }
            Keys.onEnterPressed: event => {
                root._applySelection();
                event.accepted = true;
            }

            Column {
                id: popCol

                width: parent.width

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
                        rangeMode: false
                        startIso: root._draftDate
                        endIso: root._draftDate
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
                        onDayClicked: iso => {
                            root._draftDate = iso;
                            if (!root.showTime) {
                                root._applySelection();
                                return;
                            }
                            if (!calendarPanel.activeFocus)
                                popBody.forceActiveFocus();
                        }
                    }

                    Divider {
                        visible: root.showTime
                        Layout.fillHeight: true
                        orientation: Divider.Vertical
                    }

                    TimeColumns {
                        id: timeCols

                        visible: root.showTime
                        Layout.preferredWidth: 125
                        Layout.fillHeight: true
                        hour: root._draftHour
                        minute: root._draftMinute
                        minuteStep: root.minuteStep
                        allowEndOfDay: false
                        headerText: qsTr("Time")
                        onTimePicked: (h, m) => root._setDraftTime(h, m)
                    }
                }

                Divider {
                    visible: root.showTime
                    width: parent.width
                }

                Item {
                    visible: root.showTime
                    width: parent.width
                    height: visible ? 44 : 0

                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Input {
                            id: timeInput

                            Layout.preferredWidth: 78
                            size: Input.SM
                            mono: true
                            horizontalAlignment: TextInput.AlignHCenter
                            maximumLength: 5
                            selectAllOnFocus: true
                            placeholderText: "09:00"
                            onTextEdited: value => {
                                const clean = value.replace(/[^0-9:]/g, "").slice(0, 5);
                                if (clean !== timeInput.text)
                                    timeInput.text = clean;
                            }
                            onEditingFinished: root._commitTimeInput()
                            onAccepted: root._applySelection()
                            Keys.onUpPressed: event => {
                                root._stepHour(1);
                                event.accepted = true;
                            }
                            Keys.onDownPressed: event => {
                                root._stepHour(-1);
                                event.accepted = true;
                            }

                            WheelHandler {
                                onWheel: wheel => {
                                    root._stepHour(wheel.angleDelta.y < 0 ? -1 : 1);
                                    wheel.accepted = true;
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: root._draftDate.length > 0 ? root._draftDate : root._todayIso
                            color: Theme.placeholderTextColor
                            elide: Text.ElideRight
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.fontSizeMicro
                            renderType: Text.QtRendering
                        }

                        Button {
                            text: qsTr("Now")
                            size: Button.XS
                            variant: Button.Ghost
                            onClicked: root._pickNow()
                        }

                        Button {
                            text: qsTr("Apply")
                            size: Button.XS
                            variant: Button.Primary
                            onClicked: root._applySelection()
                        }
                    }
                }
            }
        }
    }
}
