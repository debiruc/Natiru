pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property string lastEvent: qsTr("No action triggered yet")
    property bool autoApproveReads: true
    property bool streamTokens: true
    property bool removeLocalCache: false

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Tooltip")
        description: qsTr("Drop Tooltip inside any control with automatic viewport edge flipping and shortcut keycaps")

        Row {
            spacing: Theme.spacingSmall

            N.Button {
                text: qsTr("Top")
                iconCode: Lucide.ArrowUp

                N.Tooltip {
                    text: qsTr("Tooltip placed above")
                    placement: N.Tooltip.Top
                    delay: 180
                }
            }

            N.Button {
                text: qsTr("Bottom")
                iconCode: Lucide.ArrowDown

                N.Tooltip {
                    text: qsTr("Tooltip placed below")
                    placement: N.Tooltip.Bottom
                    delay: 180
                }
            }

            N.Button {
                text: qsTr("Left")
                iconCode: Lucide.ArrowLeft

                N.Tooltip {
                    text: qsTr("Placed on the left edge")
                    placement: N.Tooltip.Left
                    delay: 180
                }
            }

            N.Button {
                text: qsTr("Right")
                iconCode: Lucide.ArrowRight

                N.Tooltip {
                    text: qsTr("Placed on the right edge")
                    placement: N.Tooltip.Right
                    delay: 180
                }
            }

            N.Button {
                iconCode: Lucide.Copy
                iconOnly: true
                Accessible.name: qsTr("Copy command")

                N.Tooltip {
                    objectName: "copyTooltip"
                    text: qsTr("Copy command")
                    shortcut: "Ctrl+C"
                    delay: 180
                }
            }

            N.Badge {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Wrapped tip")
                tone: N.Badge.Info
                iconCode: Lucide.Info

                N.Tooltip {
                    objectName: "wrappedTooltip"
                    text: qsTr("Longer descriptions wrap cleanly within maxWidth and stay clamped inside the window bounds.")
                    maxWidth: 220
                    delay: 180
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Menu — Dropdown & Context Menu")
        description: qsTr("Keyboard arrows, Home/End, type-ahead, sections, checkable items, shortcuts, and destructive actions")

        headerExtra: [
            N.Badge {
                text: root.lastEvent
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    id: menuBtn

                    text: qsTr("Workspace Actions")
                    iconCode: Lucide.Menu
                    trailingIconCode: Lucide.ChevronDown
                    onClicked: actionMenu.toggleAt(menuBtn)
                }

                N.Button {
                    id: rightMenuBtn

                    text: qsTr("Align Right")
                    variant: N.Button.Outline
                    onClicked: actionMenu.toggleAt(rightMenuBtn, Qt.AlignRight)
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 40

                N.Surface {
                    anchors.fill: parent
                    fillColor: Theme.fillFaint
                    highlightEnabled: false
                    radius: Theme.radiusMedium

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.spacingSmall

                        N.Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            code: Lucide.MousePointerClick
                            size: 14
                            color: Theme.placeholderTextColor
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("Right-click anywhere here for context menu")
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }
                    }
                }

                MouseArea {
                    id: ctxZone

                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onPressed: mouse => ctxMenu.popupAt(ctxZone, mouse.x, mouse.y)
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Modal & ConfirmDialog")
        description: qsTr("Centered dimmed dialogs with pinned header/footer, scrollable body overflow, and destructive confirmation")

        Row {
            spacing: Theme.spacingSmall

            N.Button {
                text: qsTr("Open Form Modal")
                iconCode: Lucide.LayoutGrid
                variant: N.Button.Primary
                onClicked: formModal.open()
            }

            N.Button {
                text: qsTr("Scrollable Modal")
                iconCode: Lucide.FileText
                onClicked: longModal.open()
            }

            N.Button {
                text: qsTr("Confirm Action")
                iconCode: Lucide.Rocket
                variant: N.Button.Outline
                onClicked: deployConfirm.open()
            }

            N.Button {
                text: qsTr("Delete Workspace")
                iconCode: Lucide.Trash2
                variant: N.Button.Danger
                onClicked: deleteDialog.open()
            }
        }
    }

    N.Menu {
        id: actionMenu

        objectName: "actionMenu"
        anchorTarget: menuBtn

        N.MenuSection { text: qsTr("WORKSPACE") }

        N.MenuItem {
            text: qsTr("New Session")
            iconCode: Lucide.Plus
            shortcut: "Ctrl+N"
            onTriggered: root.lastEvent = qsTr("New Session")
        }

        N.MenuItem {
            text: qsTr("Rename Workspace")
            iconCode: Lucide.Pencil
            shortcut: "F2"
            onTriggered: root.lastEvent = qsTr("Rename Workspace")
        }

        N.MenuItem {
            text: qsTr("Export Transcript")
            description: qsTr("Save conversation as Markdown")
            iconCode: Lucide.Download
            onTriggered: root.lastEvent = qsTr("Export Transcript")
        }

        N.MenuSeparator {}

        N.MenuSection { text: qsTr("PREFERENCES") }

        N.MenuItem {
            text: qsTr("Auto-approve Reads")
            checkable: true
            checked: root.autoApproveReads
            closeOnTrigger: false
            onTriggered: {
                root.autoApproveReads = checked;
                root.lastEvent = checked ? qsTr("Auto-approve ON") : qsTr("Auto-approve OFF");
            }
        }

        N.MenuItem {
            text: qsTr("Stream Responses")
            checkable: true
            checked: root.streamTokens
            closeOnTrigger: false
            onTriggered: {
                root.streamTokens = checked;
                root.lastEvent = checked ? qsTr("Streaming ON") : qsTr("Streaming OFF");
            }
        }

        N.MenuItem {
            text: qsTr("Sync to Cloud")
            iconCode: Lucide.Cloud
            enabled: false
        }

        N.MenuSeparator {}

        N.MenuItem {
            text: qsTr("Delete Workspace")
            iconCode: Lucide.Trash2
            shortcut: "Del"
            destructive: true
            onTriggered: deleteDialog.open()
        }
    }

    N.Menu {
        id: ctxMenu

        N.MenuItem {
            text: qsTr("Copy Selection")
            iconCode: Lucide.Copy
            shortcut: "Ctrl+C"
            onTriggered: root.lastEvent = qsTr("Context: Copy")
        }

        N.MenuItem {
            text: qsTr("Inspect Element")
            iconCode: Lucide.Code
            shortcut: "Ctrl+Shift+I"
            onTriggered: root.lastEvent = qsTr("Context: Inspect")
        }

        N.MenuSeparator {}

        N.MenuItem {
            text: qsTr("Clear Output")
            iconCode: Lucide.Trash2
            destructive: true
            onTriggered: root.lastEvent = qsTr("Context: Cleared")
        }
    }

    N.Modal {
        id: formModal

        objectName: "formModal"
        size: N.Modal.MD
        title: qsTr("Create Workspace")
        description: qsTr("Configure model provider and default directory for this agent session")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Workspace Name")
                    required: true
                    target: modalNameInput
                }

                N.Input {
                    id: modalNameInput

                    Layout.fillWidth: true
                    placeholderText: qsTr("e.g. natiru-ui")
                    leadingIconCode: Lucide.Folder
                    clearable: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingXS

                N.Label {
                    text: qsTr("Provider")
                    target: modalProviderSelect
                }

                N.Select {
                    id: modalProviderSelect

                    Layout.fillWidth: true
                    model: ["Anthropic Claude", "OpenAI Compatible", "Google Gemini", "Local Ollama"]
                    currentIndex: 0
                }
            }

            N.Checkbox {
                text: qsTr("Initialize Git repository")
                description: qsTr("Create a clean commit after scaffolding workspace files")
                checked: true
            }
        }

        footer: [
            Item { Layout.fillWidth: true },
            N.Button {
                text: qsTr("Cancel")
                size: N.Button.SM
                variant: N.Button.Secondary
                onClicked: formModal.close()
            },
            N.Button {
                text: qsTr("Create")
                size: N.Button.SM
                variant: N.Button.Primary
                onClicked: {
                    root.lastEvent = modalNameInput.text.length > 0
                        ? qsTr("Created: %1").arg(modalNameInput.text)
                        : qsTr("Workspace created");
                    formModal.close();
                }
            }
        ]
    }

    N.Modal {
        id: longModal

        size: N.Modal.MD
        maxHeightRatio: 0.62
        title: qsTr("Release Notes")
        description: qsTr("Body overflows smoothly via ScrollRail while header and footer remain pinned")
        showHeaderDivider: true

        Repeater {
            model: 12

            N.Card {
                required property int index

                Layout.fillWidth: true
                padding: Theme.spacingMedium
                radius: Theme.radiusMedium
                variant: N.Card.Outline
                title: qsTr("Section %1 — Overlay Architecture").arg(index + 1)
                description: qsTr("All floating surfaces share unified SDF SurfacePlate borders, Overlay parenting, and synchronized OutCubic motion.")
            }
        }

        footer: [
            Item { Layout.fillWidth: true },
            N.Button {
                text: qsTr("Done")
                size: N.Button.SM
                variant: N.Button.Primary
                onClicked: longModal.close()
            }
        ]
    }

    N.ConfirmDialog {
        id: deployConfirm

        title: qsTr("Publish Theme Tokens?")
        message: qsTr("Export shared/tokens.json to both Qt Quick and GPUI targets so both backends stay in sync.")
        iconCode: Lucide.Rocket
        confirmText: qsTr("Publish")
        onConfirmed: root.lastEvent = qsTr("Published tokens")
        onCancelled: root.lastEvent = qsTr("Publish cancelled")
    }

    N.ConfirmDialog {
        id: deleteDialog

        objectName: "deleteDialog"
        tone: N.ConfirmDialog.Danger
        title: qsTr("Delete Workspace?")
        message: qsTr("This permanently removes the session history and saved tool approvals for this workspace. This action cannot be undone.")
        iconCode: Lucide.Trash2
        confirmText: qsTr("Delete")
        autoClose: false
        onConfirmed: {
            deleteDialog.loading = true;
            deleteTimer.restart();
        }
        onCancelled: root.lastEvent = qsTr("Delete cancelled")

        extraContent: [
            N.Checkbox {
                text: qsTr("Also delete local cache files")
                checked: root.removeLocalCache
                enabled: !deleteDialog.loading
                onToggled: root.removeLocalCache = checked
            }
        ]
    }

    Timer {
        id: deleteTimer

        interval: 650
        onTriggered: {
            deleteDialog.loading = false;
            root.lastEvent = qsTr("Workspace deleted");
            deleteDialog.close();
        }
    }
}
