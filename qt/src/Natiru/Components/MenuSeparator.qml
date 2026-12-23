pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

// Horizontal hairline divider for grouping MenuItem entries inside Menu
Item {
    id: root

    readonly property string natiruMenuRole: "separator"

    implicitWidth: 40
    implicitHeight: 9
    height: implicitHeight
    Accessible.ignored: true

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.hairlineWidth
        color: Theme.hairline
    }
}
