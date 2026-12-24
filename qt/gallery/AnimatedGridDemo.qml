pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N
import Natiru.Icons

ColumnLayout {
    id: root

    property string categoryFilter: "all"
    property string searchQuery: ""
    property string columnMode: "auto"
    property int nextAddedId: 100
    property int stressTotal: 36
    property string stressFilter: "all"
    property real stressRowHeight: 42
    property bool stressAnimated: true
    property real lastSyncMs: 0

    property var catalogItems: root._initialCatalog()
    property var stressItems: root._makeStressItems(36)

    function _initialCatalog() {
        return [
            { id: "anthropic", name: "Anthropic", category: "ai", endpoint: "api.anthropic.com", desc: "Primary reasoning & coding endpoints with prompt caching", models: 6, icon: Lucide.Sparkles, latency: "142ms" },
            { id: "openai", name: "OpenAI", category: "ai", endpoint: "api.openai.com", desc: "Chat Completions and Responses API gateway", models: 9, icon: Lucide.Bot, latency: "118ms" },
            { id: "cloudflare", name: "Cloudflare Edge", category: "network", endpoint: "edge.cloudflare.net", desc: "Global edge routing and DDoS shield", models: 4, icon: Lucide.Globe, latency: "24ms" },
            { id: "postgres", name: "Postgres Cluster", category: "storage", endpoint: "db.internal:5432", desc: "Primary relational store with streaming replicas", models: 3, icon: Lucide.Database, latency: "6ms" },
            { id: "gpu-pool", name: "H200 Worker Pool", category: "compute", endpoint: "gpu-us-west.local", desc: "Dedicated multi-node inference cluster", models: 8, icon: Lucide.Cpu, latency: "31ms" },
            { id: "ollama", name: "Local Ollama", category: "ai", endpoint: "127.0.0.1:11434", desc: "Offline local model runtime", models: 5, icon: Lucide.Terminal, latency: "12ms" },
            { id: "s3-vault", name: "Object Vault", category: "storage", endpoint: "s3.region.internal", desc: "Encrypted blob storage", models: 2, icon: Lucide.HardDrive, latency: "19ms" },
            { id: "gateway", name: "Zero-Trust Proxy", category: "network", endpoint: "gw.corp.internal", desc: "Mutual TLS ingress", models: 4, icon: Lucide.Shield, latency: "9ms" }
        ];
    }

    function _makeStressItems(n) {
        const categories = ["ai", "compute", "storage", "network"];
        const out = [];
        for (let i = 1; i <= n; ++i) {
            out.push({
                id: "node-" + i,
                num: i,
                name: "Node " + (i < 10 ? "0" + i : String(i)),
                category: categories[(i - 1) % categories.length]
            });
        }
        return out;
    }

    function _shuffleArray(arr) {
        const copy = arr.slice();
        for (let i = copy.length - 1; i > 0; --i) {
            const j = Math.floor(Math.random() * (i + 1));
            const tmp = copy[i];
            copy[i] = copy[j];
            copy[j] = tmp;
        }
        return copy;
    }

    function addCatalogItem() {
        const idx = root.nextAddedId++;
        const cats = ["ai", "compute", "storage", "network"];
        const icons = [Lucide.Sparkles, Lucide.Cpu, Lucide.Database, Lucide.Globe];
        const pick = idx % cats.length;
        const entry = {
            id: "svc-" + idx,
            name: qsTr("Service #%1").arg(idx),
            category: cats[pick],
            endpoint: "svc-" + idx + ".internal",
            desc: qsTr("Dynamically registered workload endpoint #%1").arg(idx),
            models: (idx % 7) + 1,
            icon: icons[pick],
            latency: String(10 + (idx * 13) % 90) + "ms"
        };
        const next = [entry].concat(root.catalogItems);
        root.catalogItems = next;
    }

    function removeCatalogItem(itemId) {
        const next = [];
        for (let i = 0; i < root.catalogItems.length; ++i) {
            if (root.catalogItems[i].id !== itemId)
                next.push(root.catalogItems[i]);
        }
        root.catalogItems = next;
    }

    function shuffleCatalog() {
        root.catalogItems = root._shuffleArray(root.catalogItems);
    }

    function resetCatalog() {
        root.categoryFilter = "all";
        root.searchQuery = "";
        catalogSearch.text = "";
        root.catalogItems = root._initialCatalog();
    }

    function setStressCount(n) {
        const t0 = Date.now();
        root.stressTotal = n;
        root.stressItems = root._makeStressItems(n);
        root.lastSyncMs = Date.now() - t0;
    }

    function shuffleStress() {
        const t0 = Date.now();
        root.stressItems = root._shuffleArray(root.stressItems);
        root.lastSyncMs = Date.now() - t0;
    }

    readonly property var filteredCatalog: {
        const q = root.searchQuery.trim().toLowerCase();
        const cat = root.categoryFilter;
        const out = [];
        for (let i = 0; i < root.catalogItems.length; ++i) {
            const item = root.catalogItems[i];
            if (cat !== "all" && item.category !== cat)
                continue;
            if (q.length > 0 && (item.name + " " + item.endpoint + " " + item.category).toLowerCase().indexOf(q) < 0)
                continue;
            out.push(item);
        }
        return out;
    }

    readonly property var filteredStress: {
        const mode = root.stressFilter;
        if (mode === "all")
            return root.stressItems;
        const out = [];
        for (let i = 0; i < root.stressItems.length; ++i) {
            const item = root.stressItems[i];
            if (mode === "odd" && (item.num % 2) === 1)
                out.push(item);
            else if (mode === "even" && (item.num % 2) === 0)
                out.push(item);
            else if (mode === "first12" && i < 12)
                out.push(item);
        }
        return out;
    }

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("AnimatedGrid — Keyed FLIP Reflow")
        description: qsTr("Remaining cards glide smoothly into freed slots without flashing; entering and exiting cards fade and scale in place")

        headerExtra: [
            N.Badge {
                text: qsTr("%1 items · %2 cols · %3px")
                    .arg(playgroundGrid.count)
                    .arg(playgroundGrid.effectiveColumns)
                    .arg(Math.round(playgroundGrid.cellWidth))
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.MD
                    controlled: true
                    currentValue: root.categoryFilter
                    onActivated: value => root.categoryFilter = String(value)

                    N.Tab { value: "all"; text: qsTr("All") }
                    N.Tab { value: "ai"; text: qsTr("AI") }
                    N.Tab { value: "compute"; text: qsTr("Compute") }
                    N.Tab { value: "storage"; text: qsTr("Storage") }
                    N.Tab { value: "network"; text: qsTr("Network") }
                }

                Item {
                    Layout.fillWidth: true
                }

                N.Button {
                    text: qsTr("Shuffle")
                    iconCode: Lucide.Shuffle
                    variant: N.Button.Outline
                    size: N.Button.SM
                    onClicked: root.shuffleCatalog()
                }

                N.Button {
                    text: qsTr("Add")
                    iconCode: Lucide.Plus
                    variant: N.Button.Primary
                    size: N.Button.SM
                    onClicked: root.addCatalogItem()
                }

                N.Button {
                    text: qsTr("Reset")
                    variant: N.Button.Ghost
                    size: N.Button.SM
                    onClicked: root.resetCatalog()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.Input {
                    id: catalogSearch

                    Layout.fillWidth: true
                    Layout.maximumWidth: 240
                    variant: N.Input.Outline
                    size: N.Input.SM
                    targetHeight: 30
                    clearable: true
                    leadingIconCode: Lucide.Search
                    placeholderText: qsTr("Filter services...")
                    onTextEdited: text => root.searchQuery = text
                    onCleared: root.searchQuery = ""
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: qsTr("Columns")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    controlled: true
                    currentValue: root.columnMode
                    onActivated: value => root.columnMode = String(value)

                    N.Tab { value: "auto"; text: qsTr("Auto") }
                    N.Tab { value: "2"; text: "2" }
                    N.Tab { value: "3"; text: "3" }
                    N.Tab { value: "4"; text: "4" }
                }
            }

            N.AnimatedGrid {
                id: playgroundGrid

                objectName: "animatedGridPlayground"
                Layout.fillWidth: true
                Layout.topMargin: 4
                model: root.filteredCatalog
                keyRole: "id"
                columns: root.columnMode === "auto" ? 3 : parseInt(root.columnMode, 10)
                minColumnWidth: root.columnMode === "auto" ? 220 : 0
                columnSpacing: 12
                rowSpacing: 12
                moveDuration: 220
                fadeDuration: 160

                delegate: Rectangle {
                    id: svcCard

                    required property var modelData
                    readonly property bool hovered: cardHover.hovered

                    implicitHeight: cardCol.implicitHeight + 28
                    radius: Theme.radiusMedium
                    color: Theme.mix(Theme.canvasColor, Theme.surfaceColor, 0.72)
                    border.width: Theme.hairlineWidth
                    border.color: svcCard.hovered ? Theme.hairlineStrong : Theme.hairline
                    clip: true

                    Behavior on border.color {
                        enabled: !Theme.paletteTransitioning

                        ColorAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    HoverHandler {
                        id: cardHover
                    }

                    ColumnLayout {
                        id: cardCol

                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            leftMargin: 14
                            rightMargin: 14
                            topMargin: 14
                        }
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                radius: 7
                                color: Theme.fillHover

                                N.Icon {
                                    anchors.centerIn: parent
                                    code: svcCard.modelData ? svcCard.modelData.icon : Lucide.Box
                                    size: 14
                                    color: Theme.accentTextColor
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: svcCard.modelData ? svcCard.modelData.name : ""
                                    elide: Text.ElideRight
                                    color: Theme.textColor
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeBase
                                    font.weight: Font.Medium
                                    renderType: Text.QtRendering
                                }

                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: svcCard.modelData ? svcCard.modelData.endpoint : ""
                                    elide: Text.ElideRight
                                    color: Theme.mutedTextColor
                                    font.family: Theme.monoFontFamily
                                    font.pixelSize: Theme.fontSizeMicro
                                    renderType: Text.QtRendering
                                }
                            }

                            N.Button {
                                variant: N.Button.Ghost
                                size: N.Button.XS
                                iconCode: Lucide.X
                                iconSize: 12
                                onClicked: {
                                    if (svcCard.modelData)
                                        root.removeCatalogItem(svcCard.modelData.id);
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: svcCard.modelData ? svcCard.modelData.desc : ""
                            wrapMode: Text.WordWrap
                            color: Theme.mutedTextColor
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            N.Badge {
                                text: svcCard.modelData ? String(svcCard.modelData.category).toUpperCase() : ""
                                tone: N.Badge.Neutral
                                size: N.Badge.SM
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Text {
                                text: svcCard.modelData ? svcCard.modelData.latency : ""
                                color: Theme.successColor
                                font.family: Theme.monoFontFamily
                                font.pixelSize: Theme.fontSizeMicro
                                renderType: Text.QtRendering
                            }
                        }
                    }
                }
            }

            Item {
                property real _emptyProgress: root.filteredCatalog.length === 0 ? 1.0 : 0.0

                Behavior on _emptyProgress {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(140 * _emptyProgress)
                visible: _emptyProgress > 0.005
                opacity: _emptyProgress
                clip: true

                Text {
                    anchors.centerIn: parent
                    text: qsTr("No matching services")
                    color: Theme.mutedTextColor
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeBase
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Stress & Rapid-Mutation Test")
        description: qsTr("Verify O(N) batch sync, rapid filter/shuffle interruption, and zero duplicate delegates across denser grids")

        headerExtra: [
            N.Badge {
                text: qsTr("%1 / %2 visible · %3ms").arg(stressGrid.count).arg(root.stressTotal).arg(root.lastSyncMs)
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSmall

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingSmall

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    controlled: true
                    currentValue: String(root.stressTotal)
                    onActivated: value => root.setStressCount(parseInt(String(value), 10))

                    N.Tab { value: "12"; text: "12" }
                    N.Tab { value: "36"; text: "36" }
                    N.Tab { value: "72"; text: "72" }
                }

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    controlled: true
                    currentValue: root.stressFilter
                    onActivated: value => {
                        const t0 = Date.now();
                        root.stressFilter = String(value);
                        root.lastSyncMs = Date.now() - t0;
                    }

                    N.Tab { value: "all"; text: qsTr("All") }
                    N.Tab { value: "odd"; text: qsTr("Odd") }
                    N.Tab { value: "even"; text: qsTr("Even") }
                    N.Tab { value: "first12"; text: qsTr("Top 12") }
                }

                N.Button {
                    text: qsTr("Shuffle")
                    iconCode: Lucide.Shuffle
                    variant: N.Button.Outline
                    size: N.Button.SM
                    onClicked: root.shuffleStress()
                }

                N.TabBar {
                    variant: N.TabBar.Segmented
                    size: N.TabBar.SM
                    controlled: true
                    currentValue: String(root.stressRowHeight)
                    onActivated: value => root.stressRowHeight = parseFloat(String(value))

                    N.Tab { value: "0"; text: qsTr("H: Auto") }
                    N.Tab { value: "42"; text: "42px" }
                    N.Tab { value: "72"; text: "72px" }
                }

                Item {
                    Layout.fillWidth: true
                }

                N.Toggle {
                    text: qsTr("Animate")
                    size: N.Toggle.SM
                    controlled: true
                    checked: root.stressAnimated
                    onToggled: root.stressAnimated = !root.stressAnimated
                }
            }

            N.AnimatedGrid {
                id: stressGrid

                objectName: "animatedGridStress"
                Layout.fillWidth: true
                Layout.topMargin: 4
                model: root.filteredStress
                keyRole: "id"
                minColumnWidth: 112
                rowHeight: root.stressRowHeight
                columnSpacing: 8
                rowSpacing: 8
                animated: root.stressAnimated

                delegate: Rectangle {
                    id: tile

                    required property var modelData

                    implicitHeight: 38
                    radius: Theme.radiusSmall
                    color: Theme.mix(Theme.canvasColor, Theme.surfaceColor, 0.72)
                    border.width: Theme.hairlineWidth
                    border.color: Theme.hairline

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 6

                        Rectangle {
                            Layout.preferredWidth: 6
                            Layout.preferredHeight: 6
                            radius: 3
                            color: {
                                const c = tile.modelData ? tile.modelData.category : "";
                                if (c === "ai")
                                    return Theme.accentColor;
                                if (c === "compute")
                                    return Theme.infoColor;
                                if (c === "storage")
                                    return Theme.warnColor;
                                return Theme.successColor;
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: tile.modelData ? tile.modelData.name : ""
                            elide: Text.ElideRight
                            color: Theme.textColor
                            font.family: Theme.monoFontFamily
                            font.pixelSize: Theme.fontSizeSmall
                            renderType: Text.QtRendering
                        }
                    }
                }
            }
        }
    }
}
