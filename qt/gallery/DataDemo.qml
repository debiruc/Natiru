pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property bool sortable: true
    property bool paginated: true
    property bool showEmpty: false
    property string lastEvent: qsTr("Click a row or checkbox to select")

    readonly property var members: [
        { name: "Ada Lovelace", role: qsTr("Engineering"), status: N.Avatar.Online, files: 128, commits: 342, updated: "2m ago", active: true },
        { name: "Grace Hopper", role: qsTr("Compiler"), status: N.Avatar.Busy, files: 94, commits: 287, updated: "14m ago", active: true },
        { name: "Alan Turing", role: qsTr("Research"), status: N.Avatar.Away, files: 76, commits: 203, updated: "1h ago", active: false },
        { name: "Margaret Hamilton", role: qsTr("Platform"), status: N.Avatar.Online, files: 61, commits: 158, updated: "3h ago", active: true },
        { name: "Linus Torvalds", role: qsTr("Kernel"), status: N.Avatar.Offline, files: 58, commits: 121, updated: "Yesterday", active: true },
        { name: "Barbara Liskov", role: qsTr("Architecture"), status: N.Avatar.None, files: 42, commits: 97, updated: "2d ago", active: false },
        { name: "Ken Thompson", role: qsTr("Systems"), status: N.Avatar.Online, files: 51, commits: 143, updated: "5h ago", active: true },
        { name: "Donald Knuth", role: qsTr("Algorithms"), status: N.Avatar.Away, files: 47, commits: 132, updated: "8h ago", active: true },
        { name: "Frances Allen", role: qsTr("Compilers"), status: N.Avatar.Online, files: 39, commits: 88, updated: "12h ago", active: false },
        { name: "Edsger Dijkstra", role: qsTr("Verification"), status: N.Avatar.Busy, files: 34, commits: 76, updated: "1d ago", active: true },
        { name: "Niklaus Wirth", role: qsTr("Languages"), status: N.Avatar.None, files: 31, commits: 64, updated: "2d ago", active: true },
        { name: "Dennis Ritchie", role: qsTr("Systems"), status: N.Avatar.Online, files: 29, commits: 59, updated: "3d ago", active: true }
    ]

    readonly property string samplePhoto: "data:image/svg+xml;utf8,"
        + "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64'>"
        + "<rect width='64' height='64' fill='%23425a8c'/>"
        + "<circle cx='32' cy='24' r='12' fill='%23f0c8a0'/>"
        + "<path d='M10 64c2-14 11-22 22-22s20 8 22 22z' fill='%23e8eef8'/>"
        + "</svg>"

    spacing: Theme.spacingMedium

    // Automation hooks for screenshot verification of sorting, selection, pagination, and empty state
    Item {
        objectName: "dataTableHook"
        visible: false

        function open() {
            memberTable.setSort("commits", true);
            memberTable.toggleRowSelection(0);
            memberTable.toggleRowSelection(2);
            root.lastEvent = qsTr("Sorted by commits desc, 2 rows selected");
        }
    }

    Item {
        objectName: "dataEmptyHook"
        visible: false

        function open() {
            root.showEmpty = true;
        }
    }

    Item {
        objectName: "dataColumnsHook"
        visible: false

        function open() {
            memberTable.setColumnVisible("role", false);
            memberTable.setColumnWidth("files", 140);
            memberTable.setColumnVisible("commits", true);
            root.lastEvent = qsTr("Team hidden, Files resized");
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Kbd — Shortcut Keycaps")
        description: qsTr("Combo strings split on + and key arrays render individual keycaps; SM and MD sizes")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingMedium

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Default")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }

                N.Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Ctrl+Shift+P"
                }

                N.Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Esc"
                    size: N.Kbd.SM
                }

                N.Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    keys: ["⌘", "K"]
                }

                N.Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    keys: ["Ctrl", "Alt", "Del"]
                    size: N.Kbd.SM
                }

                N.Kbd {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Ctrl++"
                    size: N.Kbd.SM
                }
            }

            Row {
                spacing: Theme.spacingSmall

                N.Button {
                    text: qsTr("Command Palette")

                    N.Tooltip {
                        text: qsTr("Open command palette")
                        shortcut: "Ctrl+K"
                    }
                }

                N.Button {
                    text: qsTr("Save")
                    iconCode: Lucide.Save

                    N.Tooltip {
                        text: qsTr("Save all files")
                        shortcut: "Ctrl+S"
                    }
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Avatar & AvatarGroup")
        description: qsTr("Initials or photo avatars with optional presence dot; overlapping stacks cap at maxVisible and show a +N counter")

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            Row {
                spacing: Theme.spacingMedium

                N.Avatar { anchors.verticalCenter: parent.verticalCenter; name: "Ada Lovelace"; size: N.Avatar.XS }
                N.Avatar { anchors.verticalCenter: parent.verticalCenter; name: "Grace Hopper"; size: N.Avatar.SM; status: N.Avatar.Online }
                N.Avatar { anchors.verticalCenter: parent.verticalCenter; name: "Alan Turing"; size: N.Avatar.MD; status: N.Avatar.Busy }
                N.Avatar { anchors.verticalCenter: parent.verticalCenter; name: "Margaret Hamilton"; size: N.Avatar.LG; status: N.Avatar.Away }
                N.Avatar {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "Linus Torvalds"
                    size: N.Avatar.LG
                    shape: N.Avatar.Rounded
                    status: N.Avatar.Offline
                }
                N.Avatar {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "Barbara Liskov"
                    size: N.Avatar.MD
                    shape: N.Avatar.Rounded
                    tint: Theme.infoColor
                }
                N.Avatar {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "Photo Circle"
                    size: N.Avatar.MD
                    source: root.samplePhoto
                }
                N.Avatar {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "Photo Rounded"
                    size: N.Avatar.LG
                    shape: N.Avatar.Rounded
                    source: root.samplePhoto
                }
            }

            Row {
                spacing: Theme.spacingLarge

                N.AvatarGroup {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Avatar.SM
                    model: root.members
                    maxVisible: 4
                }

                N.AvatarGroup {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Avatar.MD
                    model: root.members
                    maxVisible: 3
                }

                N.AvatarGroup {
                    anchors.verticalCenter: parent.verticalCenter
                    size: N.Avatar.LG
                    model: root.members
                    maxVisible: 5
                    overlap: 0.34
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.spacingSmall

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("Declarative children:")
                        color: Theme.faintTextColor
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeMicro
                    }

                    N.AvatarGroup {
                        anchors.verticalCenter: parent.verticalCenter
                        size: N.Avatar.SM
                        maxVisible: 2

                        N.Avatar { name: "Qt" }
                        N.Avatar { name: "GPUI"; tint: Theme.successColor }
                        N.Avatar { name: "Tokens"; tint: Theme.warnColor }
                    }
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Table — Data Rows")
        description: qsTr("Sortable headers, draggable column widths, column visibility, checkbox selection with select-all, and pagination")
        headerExtra: [
            N.Toggle {
                text: qsTr("Sort")
                size: N.Toggle.SM
                checked: root.sortable
                onToggled: root.sortable = checked
            },
            N.Toggle {
                text: qsTr("Pages")
                size: N.Toggle.SM
                checked: root.paginated
                onToggled: root.paginated = checked
            },
            N.Toggle {
                text: qsTr("Empty")
                size: N.Toggle.SM
                checked: root.showEmpty
                onToggled: root.showEmpty = checked
            },
            N.Button {
                id: columnsBtn

                text: qsTr("Columns")
                iconCode: Lucide.Columns3
                trailingIconCode: Lucide.ChevronDown
                size: N.Button.XS
                variant: N.Button.Outline
                onClicked: columnsMenu.toggleAt(columnsBtn)
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.Input {
                    Layout.preferredWidth: 240
                    size: N.Input.SM
                    placeholderText: qsTr("Filter members...")
                    leadingIconCode: Lucide.Search
                    clearable: true
                    onTextEdited: text => memberTable.setColumnFilter("name", text)
                    onCleared: memberTable.setColumnFilter("name", "")
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            N.Table {
                id: memberTable

                Layout.fillWidth: true
                Layout.preferredHeight: 320
                rows: root.showEmpty ? [] : root.members
                sortable: root.sortable
                paginated: root.paginated
                pageSize: 5
                selectionMode: N.Table.Multiple
                showCheckboxColumn: true
                striped: true
                emptyText: qsTr("No members match the current filter")
                emptyDescription: qsTr("Adjust the search or clear active column filters")
                onRowClicked: (row, data) => root.lastEvent = qsTr("Clicked row %1: %2").arg(row).arg(data.name)
                onSelectionChanged: root.lastEvent = memberTable.selectionCount > 0
                    ? qsTr("%1 row(s) selected").arg(memberTable.selectionCount)
                    : qsTr("Selection cleared")
                onSortRequested: (key, desc) => root.lastEvent = qsTr("Sort by %1 (%2)").arg(key).arg(desc ? qsTr("desc") : qsTr("asc"))
                onColumnResized: (key, width) => root.lastEvent = qsTr("Resized %1 to %2px").arg(key).arg(Math.round(width))
                onColumnVisibilityChanged: (key, visible) => root.lastEvent = qsTr("Column %1 %2").arg(key).arg(visible ? qsTr("shown") : qsTr("hidden"))
                onPageNavigated: page => root.lastEvent = qsTr("Page %1").arg(page + 1)

                N.TableColumn {
                    key: "name"
                    title: qsTr("Member")
                    stretch: 1.6
                    sortable: true
                    minWidth: 150
                    cellTemplate: Component {
                        Item {
                            id: memberCell

                            property var row: undefined

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: Theme.spacingSmall

                                N.Avatar {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: memberCell.row ? String(memberCell.row.name) : ""
                                    size: N.Avatar.XS
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, memberCell.width - 30)
                                    text: memberCell.row ? String(memberCell.row.name) : ""
                                    color: Theme.textColor
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeMedium
                                    font.weight: Font.Medium
                                    renderType: Text.QtRendering
                                }
                            }
                        }
                    }
                }

                N.TableColumn {
                    key: "role"
                    title: qsTr("Team")
                    sortable: true
                }

                N.TableColumn {
                    key: "files"
                    title: qsTr("Files")
                    width: 76
                    alignment: Qt.AlignRight
                    sortable: true
                    sort: "number"
                    formatter: v => Number(v).toLocaleString()
                }

                N.TableColumn {
                    key: "commits"
                    title: qsTr("Commits")
                    width: 88
                    alignment: Qt.AlignRight
                    sortable: true
                    sort: "number"
                }

                N.TableColumn {
                    key: "updated"
                    title: qsTr("Updated")
                    width: 96
                    alignment: Qt.AlignRight
                    mono: true
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.lastEvent
                color: Theme.faintTextColor
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMicro
                renderType: Text.QtRendering
            }
        }
    }

    N.Menu {
        id: columnsMenu

        N.MenuSection { text: qsTr("COLUMNS") }

        N.MenuItem {
            text: qsTr("Member")
            checkable: true
            checked: memberTable.isColumnVisible("name")
            closeOnTrigger: false
            onTriggered: memberTable.setColumnVisible("name", checked)
        }

        N.MenuItem {
            text: qsTr("Team")
            checkable: true
            checked: memberTable.isColumnVisible("role")
            closeOnTrigger: false
            onTriggered: memberTable.setColumnVisible("role", checked)
        }

        N.MenuItem {
            text: qsTr("Files")
            checkable: true
            checked: memberTable.isColumnVisible("files")
            closeOnTrigger: false
            onTriggered: memberTable.setColumnVisible("files", checked)
        }

        N.MenuItem {
            text: qsTr("Commits")
            checkable: true
            checked: memberTable.isColumnVisible("commits")
            closeOnTrigger: false
            onTriggered: memberTable.setColumnVisible("commits", checked)
        }

        N.MenuItem {
            text: qsTr("Updated")
            checkable: true
            checked: memberTable.isColumnVisible("updated")
            closeOnTrigger: false
            onTriggered: memberTable.setColumnVisible("updated", checked)
        }

        N.MenuSeparator {}

        N.MenuItem {
            text: qsTr("Reset Column Widths")
            iconCode: Lucide.RotateCcw
            onTriggered: memberTable.resetColumnWidths()
        }
    }
}
