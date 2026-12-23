pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Keycap hint for shortcut legends and keyboard-navigation hints.
 * Accepts either a single combo string via text ("Ctrl+K") or an array via keys (["Ctrl", "K"]);
 * combo strings are split on "+" while "++" keeps the trailing plus key */
Item {
    id: root

    enum Size {
        SM,
        MD
    }

    property string text: ""
    property var keys: []
    property int size: Kbd.MD
    property bool mono: true
    // Direct defaults (no sentinel) so callers can opt out of the keycap fill with fillColor: "transparent"
    property color fillColor: Theme.isDark
        ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.09)
        : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.06)
    property color textColor: Theme.mutedTextColor

    readonly property var _caps: {
        const out = [];
        if (root.keys && root.keys.length > 0) {
            for (let i = 0; i < root.keys.length; ++i)
                out.push(String(root.keys[i]));
        } else if (root.text.length > 0) {
            const parts = root.text.split("+");
            for (let i = 0; i < parts.length; ++i) {
                const part = String(parts[i]).trim();
                if (part.length > 0)
                    out.push(part);
            }
            if (root.text.trim().endsWith("+") && out.length > 0)
                out.push("+");
        }
        return out;
    }

    readonly property int _capHeight: root.size === Kbd.SM ? 16 : 19
    readonly property int _capMinWidth: root.size === Kbd.SM ? 18 : 20
    readonly property int _fontSize: root.size === Kbd.SM ? Theme.fontSizeMicro - 1 : Theme.fontSizeMicro
    readonly property real _hPad: root.size === Kbd.SM ? 4 : 5
    readonly property int _gap: root.size === Kbd.SM ? 2 : 3
    readonly property real _radius: root.size === Kbd.SM ? 3 : 4

    readonly property color _fillColor: root.fillColor
    readonly property color _textColor: root.textColor

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    Accessible.role: Accessible.HotkeyField
    Accessible.name: root._caps.join(" + ")

    Row {
        id: row

        spacing: root._gap

        Repeater {
            model: root._caps

            Rectangle {
                required property string modelData

                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(root._capMinWidth, Math.ceil(capText.implicitWidth + root._hPad * 2))
                height: root._capHeight
                radius: root._radius
                antialiasing: true
                color: root._fillColor

                Text {
                    id: capText

                    anchors.centerIn: parent
                    text: parent.modelData
                    color: root._textColor
                    font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
                    font.pixelSize: root._fontSize
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }
            }
        }
    }
}
