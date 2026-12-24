pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic
import QtQuick.Layouts
import Natiru.Core

// Minimalist Sonner/Linear notification card with neutral SurfacePlate chrome, solid semantic micro-badge, and hover-reveal dismiss pill
Item {
    id: root

    enum Tone {
        Neutral,
        Info,
        Success,
        Warn,
        Danger
    }

    property string title: ""
    property string description: ""
    property int tone: Toast.Neutral
    property int iconCode: 0
    property url iconSource
    property string actionText: ""
    property bool closable: true
    property bool alwaysShowClose: false
    property int duration: 4000
    property bool showProgress: false
    property bool paused: false
    property real contentOpacity: 1.0
    property bool shadowEnabled: true

    signal actionTriggered()
    signal dismissRequested()

    property int _elapsedMs: 0
    property bool _dismissed: false

    readonly property bool _isNeutral: root.tone === Toast.Neutral
    readonly property bool _isInfo: root.tone === Toast.Info
    readonly property bool _isSuccess: root.tone === Toast.Success
    readonly property bool _isWarn: root.tone === Toast.Warn
    readonly property bool _isDanger: root.tone === Toast.Danger
    readonly property bool _hasCustomIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _showSemanticBadge: !root._hasCustomIcon && !root._isNeutral
    readonly property bool _showLeadingSlot: root._hasCustomIcon || root._showSemanticBadge
    readonly property bool hovered: toastHover.hovered || closePill.hovered || actionBtn.hovered
    readonly property bool _isPaused: root.paused || root.hovered
    readonly property bool _showClosePill: root.closable && (root.alwaysShowClose || root.hovered || closePill.visualFocus)
    readonly property bool _pillReachable: root.closable && root.contentOpacity > 0.001
    readonly property real _remainingFraction: root.duration > 0
        ? Math.max(0.0, Math.min(1.0, 1.0 - root._elapsedMs / root.duration))
        : 0.0

    property color toneColor: {
        if (root._isSuccess)
            return Theme.successColor;
        if (root._isWarn)
            return Theme.warnColor;
        if (root._isDanger)
            return Theme.dangerColor;
        if (root._isInfo)
            return Theme.infoColor;
        return Theme.accentColor;
    }

    property color surfaceColor: Theme.isDark
        ? Theme.mix(Theme.elevatedColor, Theme.textColor, 0.024)
        : Theme.surfaceColor
    property color borderColor: Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.10 : 0.085)

    readonly property int _glyphKind: {
        if (root._isSuccess)
            return MicroGlyph.Check;
        if (root._isWarn)
            return MicroGlyph.Alert;
        if (root._isDanger)
            return MicroGlyph.Close;
        return MicroGlyph.Info;
    }

    function _triggerDismiss() {
        if (root._dismissed)
            return;
        root._dismissed = true;
        countdownTimer.stop();
        root.dismissRequested();
    }

    implicitWidth: 332
    implicitHeight: Math.max(46, contentRow.implicitHeight + 22)
    Accessible.role: Accessible.AlertMessage
    Accessible.name: root.title

    Keys.onEscapePressed: event => {
        if (root.closable && root._pillReachable) {
            root._triggerDismiss();
            event.accepted = true;
        }
    }

    HoverHandler {
        id: toastHover
    }

    Timer {
        id: countdownTimer

        interval: 50
        repeat: true
        running: root.duration > 0 && root.visible && !root._isPaused && !root._dismissed
        onTriggered: {
            root._elapsedMs += interval;
            if (root._elapsedMs >= root.duration)
                root._triggerDismiss();
        }
    }

    ShadowFrame {
        anchors.fill: parent
        radius: Theme.radiusCard
        elevation: 2
        shadowVisible: root.shadowEnabled
        strength: 0.62
    }

    SurfacePlate {
        id: toastPlate

        anchors.fill: parent
        radius: Theme.radiusCard
        fillColor: root.surfaceColor
        borderColor: root.borderColor
        topSheen: Theme.isDark
    }

    Item {
        anchors.fill: parent
        clip: true

        RowLayout {
            id: contentRow

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 14
            anchors.rightMargin: 13
            spacing: 10
            opacity: root.contentOpacity
            // Collapsed stack layers hide their content, so inner buttons must not stay reachable from the tab chain
            enabled: root.contentOpacity > 0.001

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            Item {
                visible: root._showLeadingSlot
                Layout.alignment: root.description.length > 0 ? Qt.AlignTop : Qt.AlignVCenter
                Layout.topMargin: root.description.length > 0 ? 1 : 0
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18

                Rectangle {
                    anchors.centerIn: parent
                    visible: root._showSemanticBadge
                    width: 17
                    height: 17
                    antialiasing: true
                    radius: width * 0.5
                    color: root.toneColor
                }

                Icon {
                    anchors.centerIn: parent
                    visible: root._hasCustomIcon
                    code: root.iconCode
                    source: root.iconSource
                    size: 15
                    color: root._isNeutral ? Theme.mutedTextColor : root.toneColor
                }

                MicroGlyph {
                    anchors.centerIn: parent
                    visible: root._showSemanticBadge
                    kind: root._glyphKind
                    size: root._isDanger ? 9 : (root._isSuccess ? 10 : 11)
                    color: root._isWarn ? Theme.inverseSurfaceColor : Theme.brightTextColor
                }
            }

            Column {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                Text {
                    width: parent.width
                    visible: root.title.length > 0
                    text: root.title
                    color: Theme.textColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }

                Text {
                    width: parent.width
                    visible: root.description.length > 0
                    text: root.description
                    color: Theme.mutedTextColor
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    renderType: Text.QtRendering
                }
            }

            Button {
                id: actionBtn

                visible: root.actionText.length > 0
                Layout.alignment: Qt.AlignVCenter
                text: root.actionText
                size: Button.XS
                variant: Button.Secondary
                onClicked: {
                    root.actionTriggered();
                    root._triggerDismiss();
                }
            }
        }

        // Optional countdown hairline (disabled by default for a clean Sonner look)
        Item {
            visible: root.showProgress && root.duration > 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Theme.radiusCard
            anchors.rightMargin: Theme.radiusCard
            anchors.bottomMargin: Theme.hairlineWidth
            height: 2

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * root._remainingFraction
                radius: 1
                color: Theme.withAlpha(root.toneColor, Theme.isDark ? 0.50 : 0.42)

                Behavior on width {
                    NumberAnimation {
                        duration: 50
                    }
                }
            }
        }
    }

    // Floating corner close pill revealed on hover/focus without shifting card content or overlapping actions
    Basic.AbstractButton {
        id: closePill

        visible: root.closable && opacity > 0.01
        enabled: root._pillReachable
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -6
        anchors.topMargin: -6
        width: 20
        height: 20
        padding: 0
        leftInset: 0
        rightInset: 0
        topInset: 0
        bottomInset: 0
        activeFocusOnTab: root._pillReachable
        opacity: root._showClosePill ? 1.0 : 0.0
        scale: root._showClosePill ? 1.0 : 0.85
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Dismiss")

        Keys.onReturnPressed: event => {
            if (!closePill.enabled)
                return;
            root._triggerDismiss();
            event.accepted = true;
        }
        Keys.onEnterPressed: event => {
            if (!closePill.enabled)
                return;
            root._triggerDismiss();
            event.accepted = true;
        }

        onClicked: root._triggerDismiss()

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }

        background: Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            antialiasing: true
            radius: width * 0.5
            color: closePill.hovered || closePill.pressed
                ? (Theme.isDark ? Theme.mix(root.surfaceColor, Theme.textColor, 0.12) : Theme.mix(root.surfaceColor, Theme.textColor, 0.07))
                : root.surfaceColor
            border.width: closePill.visualFocus ? 2 : Theme.hairlineWidth
            border.color: closePill.visualFocus
                ? Theme.accentBorderColor
                : Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.20 : 0.16)

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        contentItem: MicroGlyph {
            kind: MicroGlyph.Close
            size: 9
            color: closePill.hovered ? Theme.textColor : Theme.mutedTextColor
        }
    }
}
