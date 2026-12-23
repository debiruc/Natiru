pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property string emailText: "invalid-email"
    readonly property bool emailInvalid: emailText.length > 0 && emailText.indexOf("@") < 0

    spacing: Theme.spacingMedium

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: variantsCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: variantsCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Variants")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Input {
                    objectName: "filledInput"
                    Layout.fillWidth: true
                    variant: N.Input.Filled
                    placeholderText: qsTr("Filled (default)")
                    leadingIconCode: Lucide.Search
                }

                N.Input {
                    Layout.fillWidth: true
                    variant: N.Input.Outline
                    placeholderText: qsTr("Outline")
                    leadingIconCode: Lucide.SlidersHorizontal
                }

                N.Input {
                    Layout.fillWidth: true
                    variant: N.Input.Ghost
                    placeholderText: qsTr("Ghost inline...")
                    leadingIconCode: Lucide.PenLine
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Surface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    material: N.Surface.Solid
                    radius: Theme.radiusMedium

                    N.Input {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        embedded: true
                        showSearchGlyph: true
                        size: N.Input.SM
                        placeholderText: qsTr("Embedded search (no chrome)")
                        clearable: true
                    }
                }
            }
        }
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

            Text {
                text: qsTr("Sizes & States")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.SM
                    placeholderText: qsTr("Small (28px)")
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.MD
                    placeholderText: qsTr("Medium (34px)")
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.LG
                    placeholderText: qsTr("Large (40px)")
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.MD
                    text: root.emailText
                    placeholderText: qsTr("name@example.com")
                    leadingIconCode: Lucide.Mail
                    invalid: root.emailInvalid
                    clearable: true
                    onTextEdited: value => root.emailText = value
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.MD
                    text: qsTr("Read-only token")
                    mono: true
                    readOnly: true
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.MD
                    text: qsTr("Disabled input")
                    enabled: false
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: addonsCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: addonsCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Icons, Clearable, Password & Inline Affixes")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Input {
                    Layout.fillWidth: true
                    placeholderText: qsTr("Search components...")
                    text: qsTr("Button")
                    leadingIconCode: Lucide.Search
                    clearable: true
                }

                N.Input {
                    Layout.fillWidth: true
                    placeholderText: qsTr("Enter password")
                    text: "natiru-secret-2026"
                    leadingIconCode: Lucide.Lock
                    password: true
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingSmall

                N.Input {
                    Layout.fillWidth: true
                    text: "128.00"
                    prefixText: "$"
                    suffixText: "USD"
                    mono: true
                }

                N.Input {
                    Layout.fillWidth: true
                    text: "250"
                    suffixText: "ms"
                    mono: true
                    leadingIconCode: Lucide.Timer
                }

                N.Input {
                    Layout.fillWidth: true
                    placeholderText: qsTr("Pill search...")
                    leadingIconCode: Lucide.Sparkles
                    pill: true
                    clearable: true
                }
            }
        }
    }

    N.Surface {
        Layout.fillWidth: true
        Layout.preferredHeight: groupCol.implicitHeight + padding * 2
        material: N.Surface.Solid
        padding: Theme.spacingLarge

        Column {
            id: groupCol

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Theme.spacingMedium

            Text {
                text: qsTr("Composed with ButtonGroup")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
            }

            N.ButtonGroup {
                width: parent.width

                N.ButtonGroupText {
                    text: "https://"
                    iconCode: Lucide.Globe
                    size: N.Button.MD
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.MD
                    text: "natiru.dev/docs"
                    placeholderText: qsTr("domain")
                    mono: true
                    clearable: true
                }

                N.Button {
                    text: qsTr("Open")
                    trailingIconCode: Lucide.ArrowUpRight
                    size: N.Button.MD
                    variant: N.Button.Primary
                }
            }

            RowLayout {
                width: parent.width
                spacing: Theme.spacingMedium

                N.ButtonGroup {
                    Layout.fillWidth: true

                    N.Input {
                        objectName: "groupInput"
                        Layout.fillWidth: true
                        size: N.Input.SM
                        placeholderText: qsTr("Filter by keyword...")
                        leadingIconCode: Lucide.Search
                        clearable: true
                    }

                    N.Button {
                        text: qsTr("Search")
                        size: N.Button.SM
                        variant: N.Button.Outline
                    }
                }

                N.ButtonGroup {
                    Layout.fillWidth: true

                    N.ButtonGroupText {
                        text: "@"
                        size: N.Button.SM
                    }

                    N.Input {
                        Layout.fillWidth: true
                        size: N.Input.SM
                        variant: N.Input.Outline
                        text: "debiru"
                        placeholderText: qsTr("handle")
                    }

                    N.Button {
                        iconCode: Lucide.Copy
                        size: N.Button.SM
                        variant: N.Button.Outline
                        Accessible.name: qsTr("Copy handle")
                    }
                }
            }
        }
    }
}
