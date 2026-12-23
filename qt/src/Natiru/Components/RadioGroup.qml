pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic as Basic

// Coordinates mutual exclusivity and a single bound value across Radio controls in arbitrary layout trees
QtObject {
    id: root

    property var value: undefined
    readonly property alias checkedRadio: buttonGroup.checkedButton
    readonly property int count: buttonGroup.buttons.length

    signal selected(var value)

    property bool _syncing: false

    readonly property Basic.ButtonGroup _buttonGroup: Basic.ButtonGroup {
        id: buttonGroup

        exclusive: true

        onCheckedButtonChanged: {
            if (root._syncing)
                return;
            const radio = buttonGroup.checkedButton as Radio;
            if (!radio)
                return;
            const nextVal = radio.value;
            if (root.value !== nextVal) {
                root._syncing = true;
                root.value = nextVal;
                root._syncing = false;
            }
            root.selected(nextVal);
        }
    }

    function _syncFromValue() {
        if (root._syncing || root.value === undefined)
            return;
        root._syncing = true;
        const list = buttonGroup.buttons;
        for (let i = 0; i < list.length; ++i) {
            const radio = list[i] as Radio;
            if (radio && radio.value === root.value) {
                radio.checked = true;
                break;
            }
        }
        root._syncing = false;
    }

    function _registerRadio(radio: Radio) {
        if (!radio)
            return;
        if (root.value !== undefined && radio.value === root.value) {
            root._syncing = true;
            radio.checked = true;
            root._syncing = false;
        } else if (radio.checked && root.value === undefined && radio.value !== undefined) {
            root._syncing = true;
            root.value = radio.value;
            root._syncing = false;
        }
    }

    function _moveSelection(current: Radio, step: int) {
        const list = buttonGroup.buttons;
        const enabledList = [];
        for (let i = 0; i < list.length; ++i) {
            const radio = list[i] as Radio;
            if (radio && radio.enabled && radio.visible)
                enabledList.push(radio);
        }
        if (enabledList.length <= 1)
            return;
        const idx = enabledList.indexOf(current);
        if (idx < 0)
            return;
        const target = enabledList[(idx + step + enabledList.length) % enabledList.length] as Radio;
        target.checked = true;
        target.forceActiveFocus(Qt.TabFocusReason);
    }

    onValueChanged: root._syncFromValue()
}
