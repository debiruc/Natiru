pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N

ColumnLayout {
    id: root

    property string dateReadout: ""

    readonly property var _sampleDates: {
        const now = new Date();
        const y = now.getFullYear();
        const m = now.getMonth() + 1;
        const d = now.getDate();
        const fmt = day => y + "-" + String(m).padStart(2, "0") + "-" + String(day).padStart(2, "0");
        const startDay = Math.max(1, d - 5);
        const endDay = Math.max(startDay, d - 1);
        const marks = [];
        for (let k = Math.max(1, d - 10); k <= d; k += 2)
            marks.push(fmt(k));
        return {
            start: fmt(startDay),
            end: fmt(endDay),
            today: fmt(d),
            marks: marks
        };
    }

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("DatePicker & DateRangePicker")
        description: qsTr("Animated month switching, scrollable Hour/Minute columns, direct clock input, and range selection")

        headerExtra: [
            N.Badge {
                text: root.dateReadout.length > 0 ? root.dateReadout : (root._sampleDates.start + " – " + root._sampleDates.end)
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Date & Time (DatePicker)")
                        target: dateTimePicker
                    }

                    N.DatePicker {
                        id: dateTimePicker

                        objectName: "dateTimePicker"
                        Layout.fillWidth: true
                        showTime: true
                        minuteStep: 5
                        date: root._sampleDates.today
                        time: "14:30"
                        markedDates: root._sampleDates.marks
                        onPicked: (d, t) => root.dateReadout = d + " " + t
                        onCleared: root.dateReadout = qsTr("Cleared")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Single Date (DatePicker, Outline)")
                        target: singleDatePicker
                    }

                    N.DatePicker {
                        id: singleDatePicker

                        Layout.fillWidth: true
                        variant: N.DatePicker.Outline
                        showTime: false
                        placeholderText: qsTr("Pick a deadline...")
                        date: root._sampleDates.today
                        onPicked: d => root.dateReadout = qsTr("Date: %1").arg(d)
                        onCleared: root.dateReadout = qsTr("Cleared")
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.spacingXS

                    N.Label {
                        text: qsTr("Usage Range (DateRangePicker)")
                        target: usageDatePicker
                    }

                    N.DateRangePicker {
                        id: usageDatePicker

                        objectName: "usageDatePicker"
                        Layout.fillWidth: true
                        startDate: root._sampleDates.start
                        endDate: root._sampleDates.end
                        showTime: true
                        showRecentHours: true
                        disableFuture: true
                        popupAlignment: Qt.AlignRight
                        markedDates: root._sampleDates.marks
                        onRangeApplied: (s, e, st, et) => {
                            root.dateReadout = (s === e ? s : s.slice(5) + "–" + e.slice(5)) + " " + st + "–" + et;
                        }
                        onRecentHoursApplied: hours => {
                            root.dateReadout = qsTr("Last %1h").arg(hours);
                        }
                        onCleared: root.dateReadout = qsTr("Cleared")
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.DateRangePicker {
                    Layout.preferredWidth: 210
                    size: N.DateRangePicker.SM
                    pill: true
                    showTime: false
                    placeholderText: qsTr("Compact date range...")
                    onRangeApplied: (s, e) => root.dateReadout = s === e ? s : (s.slice(5) + " – " + e.slice(5))
                }

                N.DatePicker {
                    Layout.preferredWidth: 152
                    size: N.DatePicker.SM
                    enabled: false
                    clearable: false
                    date: root._sampleDates.today
                }

                Item { Layout.fillWidth: true }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Slider — Continuous, Stepped, Dual-Thumb Range & Vertical")

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXL

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingLarge

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS

                    RowLayout {
                        Layout.fillWidth: true

                        N.Label { text: qsTr("Temperature") }
                        Item { Layout.fillWidth: true }
                        N.Badge {
                            text: tempSlider.value.toFixed(1)
                            size: N.Badge.SM
                            mono: true
                        }
                    }

                    N.Slider {
                        id: tempSlider

                        Layout.fillWidth: true
                        from: 0.0
                        to: 2.0
                        stepSize: 0.1
                        value: 0.7
                        valueFormatter: v => v.toFixed(1)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS

                    RowLayout {
                        Layout.fillWidth: true

                        N.Label { text: qsTr("Context Budget (Stepped + Ticks)") }
                        Item { Layout.fillWidth: true }
                        N.Badge {
                            text: Math.round(tokenSlider.value / 1000) + "k"
                            tone: N.Badge.Accent
                            size: N.Badge.SM
                            mono: true
                        }
                    }

                    N.Slider {
                        id: tokenSlider

                        Layout.fillWidth: true
                        from: 2000
                        to: 16000
                        stepSize: 2000
                        value: 8000
                        showTicks: true
                        valueFormatter: v => Math.round(v / 1000) + "k"
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingXS

                    RowLayout {
                        Layout.fillWidth: true

                        N.Label { text: qsTr("Latency Range (Dual Thumb)") }
                        Item { Layout.fillWidth: true }
                        N.Badge {
                            text: Math.round(rangeSlider.value) + " – " + Math.round(rangeSlider.secondValue) + " ms"
                            tone: N.Badge.Info
                            size: N.Badge.SM
                            mono: true
                        }
                    }

                    N.Slider {
                        id: rangeSlider

                        Layout.fillWidth: true
                        Layout.topMargin: 16
                        range: true
                        from: 0
                        to: 500
                        stepSize: 10
                        value: 90
                        secondValue: 340
                        valueTip: N.Slider.Always
                        valueFormatter: v => Math.round(v) + "ms"
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingLarge

                    N.Slider {
                        Layout.fillWidth: true
                        size: N.Slider.SM
                        value: 35
                    }

                    N.Slider {
                        Layout.fillWidth: true
                        size: N.Slider.LG
                        value: 65
                    }

                    N.Slider {
                        Layout.fillWidth: true
                        enabled: false
                        value: 50
                    }
                }
            }

            N.Divider {
                Layout.fillHeight: true
                orientation: N.Divider.Vertical
            }

            Row {
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.spacingLarge

                Column {
                    spacing: Theme.spacingSmall

                    N.Slider {
                        id: vertSingle

                        anchors.horizontalCenter: parent.horizontalCenter
                        orientation: Qt.Vertical
                        height: 150
                        value: 72
                        valueFormatter: v => Math.round(v) + "%"
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Math.round(vertSingle.value) + "%"
                        color: Theme.mutedTextColor
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.fontSizeMicro
                        renderType: Text.QtRendering
                    }
                }

                Column {
                    spacing: Theme.spacingSmall

                    N.Slider {
                        id: vertRange

                        anchors.horizontalCenter: parent.horizontalCenter
                        orientation: Qt.Vertical
                        range: true
                        height: 150
                        stepSize: 10
                        showTicks: true
                        value: 20
                        secondValue: 80
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: Math.round(vertRange.value) + "–" + Math.round(vertRange.secondValue)
                        color: Theme.mutedTextColor
                        font.family: Theme.monoFontFamily
                        font.pixelSize: Theme.fontSizeMicro
                        renderType: Text.QtRendering
                    }
                }
            }
        }
    }
}
