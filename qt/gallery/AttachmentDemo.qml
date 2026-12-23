pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool readyState: true
    property string lastAction: qsTr("No action triggered yet")

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Attachment — States")
        description: qsTr("Idle, uploading, processing, error, and done states with destructive treatment and title shimmer")

        headerExtra: [
            N.Badge {
                text: root.lastAction
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        Flow {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            N.Attachment {
                name: qsTr("selected-file.pdf")
                detail: qsTr("Ready to upload")
                status: N.Attachment.Idle
                iconCode: Lucide.FileText
                onClicked: root.lastAction = qsTr("Clicked: selected-file.pdf")
            }

            N.Attachment {
                name: qsTr("design-system.zip")
                detail: qsTr("Uploading · 64%")
                status: N.Attachment.Uploading
                iconCode: Lucide.FileArchive
                onClicked: root.lastAction = qsTr("Clicked: design-system.zip")
            }

            N.Attachment {
                name: qsTr("market-research.pdf")
                detail: qsTr("Processing document")
                status: N.Attachment.Processing
                iconCode: Lucide.FileText
                onClicked: root.lastAction = qsTr("Clicked: market-research.pdf")
            }

            N.Attachment {
                name: qsTr("financial-model.xlsx")
                detail: qsTr("Upload failed. Try again.")
                status: N.Attachment.Error
                iconCode: Lucide.FileSpreadsheet
                onClicked: root.lastAction = qsTr("Clicked: financial-model.xlsx")
            }

            N.Attachment {
                name: qsTr("uploaded-report.pdf")
                detail: qsTr("Uploaded · 1.8 MB")
                status: N.Attachment.Done
                iconCode: Lucide.FileCheck
                onClicked: root.lastAction = qsTr("Clicked: uploaded-report.pdf")
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Attachment — Sizes & Removable")
        description: qsTr("Default, sm, and xs sizes with media slot, actions rail, and full-card trigger")

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            N.Attachment {
                name: qsTr("default-attachment.pdf")
                detail: qsTr("PDF · 2.4 MB")
                size: N.Attachment.MD
                iconCode: Lucide.FileText
                removable: true
                onClicked: root.lastAction = qsTr("Clicked: default-attachment.pdf")
                onRemoveRequested: root.lastAction = qsTr("Remove: default-attachment.pdf")
            }

            N.Attachment {
                name: qsTr("small-attachment.pdf")
                detail: qsTr("PDF · 2.4 MB")
                size: N.Attachment.SM
                iconCode: Lucide.FileText
                removable: true
                onClicked: root.lastAction = qsTr("Clicked: small-attachment.pdf")
                onRemoveRequested: root.lastAction = qsTr("Remove: small-attachment.pdf")
            }

            N.Attachment {
                name: qsTr("extra-small.pdf")
                detail: qsTr("PDF")
                size: N.Attachment.XS
                iconCode: Lucide.FileText
                removable: true
                onClicked: root.lastAction = qsTr("Clicked: extra-small.pdf")
                onRemoveRequested: root.lastAction = qsTr("Remove: extra-small.pdf")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            N.Attachment {
                name: qsTr("report.pdf")
                detail: qsTr("1.2 MB")
                enabled: root.readyState
                iconCode: Lucide.FileText
                onClicked: root.lastAction = qsTr("Clicked: report.pdf")
            }

            N.Attachment {
                name: qsTr("diagram.png")
                detail: qsTr("312 KB")
                mediaVariant: N.Attachment.Image
                enabled: root.readyState
                onClicked: root.lastAction = qsTr("Clicked: diagram.png")
            }

            N.Toggle {
                Layout.alignment: Qt.AlignVCenter
                size: N.Toggle.SM
                text: qsTr("Enable attachments")
                checked: root.readyState
                onToggled: root.readyState = checked
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Attachment — Vertical & Group")
        description: qsTr("Vertical card media layout plus horizontally scrollable, snapping AttachmentGroup with edge fades")

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            N.Attachment {
                name: qsTr("workspace.png")
                detail: qsTr("PNG · 820 KB")
                orientation: N.Attachment.Vertical
                mediaVariant: N.Attachment.Image
                iconCode: Lucide.Image
                removable: true
                onClicked: root.lastAction = qsTr("Clicked: workspace.png")
                onRemoveRequested: root.lastAction = qsTr("Remove: workspace.png")
            }

            N.Attachment {
                name: qsTr("desk-reference.jpg")
                detail: qsTr("JPG · 1.1 MB")
                orientation: N.Attachment.Vertical
                mediaVariant: N.Attachment.Image
                iconCode: Lucide.Image
                onClicked: root.lastAction = qsTr("Clicked: desk-reference.jpg")
            }

            N.AttachmentGroup {
                Layout.fillWidth: true
                Layout.preferredHeight: 62

                N.Attachment {
                    name: qsTr("briefing-notes.pdf")
                    detail: qsTr("PDF · 1.4 MB")
                    iconCode: Lucide.FileText
                    onClicked: root.lastAction = qsTr("Clicked: briefing-notes.pdf")
                }

                N.Attachment {
                    name: qsTr("customers.csv")
                    detail: qsTr("CSV · 18 KB")
                    iconCode: Lucide.FileSpreadsheet
                    onClicked: root.lastAction = qsTr("Clicked: customers.csv")
                }

                N.Attachment {
                    name: qsTr("renderer.tsx")
                    detail: qsTr("TSX · 12 KB")
                    iconCode: Lucide.FileCode
                    onClicked: root.lastAction = qsTr("Clicked: renderer.tsx")
                }

                N.Attachment {
                    name: qsTr("message-notes.md")
                    detail: qsTr("MD · 6 KB")
                    iconCode: Lucide.FileText
                    onClicked: root.lastAction = qsTr("Clicked: message-notes.md")
                }
            }
        }
    }
}
