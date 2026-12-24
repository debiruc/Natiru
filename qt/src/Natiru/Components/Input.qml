pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Natiru.Core

FocusScope {
    id: root

    enum Variant {
        Filled,
        Outline,
        Ghost
    }

    enum Size {
        SM,
        MD,
        LG
    }

    property int variant: Input.Filled
    property int size: Input.MD
    property alias text: field.text
    property string placeholderText: ""
    property bool invalid: false
    property bool readOnly: false
    property bool password: false
    property bool passwordToggle: true
    property string passwordCharacter: "\u2022"
    property bool clearable: false
    property bool mono: false
    property bool pill: false
    property real radius: -1
    // Borderless transparent chrome for embedding inside composite surfaces like popup search fields
    property bool embedded: false
    property bool showSearchGlyph: false
    property int leadingIconCode: 0
    property url leadingIconSource
    property int trailingIconCode: 0
    property url trailingIconSource
    property string prefixText: ""
    property string suffixText: ""
    property alias maximumLength: field.maximumLength
    property alias validator: field.validator
    property alias inputMethodHints: field.inputMethodHints
    property alias horizontalAlignment: field.horizontalAlignment
    property bool selectAllOnFocus: false

    readonly property bool editing: field.activeFocus
    readonly property alias acceptableInput: field.acceptableInput

    // Group-splicing contract shared with Button and ButtonGroupText
    readonly property string natiruGroupSlot: "input"
    property bool _inGroup: false
    property bool _flatLeft: false
    property bool _flatRight: false
    property bool _flatTop: false
    property bool _flatBottom: false
    property bool _hideLeftBorder: false
    property bool _hideRightBorder: false
    property bool _hideTopBorder: false
    property bool _hideBottomBorder: false

    property bool _revealPassword: false

    signal accepted()
    signal textEdited(string text)
    signal editingFinished()
    signal cleared()
    // Raw key event passthrough for list navigation and popup dismissal shortcuts
    signal keyPressed(var event)
    signal keyReleased(var event)

    function focusInput() {
        field.forceActiveFocus();
    }

    function selectAll() {
        field.selectAll();
    }

    function clear() {
        field.clear();
        root.cleared();
        field.forceActiveFocus();
    }

    readonly property bool _isEmbedded: root.embedded
    readonly property bool _drawChrome: !root._isEmbedded
    readonly property bool focused: field.activeFocus
    readonly property bool hovered: boxHover.hovered && root.enabled
    readonly property bool interactive: root.enabled
    readonly property bool _masked: root.password && !root._revealPassword
    readonly property bool _showLeadingIcon: root.leadingIconCode > 0 || root.leadingIconSource.toString().length > 0
    readonly property bool _showTrailingIcon: root.trailingIconCode > 0 || root.trailingIconSource.toString().length > 0
    readonly property bool _showClear: root.clearable && root.enabled && !root.readOnly && field.text.length > 0
    readonly property bool _showPasswordToggle: root.password && root.passwordToggle && root.enabled

    FieldChrome {
        id: chrome

        variant: root.variant
        size: root.size
        pill: root.pill
        explicitRadius: root.radius
        height: root.height
        enabled: root.enabled
        focused: root.focused
        hovered: root.hovered
        invalid: root.invalid
        readOnly: root.readOnly
        embedded: root.embedded
        inGroup: root._inGroup
    }

    property int targetHeight: chrome.targetHeight
    property int fontSize: chrome.fontSize
    property int iconSize: chrome.iconSize
    property int hPad: chrome.hPad
    property int contentGap: chrome.contentGap
    property int clearSize: chrome.clearSize
    readonly property int _eyeSize: root.size === Input.SM ? 20 : 22
    property real baseRadius: chrome.baseRadius
    readonly property bool _emphasizedBorder: chrome.emphasizedBorder

    // Public visual surface: subclasses override these 1-3 properties to restyle the trigger box
    property color fillColor: chrome.fillColor
    property color borderColor: chrome.borderColor
    property color iconColor: chrome.iconColor

    readonly property int _drawSize: root.size === Input.SM ? 13 : 14

    property color affixColor: root.focused ? Theme.mutedTextColor : Theme.placeholderTextColor

    implicitWidth: 220
    implicitHeight: root.targetHeight
    opacity: root.enabled ? 1.0 : Theme.disabledOpacity
    z: root._inGroup ? (root.focused ? 3 : (root.invalid ? 2 : (root.hovered ? 1 : 0))) : 0
    Accessible.role: Accessible.EditableText
    Accessible.name: root.placeholderText

    onPasswordChanged: {
        if (!root.password)
            root._revealPassword = false;
    }

    HoverHandler {
        id: boxHover

        enabled: root.enabled && !root._isEmbedded
        cursorShape: Qt.IBeamCursor
    }

    SurfacePlate {
        id: framePlate

        anchors.fill: parent
        visible: root._drawChrome
        fillColor: root.fillColor
        borderColor: root.borderColor
        radius: root.baseRadius
        topSheen: chrome.showTopSheen && root._drawChrome
        flatLeft: root._flatLeft
        flatRight: root._flatRight
        flatTop: root._flatTop
        flatBottom: root._flatBottom
        drawTop: !root._hideTopBorder || root._emphasizedBorder
        drawRight: !root._hideRightBorder || root._emphasizedBorder
        drawBottom: !root._hideBottomBorder || root._emphasizedBorder
        drawLeft: !root._hideLeftBorder || root._emphasizedBorder
    }

    // Sits underneath interactive inline actions so clicking padding focuses the field
    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: root.enabled ? Qt.IBeamCursor : Qt.ArrowCursor
        onPressed: mouse => {
            field.forceActiveFocus();
            const mapped = field.mapFromItem(root, mouse.x, mouse.y);
            field.cursorPosition = field.positionAt(mapped.x, mapped.y);
            mouse.accepted = false;
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.hPad
        anchors.rightMargin: root.hPad
        spacing: root.contentGap

        Icon {
            visible: root._showLeadingIcon
            code: root.leadingIconCode
            source: root.leadingIconSource
            size: root.iconSize
            color: root.iconColor
        }

        MicroGlyph {
            visible: root._isEmbedded && root.showSearchGlyph
            kind: MicroGlyph.Search
            size: root._drawSize
            color: root.iconColor
        }

        Text {
            visible: root.prefixText.length > 0
            text: root.prefixText
            color: root.affixColor
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            renderType: Text.QtRendering

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: field.text.length === 0 && field.preeditText.length === 0 && root.placeholderText.length > 0
                text: root.placeholderText
                color: Theme.placeholderTextColor
                elide: Text.ElideRight
                horizontalAlignment: field.horizontalAlignment
                font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
                font.pixelSize: root.fontSize
                renderType: Text.QtRendering
            }

            TextInput {
                id: field

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                focus: true
                activeFocusOnTab: root.enabled
                enabled: root.enabled
                readOnly: root.readOnly
                selectByMouse: true
                color: root.readOnly ? Theme.mutedTextColor : Theme.textColor
                selectionColor: Theme.withAlpha(Theme.accentColor, Theme.isDark ? 0.34 : 0.22)
                selectedTextColor: Theme.isDark ? Theme.brightTextColor : Theme.textColor
                echoMode: root._masked ? TextInput.Password : TextInput.Normal
                passwordCharacter: root.passwordCharacter
                font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
                font.pixelSize: root.fontSize
                font.letterSpacing: root._masked ? 1.5 : 0
                renderType: Text.QtRendering
                cursorDelegate: TextCaret {}

                onActiveFocusChanged: {
                    if (activeFocus && root.selectAllOnFocus)
                        selectAll();
                }

                Keys.onPressed: event => {
                    if (root._isEmbedded)
                        root.keyPressed(event);
                }

                Keys.onReleased: event => {
                    if (root._isEmbedded)
                        root.keyReleased(event);
                }

                onAccepted: root.accepted()
                onTextEdited: root.textEdited(field.text)
                onEditingFinished: root.editingFinished()
            }
        }

        Text {
            visible: root.suffixText.length > 0
            text: root.suffixText
            color: root.affixColor
            font.family: root.mono ? Theme.monoFontFamily : Theme.fontFamily
            font.pixelSize: root.fontSize
            renderType: Text.QtRendering

            Behavior on color {
                enabled: !Theme.paletteTransitioning
                ColorAnimation {
                    duration: Theme.durationFast
                    easing.type: Easing.OutCubic
                }
            }
        }

        Item {
            visible: root._showClear
            Layout.preferredWidth: root.clearSize
            Layout.preferredHeight: root.clearSize

            Rectangle {
                anchors.fill: parent
                antialiasing: true
                radius: height * 0.5
                color: clearArea.pressed ? Theme.fillPressed : (clearArea.containsMouse ? Theme.fillHover : Theme.fillFaint)

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            MicroGlyph {
                anchors.centerIn: parent
                kind: MicroGlyph.Close
                size: root.size === Input.SM ? 9 : 10
                color: clearArea.containsMouse ? Theme.textColor : Theme.placeholderTextColor
            }

            MouseArea {
                id: clearArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clear()
            }
        }

        Item {
            visible: root._showPasswordToggle
            Layout.preferredWidth: root._eyeSize
            Layout.preferredHeight: root._eyeSize

            Rectangle {
                anchors.fill: parent
                antialiasing: true
                radius: Theme.radiusSmall
                color: eyeArea.pressed ? Theme.fillPressed : (eyeArea.containsMouse ? Theme.fillHover : "transparent")

                Behavior on color {
                    enabled: !Theme.paletteTransitioning
                    ColorAnimation {
                        duration: Theme.durationFast
                        easing.type: Easing.OutCubic
                    }
                }
            }

            MicroGlyph {
                anchors.centerIn: parent
                kind: root._revealPassword ? MicroGlyph.EyeOff : MicroGlyph.Eye
                size: 14
                color: eyeArea.containsMouse ? Theme.textColor : Theme.placeholderTextColor
            }

            MouseArea {
                id: eyeArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root._revealPassword = !root._revealPassword
            }
        }

        Icon {
            visible: root._showTrailingIcon
            code: root.trailingIconCode
            source: root.trailingIconSource
            size: root.iconSize
            color: root.iconColor
        }
    }
}
