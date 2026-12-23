pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Shared cursor delegate. Qt Quick's built-in cursor does not restart its blink phase when a click repositions the caret inside a
 * focused field, so clicking during the dark half-cycle leaves it invisible */
Rectangle {
    id: root

    readonly property var host: parent
    property bool lit: true

    readonly property bool _hasSelection: !!root.host
        && root.host.selectionStart !== undefined
        && root.host.selectionEnd !== undefined
        && root.host.selectionStart !== root.host.selectionEnd
    readonly property bool _active: root.visible && !!root.host && root.host.activeFocus === true && !root._hasSelection

    width: 1.5
    radius: 0.75
    color: Theme.textColor
    opacity: root._active && root.lit ? 1.0 : 0.0

    function resetBlink() {
        root.lit = true;
        if (root._active)
            blinkTimer.restart();
        else
            blinkTimer.stop();
    }

    on_ActiveChanged: root.resetBlink()

    Timer {
        id: blinkTimer

        interval: 530
        repeat: true
        running: root._active
        onTriggered: root.lit = !root.lit
    }

    Connections {
        target: root.host
        ignoreUnknownSignals: true

        function onCursorPositionChanged() { root.resetBlink(); }
        function onCursorRectangleChanged() { root.resetBlink(); }
        function onTextChanged() { root.resetBlink(); }
        function onActiveFocusChanged() { root.resetBlink(); }
    }
}
