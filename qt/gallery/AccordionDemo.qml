pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool autoSyncTokens: true
    property bool strictLint: true
    property bool useProxy: false
    property string proxyEndpoint: "http://127.0.0.1:7890"

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Accordion — Bordered (Single-Open)")
        description: qsTr("Unified SurfacePlate shell with hairline dividers, subtitles, trailing badges, and arrow-key navigation")

        N.Accordion {
            Layout.fillWidth: true
            variant: N.Accordion.Bordered
            collapsible: true

            N.AccordionItem {
                value: "tokens"
                title: qsTr("Shared Design Tokens")
                subtitle: qsTr("Single tokens.json driving both Qt Quick and GPUI palettes")
                iconCode: Lucide.Palette
                expanded: true

                headerExtra: [
                    N.Badge {
                        text: qsTr("Active")
                        tone: N.Badge.Success
                        size: N.Badge.SM
                    }
                ]

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Dark and Light anchors, semantic tones, typography metrics, and corner radii are compiled from shared/tokens.json so native Qt and Rust builds stay visually identical.")
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 2

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Live palette reload on accent change")
                        color: Theme.textColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    N.Toggle {
                        size: N.Toggle.SM
                        checked: root.autoSyncTokens
                        onToggled: root.autoSyncTokens = checked
                    }
                }
            }

            N.AccordionItem {
                value: "lint"
                title: qsTr("Static Analysis & Lint Gates")
                subtitle: qsTr("Zero-warning qmllint and C++20 verification")
                iconCode: Lucide.Shield

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Treat all qmllint diagnostics as build errors")
                        color: Theme.textColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    N.Toggle {
                        size: N.Toggle.SM
                        checked: root.strictLint
                        onToggled: root.strictLint = checked
                    }
                }
            }

            N.AccordionItem {
                value: "a11y"
                title: qsTr("Keyboard Navigation")
                subtitle: qsTr("Up/Down/Home/End focus traversal with Space/Enter toggle")
                iconCode: Lucide.Keyboard

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Tab onto any Accordion header, then use Up and Down arrows to step across sibling sections or Home/End to jump to the edges.")
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }

            N.AccordionItem {
                value: "sso"
                title: qsTr("Enterprise SSO Policies")
                subtitle: qsTr("Managed by workspace administrator")
                iconCode: Lucide.Lock
                enabled: false
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Accordion — Separated (Multi-Open Agent Trace)")
        description: qsTr("Independent SurfacePlate cards with multiple: true, compact SM density, and Expand/Collapse All")

        headerExtra: [
            Row {
                spacing: Theme.spacingXS

                N.Button {
                    text: qsTr("Expand All")
                    size: N.Button.XS
                    variant: N.Button.Ghost
                    onClicked: traceAccordion.expandAll()
                }

                N.Button {
                    text: qsTr("Collapse All")
                    size: N.Button.XS
                    variant: N.Button.Ghost
                    onClicked: traceAccordion.collapseAll()
                }
            }
        ]

        N.Accordion {
            id: traceAccordion

            Layout.fillWidth: true
            variant: N.Accordion.Separated
            size: N.Accordion.SM
            multiple: true

            N.AccordionItem {
                value: "thinking"
                title: qsTr("Thought for 1.8s")
                iconCode: Lucide.Sparkles
                expanded: true

                headerExtra: [
                    N.Badge {
                        text: qsTr("Reasoning")
                        tone: N.Badge.Accent
                        size: N.Badge.SM
                    }
                ]

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Qt Quick Rectangle clip operates on rectangular bounding boxes only. Switching Skeleton to Shape.CurveRenderer + LinearGradient PadSpread guarantees exact sub-pixel corner and circle clipping.")
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }

            N.AccordionItem {
                value: "read"
                title: qsTr("read_file · Skeleton.qml")
                iconCode: Lucide.BookOpen
                expanded: true

                headerExtra: [
                    N.Badge {
                        text: qsTr("12 ms")
                        tone: N.Badge.Success
                        size: N.Badge.SM
                        mono: true
                    }
                ]

                Text {
                    Layout.fillWidth: true
                    text: qsTr("Lines 1-125 inspected · replaced child shimmer Rectangle with PathSvg CurveRenderer gradient.")
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
            }

            N.AccordionItem {
                value: "lint"
                title: qsTr("run_command · all_qmllint")
                iconCode: Lucide.Terminal

                headerExtra: [
                    N.Badge {
                        text: qsTr("0 warnings")
                        tone: N.Badge.Success
                        size: N.Badge.SM
                    }
                ]

                Text {
                    Layout.fillWidth: true
                    text: qsTr("[5/5] qmllint passed across Natiru.Components and NatiruGallery with 0 warnings.")
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.monoFontFamily
                    font.pixelSize: Theme.fontSizeMicro
                    renderType: Text.QtRendering
                }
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
            title: qsTr("Flush (Always One Open)")

            N.Accordion {
                Layout.fillWidth: true
                variant: N.Accordion.Flush
                size: N.Accordion.SM
                collapsible: false

                N.AccordionItem {
                    value: "q1"
                    title: qsTr("Can AccordionItem work standalone?")
                    expanded: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Yes — drop a single AccordionItem anywhere without wrapping it in an Accordion container.")
                        color: Theme.mutedTextColor
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }
                }

                N.AccordionItem {
                    value: "q2"
                    title: qsTr("Does it support Repeater children?")

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Accordion tracks dynamic children automatically, so Repeater-generated items wire into single/multi selection seamlessly.")
                        color: Theme.mutedTextColor
                        wrapMode: Text.Wrap
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }
                }
            }
        }

        N.Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.alignment: Qt.AlignTop
            title: qsTr("Standalone AccordionItem")

            N.AccordionItem {
                Layout.fillWidth: true
                title: qsTr("Network Proxy Override")
                subtitle: qsTr("Optional HTTP proxy for model requests")
                iconCode: Lucide.Globe
                expanded: true

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Enable custom proxy")
                        color: Theme.textColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    N.Toggle {
                        size: N.Toggle.SM
                        checked: root.useProxy
                        onToggled: root.useProxy = checked
                    }
                }

                N.Input {
                    Layout.fillWidth: true
                    size: N.Input.SM
                    enabled: root.useProxy
                    mono: true
                    text: root.proxyEndpoint
                    onTextEdited: t => root.proxyEndpoint = t
                }
            }
        }
    }
}
