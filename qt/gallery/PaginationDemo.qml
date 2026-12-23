pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core
import Natiru.Components as N

ColumnLayout {
    id: root

    property int fullPage: 3
    property int fullPageSize: 10
    property int fullTotal: 236
    property int simplePage: 0
    property int simplePageSize: 10
    property int simpleTotal: 48
    property string lastEvent: qsTr("No page event yet")

    spacing: Theme.spacingMedium

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Pagination — Numbered Pages")
        description: qsTr("Numbered page buttons with ellipsis collapse, previous/next steppers, and rows-per-page selector")

        headerExtra: [
            N.Badge {
                text: root.lastEvent
                tone: N.Badge.Neutral
                size: N.Badge.SM
                mono: true
            }
        ]

        N.Pagination {
            Layout.fillWidth: true
            pageCount: Math.max(1, Math.ceil(root.fullTotal / root.fullPageSize))
            currentPage: root.fullPage
            pageSize: root.fullPageSize
            totalCount: root.fullTotal
            selectionCount: 2

            onPageChanged: page => {
                root.fullPage = page;
                root.lastEvent = qsTr("Page %1").arg(page + 1);
            }

            onPageSizeSelected: size => {
                root.fullPageSize = size;
                root.fullPage = 0;
                root.lastEvent = qsTr("Page size %1").arg(size);
            }
        }
    }

    N.Card {
        Layout.fillWidth: true
        title: qsTr("Pagination — Simple & Sizes")
        description: qsTr("Simple variant with page info only, plus the compact SM size")

        N.Pagination {
            Layout.fillWidth: true
            variant: N.Pagination.Simple
            pageCount: Math.max(1, Math.ceil(root.simpleTotal / root.simplePageSize))
            currentPage: root.simplePage
            pageSize: root.simplePageSize
            totalCount: root.simpleTotal

            onPageChanged: page => {
                root.simplePage = page;
                root.lastEvent = qsTr("Simple page %1").arg(page + 1);
            }
        }

        N.Pagination {
            Layout.fillWidth: true
            size: N.Pagination.SM
            pageCount: 12
            currentPage: 0
            pageSize: 10
            totalCount: 120
            fillColor: Theme.fillFaint
        }
    }
}
