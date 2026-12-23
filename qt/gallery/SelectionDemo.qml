pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N

ColumnLayout {
    id: root

    spacing: Theme.spacingMedium

    N.RadioGroup {
        id: planGroup

        value: "native"
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: cbCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: cbCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Checkbox — Sizes, States & Card Linkage")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingLarge

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Checkbox.SM
                    text: qsTr("Small")
                    checked: true
                }

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Checkbox.MD
                    text: qsTr("Medium")
                    checked: true
                }

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Checkbox.LG
                    text: qsTr("Large")
                    checked: true
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 18
                }

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Indeterminate")
                    indeterminate: true
                }

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Invalid")
                    invalid: true
                }

                N.Checkbox {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Disabled")
                    checked: true
                    enabled: false
                }
            }

            N.Surface {
                id: telemetryCard

                width: 340
                height: telemetryCb.implicitHeight + padding * 2
                material: N.Surface.Solid
                radius: Theme.radiusMedium
                padding: Theme.spacingMedium
                fillColor: telemetryCb.checked
                    ? (Theme.isDark
                        ? Theme.withAlpha("#ffffff", 0.045)
                        : Theme.withAlpha("#000000", 0.032))
                    : (telemetryCb.targetHovered ? Theme.fillHover : Theme.fillFaint)
                borderColor: telemetryCb.checked
                    ? (Theme.isDark
                        ? Theme.withAlpha("#ffffff", 0.18)
                        : Theme.withAlpha("#000000", 0.22))
                    : (telemetryCb.targetHovered ? Theme.hairlineStrong : Theme.hairline)

                N.Checkbox {
                    id: telemetryCb

                    width: parent.width
                    checked: true
                    text: qsTr("Auto-approve read tools")
                    description: qsTr("Click anywhere on this card via triggerTarget")
                    triggerTarget: telemetryCard
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: radioCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: radioCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            RowLayout {
                width: parent.width

                Text {
                    text: qsTr("Radio & RadioGroup — Sizes, States & Selectable Cards")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: qsTr("Selected: ") + String(planGroup.value)
                    color: Theme.accentTextColor
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                }
            }

            Row {
                spacing: Theme.spacingLarge

                N.Radio {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Radio.SM
                    text: qsTr("Small")
                    checked: true
                }

                N.Radio {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Radio.MD
                    text: qsTr("Medium")
                }

                N.Radio {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Radio.LG
                    text: qsTr("Large")
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 18
                }

                N.Radio {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Invalid")
                    invalid: true
                }

                N.Radio {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Disabled")
                    enabled: false
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                Repeater {
                    model: [
                        { id: "native", title: qsTr("Native GPU"), desc: qsTr("Hardware CurveRenderer & animators") },
                        { id: "compact", title: qsTr("Compact Density"), desc: qsTr("Tighter spacing for dense toolbars") },
                        { id: "accessible", title: qsTr("High Contrast"), desc: qsTr("Stronger borders & focus rings") }
                    ]

                    N.Surface {
                        id: optionCard

                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: optionRadio.implicitHeight + padding * 2
                        material: N.Surface.Solid
                        radius: Theme.radiusMedium
                        padding: Theme.spacingMedium
                        fillColor: optionRadio.checked
                            ? (Theme.isDark
                                ? Theme.withAlpha("#ffffff", 0.045)
                                : Theme.withAlpha("#000000", 0.032))
                            : (optionRadio.targetHovered ? Theme.fillHover : Theme.fillFaint)
                        borderColor: optionRadio.checked
                            ? (Theme.isDark
                                ? Theme.withAlpha("#ffffff", 0.18)
                                : Theme.withAlpha("#000000", 0.22))
                            : (optionRadio.targetHovered ? Theme.hairlineStrong : Theme.hairline)

                        N.Radio {
                            id: optionRadio

                            width: parent.width
                            group: planGroup
                            value: optionCard.modelData.id
                            text: optionCard.modelData.title
                            description: optionCard.modelData.desc
                            triggerTarget: optionCard
                        }
                    }
                }
            }
        }
    }
}
