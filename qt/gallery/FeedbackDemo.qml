pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property int toastPosition: N.ToastHost.BottomRight
    property bool toastStacked: true
    property real progressValue: 64
    property bool shimmerOn: true

    signal toastPositionSelected(int pos)
    signal toastStackedToggled(bool stacked)
    signal toastExpandedRequested(bool expanded)

    spacing: Theme.spacingMedium

    // Hooks for automated screenshot verification of collapsed and expanded Sonner stacks
    Item {
        objectName: "toastShowcase"
        visible: false

        function open() {
            root.toastExpandedRequested(false);
            N.Toasts.success(qsTr("Workspace deployed"), qsTr("Build v0.4.2 passed all lint gates"), { duration: 10000 });
            N.Toasts.warn(qsTr("Context near limit"), qsTr("88% of 128k token window used"), { duration: 10000 });
            N.Toasts.error(qsTr("Provider timeout"), qsTr("Retrying connection to endpoint..."), {
                duration: 10000,
                actionText: qsTr("Retry")
            });
        }
    }

    Item {
        objectName: "toastShowcaseExpanded"
        visible: false

        function open() {
            root.toastExpandedRequested(true);
            N.Toasts.info(qsTr("Indexing files"), qsTr("Scanning 42 modules in workspace"), { duration: 10000 });
            N.Toasts.success(qsTr("Workspace deployed"), qsTr("Build v0.4.2 passed all lint gates"), { duration: 10000 });
            N.Toasts.warn(qsTr("Context near limit"), qsTr("88% of 128k token window used"), { duration: 10000 });
            N.Toasts.error(qsTr("Provider timeout"), qsTr("Retrying connection to endpoint..."), {
                duration: 10000,
                actionText: qsTr("Retry")
            });
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Toast & ToastHost")
        description: qsTr("Sonner-style depth stacking (hover to expand), neutral SurfacePlate cards, solid semantic badges, and 6 anchor positions")

        headerExtra: [
            Row {
                spacing: Theme.spacingMedium

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingXS

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Stack")
                        color: Theme.mutedTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        renderType: Text.QtRendering
                    }

                    N.Toggle {
                        anchors.verticalCenter: parent.verticalCenter
                        size: N.Toggle.SM
                        controlled: true
                        checked: root.toastStacked
                        onToggled: root.toastStackedToggled(!root.toastStacked)
                    }
                }

                N.TabBar {
                    size: N.TabBar.SM
                    controlled: true
                    currentValue: root.toastPosition
                    onActivated: value => root.toastPositionSelected(Number(value))

                    N.Tab { text: qsTr("BR"); value: N.ToastHost.BottomRight }
                    N.Tab { text: qsTr("BC"); value: N.ToastHost.BottomCenter }
                    N.Tab { text: qsTr("TR"); value: N.ToastHost.TopRight }
                    N.Tab { text: qsTr("TC"); value: N.ToastHost.TopCenter }
                }
            }
        ]

        Row {
            spacing: Theme.spacingSmall

            N.Button {
                text: qsTr("Neutral")
                size: N.Button.SM
                onClicked: N.Toasts.show(qsTr("Copied to clipboard"), qsTr("Shared tokens path ready to paste"))
            }

            N.Button {
                text: qsTr("Info")
                iconCode: Lucide.Info
                size: N.Button.SM
                onClicked: N.Toasts.info(qsTr("Indexing files"), qsTr("Scanning 42 modules in workspace"))
            }

            N.Button {
                text: qsTr("Success")
                iconCode: Lucide.Check
                size: N.Button.SM
                variant: N.Button.Primary
                onClicked: N.Toasts.success(qsTr("Build succeeded"), qsTr("Zero qmllint warnings across all modules"))
            }

            N.Button {
                text: qsTr("Warning")
                iconCode: Lucide.AlertTriangle
                size: N.Button.SM
                onClicked: N.Toasts.warn(qsTr("Rate limit near"), qsTr("88% of hourly token quota used"))
            }

            N.Button {
                text: qsTr("Error + Action")
                iconCode: Lucide.XCircle
                size: N.Button.SM
                variant: N.Button.Danger
                onClicked: N.Toasts.error(qsTr("Connection dropped"), qsTr("Unable to reach model gateway"), {
                    actionText: qsTr("Retry"),
                    onAction: () => N.Toasts.info(qsTr("Reconnecting..."))
                })
            }

            N.Button {
                text: qsTr("Clear")
                size: N.Button.SM
                variant: N.Button.Ghost
                onClicked: N.Toasts.clear()
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingMedium

        N.Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            Layout.alignment: Qt.AlignTop
            title: qsTr("Progress — Bar & Ring")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                N.Progress {
                    Layout.fillWidth: true
                    label: qsTr("Context Window")
                    value: root.progressValue
                    showValue: true
                    valueFormatter: v => Math.round(v * 1.28) + "k / 128k"
                }

                N.Progress {
                    Layout.fillWidth: true
                    size: N.Progress.SM
                    tone: N.Progress.Success
                    value: Math.min(100, root.progressValue + 20)
                }

                N.Progress {
                    Layout.fillWidth: true
                    size: N.Progress.LG
                    tone: root.progressValue > 80 ? N.Progress.Danger : N.Progress.Warn
                    value: root.progressValue
                }

                N.Progress {
                    Layout.fillWidth: true
                    label: qsTr("Indeterminate Sync")
                    tone: N.Progress.Info
                    indeterminate: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingMedium

                    N.Slider {
                        Layout.fillWidth: true
                        size: N.Slider.SM
                        from: 0
                        to: 100
                        value: root.progressValue
                        onMoved: v => root.progressValue = v
                    }

                    Row {
                        spacing: Theme.spacingMedium

                        N.Progress {
                            anchors.verticalCenter: parent.verticalCenter
                            variant: N.Progress.Ring
                            size: N.Progress.SM
                            tone: N.Progress.Success
                            value: Math.min(100, root.progressValue + 20)
                        }

                        N.Progress {
                            anchors.verticalCenter: parent.verticalCenter
                            variant: N.Progress.Ring
                            size: N.Progress.MD
                            value: root.progressValue
                            showValue: true
                        }

                        N.Progress {
                            anchors.verticalCenter: parent.verticalCenter
                            variant: N.Progress.Ring
                            size: N.Progress.LG
                            tone: N.Progress.Info
                            value: root.progressValue
                            showValue: true
                        }

                        N.Progress {
                            anchors.verticalCenter: parent.verticalCenter
                            variant: N.Progress.Ring
                            size: N.Progress.MD
                            tone: N.Progress.Neutral
                            indeterminate: true
                        }
                    }
                }
            }
        }

        N.Card {
            Layout.fillWidth: true
            Layout.preferredWidth: 2
            Layout.alignment: Qt.AlignTop
            title: qsTr("Spinner")

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingLarge

                Row {
                    spacing: Theme.spacingLarge

                    N.Spinner { anchors.verticalCenter: parent.verticalCenter; size: N.Spinner.XS }
                    N.Spinner { anchors.verticalCenter: parent.verticalCenter; size: N.Spinner.SM; tone: N.Spinner.Neutral }
                    N.Spinner { anchors.verticalCenter: parent.verticalCenter; size: N.Spinner.MD; tone: N.Spinner.Accent }
                    N.Spinner { anchors.verticalCenter: parent.verticalCenter; size: N.Spinner.LG; tone: N.Spinner.Muted }
                }

                N.Divider { Layout.fillWidth: true }

                N.Spinner {
                    size: N.Spinner.SM
                    text: qsTr("Indexing workspace...")
                }

                N.Spinner {
                    Layout.alignment: Qt.AlignHCenter
                    size: N.Spinner.LG
                    text: qsTr("Connecting to gateway")
                    labelPosition: N.Spinner.Bottom
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("ShimmerText")
        description: qsTr("Glyph-masked highlight sweep rendered by a layer effect shader; idle text stays zero-FBO")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            N.ShimmerText {
                Layout.fillWidth: true
                text: qsTr("Indexing workspace files")
                font: Qt.font({ family: Theme.fontFamily, pixelSize: Theme.fontSizeTitle - 2, weight: Font.DemiBold })
                running: root.shimmerOn
            }

            N.ShimmerText {
                Layout.fillWidth: true
                text: qsTr("Re-indexing 42 modules and reconciling embeddings across the workspace cache")
                color: Theme.mutedTextColor
                font: Qt.font({ family: Theme.fontFamily, pixelSize: Theme.fontSizeSmall })
                elide: Text.ElideRight
                running: root.shimmerOn
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                N.ShimmerText {
                    text: qsTr("Uploading · 64%")
                    font: Qt.font({ family: Theme.fontFamily, pixelSize: Theme.fontSizeMedium, weight: Font.Medium })
                    running: root.shimmerOn
                }

                N.ShimmerText {
                    text: qsTr("Processing document")
                    color: Theme.accentColor
                    shimmerColor: Theme.isDark ? Theme.brightTextColor : Theme.mix(Theme.accentColor, Theme.brightTextColor, 0.55)
                    font: Qt.font({ family: Theme.fontFamily, pixelSize: Theme.fontSizeMedium, weight: Font.Medium })
                    running: root.shimmerOn
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Skeleton")
        description: qsTr("Analytical SDF shimmer placeholders for avatars, multi-line text blocks, tags, and controls")

        headerExtra: [
            Row {
                spacing: Theme.spacingSmall

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Shimmer")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }

                N.Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Toggle.SM
                    checked: root.shimmerOn
                    onToggled: root.shimmerOn = checked
                }
            }
        ]

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingXL

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 2
                spacing: Theme.spacingMedium

                N.Skeleton {
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: 44
                    Layout.preferredHeight: 44
                    shape: N.Skeleton.Circle
                    animated: root.shimmerOn
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSmall

                    N.Skeleton {
                        Layout.preferredWidth: 160
                        Layout.preferredHeight: 14
                        shape: N.Skeleton.Text
                        animated: root.shimmerOn
                    }

                    N.Skeleton {
                        Layout.fillWidth: true
                        lines: 3
                        lineHeight: 11
                        lineSpacing: 8
                        lastLineWidth: 0.62
                        animated: root.shimmerOn
                    }

                    Row {
                        spacing: Theme.spacingSmall

                        N.Skeleton { width: 64; height: 22; shape: N.Skeleton.Pill; animated: root.shimmerOn }
                        N.Skeleton { width: 80; height: 22; shape: N.Skeleton.Pill; animated: root.shimmerOn }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: Theme.spacingSmall

                N.Skeleton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 68
                    shape: N.Skeleton.Rounded
                    animated: root.shimmerOn
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.spacingSmall

                    N.Skeleton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        shape: N.Skeleton.Rounded
                        animated: root.shimmerOn
                    }

                    N.Skeleton {
                        Layout.preferredWidth: 72
                        Layout.preferredHeight: 30
                        shape: N.Skeleton.Rounded
                        animated: root.shimmerOn
                    }
                }
            }
        }
    }
}
