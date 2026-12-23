pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

Item {
    id: root

    enum Material {
        Solid,
        Elevated,
        Translucent
    }

    property int material: Surface.Solid
    property real radius: Theme.radiusCard
    property color fillColor: "transparent"
    property color borderColor: Theme.hairline
    property real borderWidth: Theme.hairlineWidth
    property bool highlightEnabled: true
    property bool clipContent: false
    property real padding: 0

    default property alias content: body.data

    /* Reads implicit size only: anchored children stretch to the body, so querying their laid-out width would
     * create a binding loop through implicitWidth. Layouts and auto-sized containers report implicit sizes directly */
    readonly property real _contentWidth: root._measureChildren(true)
    readonly property real _contentHeight: root._measureChildren(false)

    readonly property color _resolvedFill: root.fillColor.a > 0
        ? root.fillColor
        : (root.material === Surface.Translucent ? Theme.glassTint
           : (root.material === Surface.Elevated ? Theme.elevatedColor : Theme.surfaceColor))

    function _measureChildren(horizontal: bool): real {
        const items = body.children;
        let span = 0;
        for (let i = 0; i < items.length; ++i) {
            const child = items[i];
            if (!child || child.visible === false)
                continue;
            const pos = horizontal ? child.x : child.y;
            const size = horizontal ? child.implicitWidth : child.implicitHeight;
            if (size > 0)
                span = Math.max(span, pos + size);
        }
        return span;
    }

    implicitWidth: root._contentWidth > 0 ? root._contentWidth + root.padding * 2 : 0
    implicitHeight: root._contentHeight > 0 ? root._contentHeight + root.padding * 2 : 0

    SurfacePlate {
        id: plate

        anchors.fill: parent
        radius: root.radius
        fillColor: root._resolvedFill
        borderColor: root.borderColor
        borderWidth: root.borderWidth
        showBorder: root.borderWidth > 0
        topSheen: root.highlightEnabled
    }

    Item {
        id: body

        anchors.fill: parent
        anchors.margins: root.padding
        clip: root.clipContent
    }
}
