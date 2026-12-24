pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool asyncBusy: false
    property int docsClicks: 0

    spacing: Theme.spacingMedium

    Timer {
        id: asyncTimer

        interval: 1400
        onTriggered: root.asyncBusy = false
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: sizesCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: sizesCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingMedium

                Text {
                    text: qsTr("Sizes & States")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                }

                Text {
                    text: qsTr("Hold mouse down to feel thumb stretch · Press Tab for focus ring")
                    color: Theme.faintTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Row {
                spacing: Theme.spacingLarge

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.SM
                    text: qsTr("SM")
                    checked: true
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    text: qsTr("MD")
                    checked: true
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.LG
                    text: qsTr("LG")
                    checked: true
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    text: qsTr("Async")
                    loading: root.asyncBusy
                    onToggled: {
                        root.asyncBusy = true;
                        asyncTimer.restart();
                    }
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    checked: true
                    loading: true
                    Accessible.name: qsTr("Saving setting")
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    text: qsTr("Disabled")
                    enabled: false
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    checked: true
                    enabled: false
                    Accessible.name: qsTr("Disabled on")
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: iconsCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: iconsCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Labels & Thumb Icons")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            Row {
                spacing: Theme.spacingXL

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Trailing label")
                    checked: true
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Leading label")
                    labelPosition: N.Toggle.Leading
                    checked: false
                }

                N.Divider {
                    anchors.verticalCenter: parent.verticalCenter
                    orientation: N.Divider.Vertical
                    height: 20
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.LG
                    checked: true
                    checkedIconCode: Lucide.Moon
                    uncheckedIconCode: Lucide.Sun
                    text: qsTr("Appearance")
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    checked: true
                    checkedIconCode: Lucide.Check
                    uncheckedIconCode: Lucide.X
                    text: qsTr("Verified")
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.MD
                    checked: false
                    checkedIconCode: Lucide.Volume2
                    uncheckedIconCode: Lucide.VolumeX
                    text: qsTr("Sound")
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: linkageCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: linkageCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Background Linkage (triggerTarget)")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            // Natiru Surface card bound via triggerTarget, with a sibling Button that stays independent
            N.Surface {
                id: surfaceCard

                width: parent.width
                height: 64
                radius: Theme.radiusMedium
                material: N.Surface.Elevated
                fillColor: surfaceToggle.targetHovered ? Theme.fillHover : Theme.fillFaint
                borderColor: surfaceToggle.checked
                    ? (Theme.isDark
                        ? Theme.withAlpha("#ffffff", 0.18)
                        : Theme.withAlpha("#000000", 0.22))
                    : (surfaceToggle.targetHovered ? Theme.hairlineStrong : Theme.hairline)
                highlightEnabled: false
                padding: Theme.spacingMedium

                RowLayout {
                    anchors.fill: parent
                    spacing: Theme.spacingMedium

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: qsTr("N.Surface Setting Card")
                            color: Theme.textColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: qsTr("Click anywhere on the card to toggle · Docs clicked: %1").arg(root.docsClicks)
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }

                    N.Button {
                        text: qsTr("Docs")
                        iconCode: Lucide.ExternalLink
                        size: N.Button.XS
                        variant: N.Button.Outline
                        onClicked: root.docsClicks += 1
                    }

                    N.Toggle {
                        id: surfaceToggle

                        checked: true
                        triggerTarget: surfaceCard
                        Accessible.name: qsTr("Surface Setting Card")
                    }
                }
            }

            // Plain user Rectangle (not a Natiru component) bound via the exact same triggerTarget property
            Rectangle {
                id: customRect

                width: parent.width
                height: 58
                radius: Theme.radiusMedium
                antialiasing: true
                color: plainToggle.targetHovered ? Theme.fillHover : "transparent"
                border.width: 1
                border.color: plainToggle.targetHovered ? Theme.hairlineStrong : Theme.hairline

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on border.color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacingMedium
                    anchors.rightMargin: Theme.spacingMedium
                    spacing: Theme.spacingMedium

                    Column {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: qsTr("Plain Custom Rectangle")
                            color: Theme.textColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeMedium
                            font.weight: Font.Medium
                        }

                        Text {
                            text: qsTr("Any standard QML Item/Rectangle works via triggerTarget")
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }

                    N.Toggle {
                        id: plainToggle

                        checked: false
                        triggerTarget: customRect
                        Accessible.name: qsTr("Plain Custom Rectangle")
                    }
                }
            }
        }
    }
}
