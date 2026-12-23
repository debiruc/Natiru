pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Natiru.Core

/* Attachment card with media slot, title/description block, action rail, and full-card trigger.
 * Mirrors the shadcn Base UI attachment anatomy: state drives border tone, error treatment, and title shimmer */
FocusScope {
    id: root

    enum Status {
        Idle,
        Uploading,
        Processing,
        Error,
        Done
    }

    enum Size {
        XS,
        SM,
        MD
    }

    enum Orientation {
        Horizontal,
        Vertical
    }

    enum MediaVariant {
        Icon,
        Image
    }

    property string name: ""
    property string detail: ""
    property int status: Attachment.Done
    property int size: Attachment.MD
    property int orientation: Attachment.Horizontal
    property int mediaVariant: Attachment.Icon

    property int iconCode: 0
    property url iconSource
    property url imageSource

    property bool interactive: true
    property bool removable: false

    readonly property bool hovered: triggerHover.hovered && root.enabled
    readonly property bool pressed: triggerArea.pressed && root.enabled

    signal clicked()
    signal removeRequested()

    property bool _keyboardFocus: false
    property bool _mousePressed: false
    property real _shimmerPhase: -0.35

    readonly property bool _isIdle: root.status === Attachment.Idle
    readonly property bool _isUploading: root.status === Attachment.Uploading
    readonly property bool _isProcessing: root.status === Attachment.Processing
    readonly property bool _isError: root.status === Attachment.Error
    readonly property bool _isDone: root.status === Attachment.Done
    readonly property bool _shimmering: root._isUploading || root._isProcessing
    readonly property bool _vertical: root.orientation === Attachment.Vertical

    readonly property bool _hasName: root.name.length > 0
    readonly property bool _hasDetail: root.detail.length > 0
    readonly property bool _hasContent: root._hasName || root._hasDetail
    readonly property bool _hasCustomIcon: root.iconCode > 0 || root.iconSource.toString().length > 0
    readonly property bool _hasImage: root.mediaVariant === Attachment.Image && root.imageSource.toString().length > 0

    readonly property int _mediaSize: root.size === Attachment.XS ? 28 : (root.size === Attachment.SM ? 32 : 40)
    readonly property int _imagePixelSize: Math.ceil(root._mediaSize * Math.max(2, Screen.devicePixelRatio))
    readonly property int _glyphSize: {
        if (root._vertical)
            return root.size === Attachment.XS ? 18 : 24;
        return root.size === Attachment.XS ? 14 : 16;
    }
    readonly property int _fontSize: root.size === Attachment.MD ? Theme.fontSizeSmall : Theme.fontSizeMicro
    readonly property int _descriptionSize: root.size === Attachment.MD ? Theme.fontSizeMicro : Theme.fontSizeMicro - 1
    readonly property int _gap: root.size === Attachment.MD ? 8 : (root.size === Attachment.SM ? 10 : 6)
    readonly property int _padX: root.size === Attachment.MD ? 10 : (root.size === Attachment.SM ? 8 : 6)
    readonly property int _padY: root.size === Attachment.MD ? 8 : (root.size === Attachment.SM ? 6 : 4)
    readonly property int _mediaPad: root.size === Attachment.MD ? 8 : (root.size === Attachment.SM ? 6 : 4)
    readonly property int _actionSize: root.size === Attachment.XS ? 18 : 20
    readonly property real _radius: Theme.radiusCard

    readonly property int _glyphKind: {
        if (root._hasCustomIcon)
            return MicroGlyph.File;
        const ext = root._extension();
        if (ext === "png" || ext === "jpg" || ext === "jpeg" || ext === "gif"
                || ext === "webp" || ext === "bmp" || ext === "svg" || ext === "heic" || ext === "avif")
            return MicroGlyph.Image;
        return MicroGlyph.File;
    }

    function _extension(): string {
        const dot = root.name.lastIndexOf(".");
        if (dot < 0 || dot === root.name.length - 1)
            return "";
        return root.name.substring(dot + 1).toLowerCase();
    }

    readonly property color _fillColor: {
        if (root.interactive && (root.hovered || root.pressed))
            return root.pressed
                ? Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.07 : 0.05)
                : Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.04 : 0.028);
        return Theme.surfaceColor;
    }

    readonly property color _borderColor: {
        if (root._isError)
            return Theme.withAlpha(Theme.dangerColor, Theme.isDark ? 0.34 : 0.30);
        if (root._isIdle)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.26 : 0.26);
        if (root.interactive && (root.hovered || root.pressed))
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.20 : 0.24);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.10 : 0.12);
    }

    readonly property color _mediaFill: {
        if (root._isError)
            return Theme.withAlpha(Theme.dangerColor, Theme.isDark ? 0.14 : 0.10);
        return Theme.isDark ? Theme.mix(Theme.surfaceColor, Theme.textColor, 0.08)
                            : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.055);
    }

    readonly property color _mediaInk: root._isError ? Theme.dangerColor : Theme.textColor
    readonly property color _titleColor: Theme.textColor
    readonly property color _detailColor: Theme.mutedTextColor

    readonly property real _imageOpacity: root._isIdle || root._isDone ? 1.0 : 0.6

    implicitWidth: root._vertical
        ? Math.max(root._mediaSize, root._hasContent ? Math.max(verticalTitleText.implicitWidth, verticalDetailText.implicitWidth) : 0) + root._padX * 2
        : Math.max(160,
                   root._mediaSize + root._gap
                   + Math.max(titleText.implicitWidth, detailText.implicitWidth)
                   + (root.removable ? root._gap + root._actionSize : 0)
                   + root._padX * 2)
    implicitHeight: root._vertical
        ? root._mediaSize + root._padY * 2
          + (root._hasContent ? root._gap + verticalContentCol.implicitHeight : 0)
        : Math.max(root._mediaSize + root._mediaPad * 2,
                   contentCol.implicitHeight + root._padY * 2)
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    activeFocusOnTab: root.interactive && root.enabled
    Accessible.role: root.interactive ? Accessible.Button : Accessible.Graphic
    Accessible.name: root.name

    onActiveFocusChanged: {
        if (!activeFocus || !root.interactive) {
            root._keyboardFocus = false;
            root._mousePressed = false;
        } else {
            root._keyboardFocus = !root._mousePressed;
        }
    }

    Keys.onReturnPressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    Keys.onEnterPressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    Keys.onSpacePressed: event => {
        if (!root.interactive || !root.enabled)
            return;
        root.clicked();
        event.accepted = true;
    }

    HoverHandler {
        id: triggerHover

        enabled: root.enabled && root.interactive
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    FramePlate {
        anchors.fill: parent
        fillColor: root._fillColor
        borderColor: root._isIdle ? "transparent" : root._borderColor
        radius: root._radius
        topSheen: Theme.isDark && root.interactive && (root.hovered || root.pressed)
    }

    Shape {
        id: idleDash

        anchors.fill: parent
        visible: root._isIdle
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root._borderColor
            strokeWidth: Theme.hairlineWidth
            fillColor: "transparent"
            strokeStyle: ShapePath.DashLine
            dashPattern: [4, 4]

            Behavior on strokeColor {
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }

            PathRectangle {
                x: Theme.hairlineWidth * 0.5
                y: Theme.hairlineWidth * 0.5
                width: Math.max(0, idleDash.width - Theme.hairlineWidth)
                height: Math.max(0, idleDash.height - Theme.hairlineWidth)
                radius: Math.max(0, Math.min(root._radius, Math.min(idleDash.width, idleDash.height) * 0.5))
            }
        }
    }

    Rectangle {
        id: focusRing

        anchors.fill: parent
        anchors.margins: -3
        antialiasing: true
        color: "transparent"
        border.width: 2
        border.color: Theme.accentBorderColor
        radius: root._radius + 2
        opacity: root._keyboardFocus ? 1.0 : 0.0
        visible: root._keyboardFocus || opacity > 0.001

        Behavior on opacity {
            OpacityAnimator {
                duration: Theme.durationFast
                easing.type: Easing.OutCubic
            }
        }
    }

    // Full-card trigger behind the actions so action buttons keep pointer priority
    MouseArea {
        id: triggerArea

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        enabled: root.interactive && root.enabled
        z: 1
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: root._mousePressed = true
        onReleased: root._mousePressed = false
        onClicked: {
            if (root.enabled)
                root.clicked();
        }
    }

    RowLayout {
        visible: !root._vertical
        anchors.fill: parent
        anchors.leftMargin: root._padX
        anchors.rightMargin: root._padX
        anchors.topMargin: root._padY
        anchors.bottomMargin: root._padY
        spacing: root._gap
        z: 2

        Item {
            id: mediaSlot

            Layout.preferredWidth: root._mediaSize
            Layout.preferredHeight: root._mediaSize
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusMedium
                color: root._mediaFill

                RoundedImage {
                    anchors.fill: parent
                    visible: root._hasImage
                    radius: Theme.radiusMedium
                    source: root._hasImage ? root.imageSource : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: root._imagePixelSize
                    sourceSize.height: root._imagePixelSize
                    opacity: root._imageOpacity

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Spinner {
                    anchors.centerIn: parent
                    visible: !root._hasImage && root._isUploading
                    size: Spinner.XS
                    tone: Spinner.Muted
                    running: root._isUploading && root.visible
                }

                MicroGlyph {
                    anchors.centerIn: parent
                    visible: !root._hasImage && !root._isUploading && !root._hasCustomIcon
                    kind: root._glyphKind
                    size: root._glyphSize
                    color: root._mediaInk
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !root._hasImage && !root._isUploading && root._hasCustomIcon
                    code: root.iconCode
                    source: root.iconSource
                    size: root._glyphSize
                    color: root._mediaInk
                }
            }
        }

        Column {
            id: contentCol

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Item {
                width: parent.width
                height: titleText.implicitHeight

                Text {
                    id: titleText

                    width: parent.width
                    visible: root._hasName
                    text: root.name
                    color: root._titleColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root._fontSize
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }

                Rectangle {
                    visible: root._hasName && root._shimmering
                    anchors.fill: parent
                    clip: true
                    color: "transparent"
                    opacity: 0.32

                    Rectangle {
                        id: shimmerBand

                        readonly property real _hw: 0.30
                        readonly property real _c: root._shimmerPhase
                        readonly property real _p1: Math.max(0.001, Math.min(0.997, _c - _hw))
                        readonly property real _p2: Math.max(_p1 + 0.001, Math.min(0.998, _c))
                        readonly property real _p3: Math.max(_p2 + 0.001, Math.min(0.999, _c + _hw))

                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal

                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: shimmerBand._p1; color: "transparent" }
                            GradientStop { position: shimmerBand._p2; color: Theme.withAlpha(Theme.brightTextColor, 0.5) }
                            GradientStop { position: shimmerBand._p3; color: "transparent" }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }
            }

            Text {
                id: detailText

                width: parent.width
                visible: root._hasDetail
                text: root.detail
                color: root._detailColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: root._descriptionSize
                renderType: Text.QtRendering
            }
        }

        Item {
            visible: root.removable
            Layout.preferredWidth: root._actionSize
            Layout.preferredHeight: root._actionSize
            Layout.alignment: Qt.AlignVCenter
            z: 3

            Rectangle {
                anchors.fill: parent
                antialiasing: true
                radius: Theme.radiusSmall
                color: removeArea.containsMouse ? Theme.fillHover : "transparent"

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            MicroGlyph {
                anchors.centerIn: parent
                kind: MicroGlyph.Close
                size: root.size === Attachment.XS ? 8 : 9
                color: removeArea.containsMouse ? Theme.textColor : Theme.mutedTextColor
            }

            MouseArea {
                id: removeArea

                anchors.fill: parent
                enabled: root.enabled
                hoverEnabled: true
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.removeRequested()
            }
        }
    }

    Column {
        visible: root._vertical
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: root._padY
        anchors.leftMargin: root._padX
        anchors.rightMargin: root._padX
        spacing: root._gap
        z: 2

        Item {
            id: verticalMedia

            width: parent.width
            height: root._mediaSize

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusMedium
                color: root._mediaFill

                RoundedImage {
                    anchors.fill: parent
                    visible: root._hasImage
                    radius: Theme.radiusMedium
                    source: root._hasImage ? root.imageSource : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: root._imagePixelSize
                    sourceSize.height: root._imagePixelSize
                    opacity: root._imageOpacity

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Spinner {
                    anchors.centerIn: parent
                    visible: !root._hasImage && root._isUploading
                    size: Spinner.SM
                    tone: Spinner.Muted
                    running: root._isUploading && root.visible
                }

                MicroGlyph {
                    anchors.centerIn: parent
                    visible: !root._hasImage && !root._isUploading && !root._hasCustomIcon
                    kind: root._glyphKind
                    size: root._glyphSize
                    color: root._mediaInk
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !root._hasImage && !root._isUploading && root._hasCustomIcon
                    code: root.iconCode
                    source: root.iconSource
                    size: root._glyphSize
                    color: root._mediaInk
                }
            }

            Item {
                visible: root.removable
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 3
                width: root._actionSize
                height: root._actionSize
                z: 3

                Rectangle {
                    anchors.fill: parent
                    antialiasing: true
                    radius: Theme.radiusSmall
                    color: removeAreaV.containsMouse ? Theme.fillHover : Theme.withAlpha(Theme.surfaceColor, 0.72)

                    Behavior on color {
                        ColorAnimation {
                            duration: Theme.durationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                MicroGlyph {
                    anchors.centerIn: parent
                    kind: MicroGlyph.Close
                    size: root.size === Attachment.XS ? 8 : 9
                    color: removeAreaV.containsMouse ? Theme.textColor : Theme.mutedTextColor
                }

                MouseArea {
                    id: removeAreaV

                    anchors.fill: parent
                    enabled: root.enabled
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.removeRequested()
                }
            }
        }

        Column {
            id: verticalContentCol

            visible: root._hasContent
            width: parent.width
            spacing: 2

            Item {
                width: parent.width
                height: verticalTitleText.implicitHeight

                Text {
                    id: verticalTitleText

                    width: parent.width
                    visible: root._hasName
                    text: root.name
                    color: root._titleColor
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root._fontSize
                    font.weight: Font.Medium
                    renderType: Text.QtRendering
                }

                Rectangle {
                    visible: root._hasName && root._shimmering
                    anchors.fill: parent
                    clip: true
                    color: "transparent"
                    opacity: 0.32

                    Rectangle {
                        id: shimmerBandV

                        readonly property real _hw: 0.30
                        readonly property real _c: root._shimmerPhase
                        readonly property real _p1: Math.max(0.001, Math.min(0.997, _c - _hw))
                        readonly property real _p2: Math.max(_p1 + 0.001, Math.min(0.998, _c))
                        readonly property real _p3: Math.max(_p2 + 0.001, Math.min(0.999, _c + _hw))

                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal

                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: shimmerBandV._p1; color: "transparent" }
                            GradientStop { position: shimmerBandV._p2; color: Theme.withAlpha(Theme.brightTextColor, 0.5) }
                            GradientStop { position: shimmerBandV._p3; color: "transparent" }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }
            }

            Text {
                id: verticalDetailText

                width: parent.width
                visible: root._hasDetail
                text: root.detail
                color: root._detailColor
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: root._descriptionSize
                renderType: Text.QtRendering
            }
        }
    }

    NumberAnimation {
        target: root
        property: "_shimmerPhase"
        from: -0.35
        to: 1.35
        duration: 1400
        loops: Animation.Infinite
        easing.type: Easing.InOutSine
        running: root._shimmering && root.visible
    }
}
