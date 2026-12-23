pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

// Focused confirmation dialog built on Modal with tonal icon badge, destructive mode, and async loading lock
Modal {
    id: root

    enum Tone {
        Default,
        Danger,
        Warn
    }

    property int tone: ConfirmDialog.Default
    property string message: ""
    property string confirmText: qsTr("Confirm")
    property string cancelText: qsTr("Cancel")
    property bool showCancel: true
    property int iconCode: 0
    property url iconSource
    property bool loading: false
    property bool autoClose: true

    property alias extraContent: extraSlot.data

    signal confirmed()
    signal cancelled()

    property bool _didConfirm: false

    function ask(titleText: string, messageText: string) {
        root.title = titleText;
        root.message = messageText;
        root.open();
    }

    function _confirm() {
        if (root.loading)
            return;
        root._didConfirm = true;
        root.confirmed();
        if (root.autoClose)
            root.close();
    }

    readonly property bool _hasIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property color _toneAccent: {
        if (root.tone === ConfirmDialog.Danger)
            return Theme.dangerColor;
        if (root.tone === ConfirmDialog.Warn)
            return Theme.warnColor;
        return Theme.accentColor;
    }

    size: Modal.SM
    showFooterDivider: false
    showHeaderLeading: root._hasIcon
    closable: !root.loading
    closeOnEscape: !root.loading
    closeOnScrimClick: !root.loading

    onAboutToShow: root._didConfirm = false
    onClosed: {
        if (!root._didConfirm)
            root.cancelled();
    }

    headerLeading: [
        Item {
            visible: root._hasIcon
            width: 36
            height: 36

            SurfacePlate {
                anchors.fill: parent
                fillColor: Theme.mix(Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.075 : 0.065)
                borderColor: Theme.mix(Theme.isDark ? Theme.elevatedColor : Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.10 : 0.10)
                radius: Theme.radiusMedium
            }

            Icon {
                anchors.centerIn: parent
                code: root.iconCode
                source: root.iconSource
                size: 17
                color: root._toneAccent
            }
        }
    ]

    Text {
        Layout.fillWidth: true
        visible: root.message.length > 0
        text: root.message
        color: Theme.mutedTextColor
        wrapMode: Text.Wrap
        lineHeight: 1.4
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        renderType: Text.QtRendering
    }

    ColumnLayout {
        id: extraSlot

        Layout.fillWidth: true
        spacing: Theme.spacingSmall
        visible: children.length > 0
    }

    footer: [
        Item {
            Layout.fillWidth: true
        },
        Button {
            visible: root.showCancel
            enabled: !root.loading
            text: root.cancelText
            size: Button.SM
            variant: Button.Secondary
            onClicked: root.close()
        },
        Button {
            text: root.confirmText
            size: Button.SM
            variant: root.tone === ConfirmDialog.Danger ? Button.Danger : Button.Primary
            loading: root.loading
            onClicked: root._confirm()
        }
    ]
}
