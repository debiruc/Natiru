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

    readonly property int targetHeight: root.size === root._lg ? 40 : (root.size === root._sm ? 28 : 34)
    readonly property int fontSize: root.size === root._lg ? Theme.fontSizeBase
        : (root.size === root._sm ? Theme.fontSizeSmall : Theme.fontSizeMedium)
    readonly property int iconSize: root.size === root._lg ? 15 : (root.size === root._sm ? 13 : 14)
    readonly property int hPad: root.size === root._lg ? 13 : (root.size === root._sm ? 9 : 11)
    readonly property int contentGap: root.size === root._lg ? 8 : (root.size === root._sm ? 6 : 7)
    readonly property int clearSize: root.size === root._sm ? 16 : 18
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
        if (Theme.isDark) {
            if (root.focused)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, 0.052);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, root.hovered ? 0.068 : 0.040);
        }
        if (root.focused)
            return Theme.surfaceColor;
        return Theme.mix(Theme.surfaceColor, Theme.textColor, root.hovered ? 0.058 : 0.038);
    }

    readonly property color borderColor: {
        if (root.embedded)
            return "transparent";
        if (root._isGhost && !root.focused && !root.invalid)
            return "transparent";
        if (root.invalid) {
            const weight = root.focused
                ? (Theme.isDark ? 0.78 : 0.86)
                : (root.hovered ? (Theme.isDark ? 0.64 : 0.72) : (Theme.isDark ? 0.50 : 0.60));
            return Theme.mix(Theme.surfaceColor, Theme.dangerColor, weight);
        }
        if (root.focused) {
            if (root.readOnly)
                return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.24 : 0.26);
            return Theme.mix(Theme.surfaceColor, Theme.accentColor, Theme.isDark ? 0.80 : 0.86);
        }
        if (root.readOnly)
            return Theme.mix(Theme.surfaceColor, Theme.textColor, Theme.isDark ? 0.06 : 0.08);
        if (root._isOutline || root.inGroup) {
            const w = root.hovered ? (Theme.isDark ? 0.20 : 0.24) : (Theme.isDark ? 0.13 : 0.15);
            return Theme.mix(Theme.surfaceColor, Theme.textColor, w);
        }
        const restWeight = root.hovered ? (Theme.isDark ? 0.16 : 0.18) : (Theme.isDark ? 0.085 : 0.095);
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
