pragma ComponentBehavior: Bound

import QtQuick
import Natiru.Core

/* Shared trigger-box metrics and color resolution for Input, Select, Combobox, DatePicker and DateRangePicker.
 * Consumers bind their own state (variant, size, pill, focused, hovered, invalid, readOnly, disabled) into the
 * inputs and read the resolved metrics/colors, so the five controls stay visually identical by construction
 * while subclasses of each control can still override the per-instance *Color properties on the control itself */
QtObject {
    id: root

    // Inputs mirrored from the owning control
    property int variant: 0
    property int size: 1
    property bool pill: false
    property real explicitRadius: -1
    property real height: 0
    property bool enabled: true
    property bool focused: false
    property bool hovered: false
    property bool invalid: false
    property bool readOnly: false
    // Input-only variant: borderless chrome embedded in a composite surface (popup search field)
    property bool embedded: false
    // Input-only: spliced ButtonGroup members keep the outline border when variant is Filled
    property bool inGroup: false

    readonly property int _sm: 0
    readonly property int _md: 1
    readonly property int _lg: 2
    readonly property int _filled: 0
    readonly property int _outline: 1
    readonly property int _ghost: 2

    readonly property bool _isFilled: root.variant === root._filled
    readonly property bool _isOutline: root.variant === root._outline
    readonly property bool _isGhost: root.variant === root._ghost

    readonly property int targetHeight: Theme.components.fieldHeight(root.size)
    readonly property int fontSize: root.size === root._lg ? Theme.fontSizeBase
        : (root.size === root._sm ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    readonly property int iconSize: Theme.components.fieldIconSize(root.size)
    readonly property int hPad: Theme.components.fieldPadding(root.size)
    readonly property int contentGap: Theme.components.fieldGap(root.size)
    readonly property int clearSize: Theme.components.fieldClearSize(root.size)
    readonly property real baseRadius: root.pill
        ? root.height * 0.5
        : (root.explicitRadius >= 0 ? root.explicitRadius
           : (root.size === root._sm ? Theme.radiusSmall : Theme.radiusMedium))

    readonly property bool showTopSheen: root._isFilled && root.enabled && !root.readOnly
        && !root.focused && !root.invalid && !root.embedded
    readonly property bool emphasizedBorder: !root.embedded && ((root.focused && !root.readOnly) || root.invalid)

    readonly property color fillColor: {
        if (root.embedded)
            return "transparent";
        if (!root.enabled)
            return root._isGhost ? "transparent" : Theme.fillFaint;
        if (root.readOnly) {
            if (root._isGhost)
                return "transparent";
            return Theme.isDark
                ? Theme.mix(Theme.surfaceColor, Theme.canvasColor, 0.44)
                : Theme.mix(Theme.surfaceColor, Theme.textColor, 0.016);
        }
        if (root._isGhost) {
            if (root.focused)
                return Theme.fillFaint;
            return root.hovered ? Theme.fillFaint : "transparent";
        }
        if (root._isOutline) {
            if (!Theme.isDark)
                return Theme.surfaceColor;
            if (root.focused)
                return Theme.mix(Theme.canvasColor, Theme.textColor, 0.04);
            return root.hovered
                ? Theme.mix(Theme.canvasColor, Theme.textColor, 0.025)
                : Theme.canvasColor;
        }
        const weight = root.focused ? Theme.components.fieldFocusMix
            : (root.hovered ? Theme.components.fieldHoverMix : Theme.components.fieldFillMix);
        return Theme.mix(Theme.surfaceColor, Theme.textColor, weight);
    }

    readonly property color borderColor: {
        if (root.embedded)
            return "transparent";
        if (root._isGhost && !root.focused && !root.invalid)
            return "transparent";
        if (root.invalid) {
            const weight = root.focused
                ? Theme.components.fieldInvalidFocusMix
                : (root.hovered ? Theme.components.fieldInvalidHoverMix : Theme.components.fieldInvalidMix);
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, weight);
        }
        if (root.focused) {
            if (root.readOnly)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.24 : 0.26);
            return Theme.mix(Theme.surfaceColor, Theme.accentColor, Theme.components.fieldFocusBorderMix);
        }
        if (root.readOnly)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.06 : 0.08);
        if (root._isOutline || root.inGroup) {
            const w = root.hovered ? Theme.components.fieldOutlineHoverMix : Theme.components.fieldOutlineMix;
            return Theme.mix(Theme.surfaceColor, Theme.textColor, w);
        }
        const restWeight = root.hovered ? Theme.components.fieldBorderHoverMix : Theme.components.fieldBorderMix;
        return Theme.mix(Theme.surfaceColor, Theme.textColor, restWeight);
    }

    readonly property color iconColor: {
        if (root.invalid)
            return Theme.mix(Theme.mutedTextColor, Theme.dangerColor, root.focused ? 0.82 : 0.62);
        if (root.focused)
            return Theme.mutedTextColor;
        if (root.hovered)
            return Theme.mix(Theme.placeholderTextColor, Theme.mutedTextColor, 0.5);
        return Theme.placeholderTextColor;
    }
}
