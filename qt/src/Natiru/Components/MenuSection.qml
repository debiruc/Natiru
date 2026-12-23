pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

// Compact section heading inside Menu
Item {
    id: root

    readonly property string natiruMenuRole: "section"

    property string text: ""

    implicitWidth: headingText.implicitWidth + 16
    implicitHeight: 24
    height: implicitHeight
    Accessible.role: Accessible.Heading
    Accessible.name: root.text

    Text {
        id: headingText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        text: root.text
        color: Theme.faintTextColor
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeMicro
        font.weight: Font.Medium
        renderType: Text.QtRendering
    }
}
