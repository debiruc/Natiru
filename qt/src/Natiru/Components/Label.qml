pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Natiru.Core

// Standalone form label with optional target linkage (click-to-focus/toggle and automatic disabled sync)
Item {
    id: root

    enum Size {
        SM,
        MD
    }

    property string text: ""
    property int size: Label.SM
    property bool required: false
    property bool invalid: false
    property Item target: null

    readonly property bool _effectiveEnabled: root.enabled && (root.target === null || root.target.enabled)
    readonly property bool _interactive: root.target !== null && root._effectiveEnabled
    readonly property int _fontSize: root.size === Label.MD ? Theme.fontSizeMedium : Theme.fontSizeSmall

    readonly property color _textColor: {
        if (root.invalid)
            return Theme.dangerColor;
        if (root._interactive && labelHover.hovered)
            return Theme.textColor;
        return Theme.mutedTextColor;
    }

    function _activateTarget() {
        if (!root._interactive || !root.target)
            return;
        if (root.target instanceof Input) {
            (root.target as Input).focusInput();
        } else if (root.target instanceof TextArea) {
            (root.target as TextArea).focusInput();
        } else if (root.target instanceof Select) {
            root.target.forceActiveFocus(Qt.MouseFocusReason);
            (root.target as Select).open();
        } else if (root.target instanceof Combobox) {
            root.target.forceActiveFocus(Qt.MouseFocusReason);
            (root.target as Combobox).open();
        } else if (root.target instanceof DatePicker) {
            (root.target as DatePicker).open();
        } else if (root.target instanceof DateRangePicker) {
            (root.target as DateRangePicker).openPicker();
        } else if (root.target instanceof T.AbstractButton) {
            (root.target as T.AbstractButton).click();
        } else {
            root.target.forceActiveFocus(Qt.MouseFocusReason);
        }
    }

    implicitWidth: labelRow.implicitWidth
    implicitHeight: labelRow.implicitHeight
    opacity: root._effectiveEnabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.StaticText
    Accessible.name: root.text

    HoverHandler {
        id: labelHover

        enabled: root._interactive
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    MouseArea {
        anchors.fill: parent
        visible: root._interactive
        enabled: root._interactive
        cursorShape: visible ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root._activateTarget()
    }

    Row {
        id: labelRow

        spacing: Theme.components.labelGap

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root._textColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            font.weight: Font.Medium
            renderType: Text.QtRendering

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.required
            text: "*"
            color: Theme.dangerColor
            font.family: Theme.fontFamily
            font.pixelSize: root._fontSize
            font.weight: Font.Medium
            renderType: Text.QtRendering
        }
    }
}
