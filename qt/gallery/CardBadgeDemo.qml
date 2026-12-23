pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property string pickedBackend: "qt"

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Badge — Variants, Semantic Tones & Indicators")
        description: qsTr("Soft (default), Solid and Outline pills across all six semantic tones")

        Column {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingSmall

                N.Badge { text: qsTr("Neutral"); tone: N.Badge.Neutral }
                N.Badge { text: qsTr("Accent"); tone: N.Badge.Accent }
                N.Badge { text: qsTr("Running"); tone: N.Badge.Success; dot: true }
                N.Badge { text: qsTr("Pending"); tone: N.Badge.Warn; dot: true }
                N.Badge { text: qsTr("Failed"); tone: N.Badge.Danger; dot: true }
                N.Badge { text: qsTr("Beta"); tone: N.Badge.Info; iconCode: Lucide.Sparkles }
            }

            Row {
                spacing: Theme.spacingSmall

                N.Badge { text: qsTr("Solid"); variant: N.Badge.Solid; tone: N.Badge.Neutral }
                N.Badge { text: qsTr("Primary"); variant: N.Badge.Solid; tone: N.Badge.Accent }
                N.Badge { text: qsTr("Passed"); variant: N.Badge.Solid; tone: N.Badge.Success; iconCode: Lucide.Check }
                N.Badge { text: qsTr("Warning"); variant: N.Badge.Solid; tone: N.Badge.Warn }
                N.Badge { text: qsTr("Critical"); variant: N.Badge.Solid; tone: N.Badge.Danger }
                N.Badge { text: qsTr("Info"); variant: N.Badge.Solid; tone: N.Badge.Info }
            }

            Row {
                spacing: Theme.spacingSmall

                N.Badge { text: qsTr("Outline"); variant: N.Badge.Outline; tone: N.Badge.Neutral }
                N.Badge { text: qsTr("Accent"); variant: N.Badge.Outline; tone: N.Badge.Accent }
                N.Badge { text: qsTr("v0.2.0"); variant: N.Badge.Outline; tone: N.Badge.Info; mono: true; pill: false }
                N.Badge { text: qsTr("SM Tag"); size: N.Badge.SM; tone: N.Badge.Success; dot: true }
                N.Badge { text: qsTr("SM Box"); size: N.Badge.SM; tone: N.Badge.Warn; pill: false; mono: true }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingMedium

        N.Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            variant: N.Card.Elevated
            title: qsTr("Structured Card")
            description: qsTr("Header, extra slot, body & footer")
            showHeaderDivider: true

            headerExtra: [
                N.Badge {
                    text: qsTr("Active")
                    tone: N.Badge.Success
                    size: N.Badge.SM
                    dot: true
                }
            ]

            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: qsTr("Card uses unified SDF SurfacePlate borders and separates header, content, and action footer cleanly.")
                color: Theme.mutedTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
            }

            footer: [
                Item { Layout.fillWidth: true },
                N.Button { text: qsTr("Cancel"); size: N.Button.SM; variant: N.Button.Ghost },
                N.Button { text: qsTr("Deploy"); size: N.Button.SM; variant: N.Button.Primary }
            ]
        }

        N.Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            variant: N.Card.Outline
            title: qsTr("Interactive Selectable Cards")
            description: qsTr("Click either backend card below")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.Card {
                    Layout.fillWidth: true
                    padding: Theme.spacingMedium
                    radius: Theme.radiusMedium
                    interactive: true
                    selected: root.pickedBackend === "qt"
                    title: qsTr("Qt Quick 6.8+")
                    description: qsTr("C++20 / QML / CurveRenderer")
                    onClicked: root.pickedBackend = "qt"

                    headerExtra: [
                        N.Badge {
                            text: qsTr("Ready")
                            tone: N.Badge.Accent
                            size: N.Badge.SM
                        }
                    ]
                }

                N.Card {
                    Layout.fillWidth: true
                    padding: Theme.spacingMedium
                    radius: Theme.radiusMedium
                    interactive: true
                    selected: root.pickedBackend === "gpui"
                    title: qsTr("GPUI (Rust)")
                    description: qsTr("Shared tokens.json & lucide font")
                    onClicked: root.pickedBackend = "gpui"

                    headerExtra: [
                        N.Badge {
                            text: qsTr("Planned")
                            tone: N.Badge.Neutral
                            size: N.Badge.SM
                        }
                    ]
                }
            }
        }
    }
}
