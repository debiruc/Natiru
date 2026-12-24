pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

/* Standalone pagination bar shared by Table and list/grid views: total count, page-size picker,
 * numbered page buttons with ellipsis collapse, and previous/next steppers */
FocusScope {
    id: root

    enum Variant {
        Full,
        Simple
    }

    enum Size {
        SM,
        MD
    }

    property int pageCount: 1
    property int currentPage: 0
    property int pageSize: 10
    property int totalCount: 0
    property int selectionCount: 0
    property int variant: Pagination.Full
    property int size: Pagination.MD
    property var pageSizeOptions: [5, 10, 20, 50]
    property string itemLabel: qsTr("row")
    property bool showTotal: true
    property bool showPageSize: true
    property bool showPageInfo: true
    property int siblingCount: 1

    property color fillColor: "transparent"
    property color dividerColor: Theme.hairline
    property color textColor: Theme.mutedTextColor

    readonly property bool _isSimple: root.variant === Pagination.Simple
    readonly property bool _isSmall: root.size === Pagination.SM
    readonly property bool _showTotal: !root._isSimple && root.showTotal && root.totalCount >= 0
    readonly property bool _showPageSize: !root._isSimple && root.showPageSize && root.pageSizeOptions.length > 1
    readonly property bool _showPageInfo: root._isSimple && root.showPageInfo
    readonly property bool _showNumbers: !root._isSimple

    readonly property int _barHeight: root._isSimple ? 36 : 44
    readonly property int _fontSize: root._isSmall ? Theme.fontSizeSmall : Theme.fontSizeMedium
    readonly property int _buttonSize: root._isSmall ? 24 : 28
    readonly property int _gap: root._isSmall ? 3 : 4
    readonly property real _buttonRadius: Theme.radiusSmall
    readonly property int _maxButtons: root.siblingCount * 2 + 5

    signal pageChanged(int page)
    signal pageSizeSelected(int size)

    function nextPage() {
        root.setPage(root.currentPage + 1);
    }

    function previousPage() {
        root.setPage(root.currentPage - 1);
    }

    function setPage(page: int) {
        const clamped = Math.max(0, Math.min(Math.max(0, root.pageCount - 1), page));
        if (clamped === root.currentPage)
            return;
        root.pageChanged(clamped);
    }

    component PagerButton: Basic.AbstractButton {
        id: pagerBtn

        property bool current: false
        property bool gap: false
        property string label: ""
        property int glyphKind: 0
        property string descriptionText: ""

        activeFocusOnTab: pagerBtn.enabled
        implicitWidth: root._buttonSize
        implicitHeight: root._buttonSize
        padding: 0
        leftInset: 0
        rightInset: 0
        topInset: 0
        bottomInset: 0
        opacity: pagerBtn.enabled ? 1.0 : Theme.disabledOpacity
        Accessible.role: Accessible.Button
        Accessible.name: pagerBtn.descriptionText.length > 0
            ? pagerBtn.descriptionText
            : (pagerBtn.label.length > 0 ? pagerBtn.label : qsTr("More pages"))

        Keys.onReturnPressed: event => {
            if (!pagerBtn.enabled)
                return;
            pagerBtn.click();
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            if (!pagerBtn.enabled)
                return;
            pagerBtn.click();
            event.accepted = true;
        }

        background: Rectangle {
            antialiasing: true
            radius: root._buttonRadius
            color: {
                if (pagerBtn.current)
                    return pagerBtn.pressed ? Theme.accentPressedColor
                        : (pagerBtn.hovered ? Theme.accentHoverColor : Theme.accentColor);
                return pagerBtn.pressed ? Theme.fillPressed
                    : (pagerBtn.hovered ? Theme.fillHover : "transparent");
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                antialiasing: true
                color: "transparent"
                border.width: 2
                border.color: Theme.accentBorderColor
                radius: root._buttonRadius + 2
                opacity: pagerBtn.visualFocus ? 1.0 : 0.0
                visible: pagerBtn.visualFocus || opacity > 0.001

                Behavior on opacity {
                    OpacityAnimator {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        contentItem: Item {
            Text {
                anchors.centerIn: parent
                visible: !pagerBtn.gap && pagerBtn.glyphKind === 0
                text: pagerBtn.label
                color: pagerBtn.current ? Theme.brightTextColor : Theme.textColor
                font.family: Theme.monoFontFamily
                font.pixelSize: root._fontSize
                font.weight: pagerBtn.current ? Font.Medium : Font.Normal
                renderType: Text.QtRendering
            }

            MicroGlyph {
                anchors.centerIn: parent
                visible: pagerBtn.glyphKind !== 0
                kind: pagerBtn.glyphKind
                size: root._isSmall ? 12 : 13
                color: pagerBtn.current || pagerBtn.enabled ? Theme.textColor : Theme.mutedTextColor
            }
        }
    }

    // Page tokens: 0-based page index or -1 for an ellipsis gap; clickable gaps jump toward the outer edge
    readonly property var _pageTokens: {
        const count = Math.max(1, root.pageCount);
        const current = Math.max(0, Math.min(count - 1, root.currentPage));
        const sib = Math.max(0, root.siblingCount);
        const total = sib * 2 + 5;
        if (count <= total) {
            const all = [];
            for (let i = 0; i < count; ++i)
                all.push(i);
            return all;
        }
        const left = Math.max(current - sib, 0);
        const right = Math.min(current + sib, count - 1);
        const tokens = [0];
        if (left > 1)
            tokens.push(-1);
        for (let i = Math.max(left, 1); i <= Math.min(right, count - 2); ++i)
            tokens.push(i);
        if (right < count - 2)
            tokens.push(-1);
        tokens.push(count - 1);
        return tokens;
    }

    implicitWidth: barRow.implicitWidth + 24
    implicitHeight: root._barHeight
    Accessible.role: Accessible.Grouping

    Rectangle {
        anchors.fill: parent
        color: root.fillColor
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theme.hairlineWidth
        color: root.dividerColor
    }

    RowLayout {
        id: barRow

        anchors.fill: parent
        anchors.leftMargin: Theme.spacingMedium
        anchors.rightMargin: Theme.spacingSmall
        spacing: Theme.spacingSmall

        Text {
            visible: root._showTotal
            Layout.alignment: Qt.AlignVCenter
            text: root.selectionCount > 0
                ? qsTr("%1 of %2 %3(s) selected").arg(root.selectionCount).arg(root.totalCount).arg(root.itemLabel)
                : qsTr("%1 %2(s)").arg(root.totalCount).arg(root.itemLabel)
            color: root.textColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            renderType: Text.QtRendering
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            visible: root._showPageInfo
            Layout.alignment: Qt.AlignVCenter
            text: qsTr("Page %1 of %2").arg(Math.min(root.currentPage, root.pageCount - 1) + 1).arg(Math.max(1, root.pageCount))
            color: root.textColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            renderType: Text.QtRendering
        }

        Text {
            visible: root._showPageSize
            Layout.alignment: Qt.AlignVCenter
            text: qsTr("Rows per page")
            color: root.textColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            renderType: Text.QtRendering
        }

        Select {
            visible: root._showPageSize
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 78
            size: Select.SM
            variant: Select.Outline
            model: root.pageSizeOptions
            currentIndex: {
                const idx = root.pageSizeOptions.indexOf(root.pageSize);
                return idx >= 0 ? idx : 0;
            }
            onSelected: value => {
                const next = Number(value);
                if (next === root.pageSize)
                    return;
                root.pageSizeSelected(next);
            }
        }

        Row {
            visible: root._showNumbers
            Layout.alignment: Qt.AlignVCenter
            spacing: root._gap

            PagerButton {
                objectName: "pagerPrev"
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.currentPage > 0
                glyphKind: MicroGlyph.ChevronLeft
                descriptionText: qsTr("Previous page")
                onClicked: root.previousPage()
            }

            Repeater {
                model: root._pageTokens

                PagerButton {
                    id: pageCell

                    required property int modelData
                    required property int index

                    readonly property bool isGap: pageCell.modelData < 0
                    readonly property bool isCurrent: !pageCell.isGap && pageCell.modelData === root.currentPage

                    current: pageCell.isCurrent
                    gap: pageCell.isGap
                    glyphKind: pageCell.isGap
                        ? (pageCell.index < root._pageTokens.length / 2 ? MicroGlyph.ChevronLeft : MicroGlyph.ChevronRight)
                        : 0
                    label: pageCell.isGap ? "" : String(pageCell.modelData + 1)
                    descriptionText: pageCell.isGap
                        ? qsTr("Jump pages")
                        : qsTr("Page %1").arg(pageCell.modelData + 1)
                    onClicked: {
                        if (pageCell.isGap) {
                            const span = root.siblingCount * 2 + 1;
                            const target = pageCell.index < root._pageTokens.length / 2
                                ? root.currentPage - span
                                : root.currentPage + span;
                            root.setPage(target);
                        } else {
                            root.setPage(pageCell.modelData);
                        }
                    }
                }
            }

            PagerButton {
                objectName: "pagerNext"
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.currentPage < root.pageCount - 1
                glyphKind: MicroGlyph.ChevronRight
                descriptionText: qsTr("Next page")
                onClicked: root.nextPage()
            }
        }

        Row {
            visible: root._isSimple
            Layout.alignment: Qt.AlignVCenter
            spacing: root._gap

            PagerButton {
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.currentPage > 0
                glyphKind: MicroGlyph.ChevronLeft
                descriptionText: qsTr("Previous page")
                onClicked: root.previousPage()
            }

            PagerButton {
                anchors.verticalCenter: parent.verticalCenter
                enabled: root.currentPage < root.pageCount - 1
                glyphKind: MicroGlyph.ChevronRight
                descriptionText: qsTr("Next page")
                onClicked: root.nextPage()
            }
        }
    }
}
