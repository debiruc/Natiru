# Natiru Theming & Customization Reference

`Theme` is a C++ singleton exposed from `Natiru.Core` (`import Natiru.Core`). Default values are generated from `shared/tokens.json` via `python shared/gen_tokens.py`.

## 1. Mode, Accent & Presets

```qml
Theme.mode = Theme.Dark             // Theme.System | Theme.Dark | Theme.Light
Theme.toggleMode()                  // toggles Dark <-> Light
Theme.accent = "violet"             // "crimson" | "violet" | "ash" | "cyan" | "emerald" | "amber"
Theme.setCustomAccent("#e86a33")    // optional 2nd arg: custom aura QColor
Theme.clearCustomAccent()

Theme.applyPreset("sharp")          // "default" | "sharp" | "rounded" | "compact"
Theme.resetTheme()                  // restores generated defaults
```

Read-only status properties: `Theme.isDark`, `Theme.availableAccents`, `Theme.hasCustomAccent`, `Theme.preset`, `Theme.availablePresets()`.

## 2. Semantic Color Tokens (`NOTIFY paletteChanged`)

- **Surfaces & text**: `canvasColor`, `surfaceColor`, `elevatedColor`, `textColor`, `mutedTextColor`, `placeholderTextColor`, `faintTextColor`, `brightTextColor`
- **Accent**: `accentColor`, `accentHoverColor`, `accentPressedColor`, `accentTextColor`, `accentSoftColor`, `accentBorderColor`, `auraColor`
- **Status**: `infoColor`, `successColor`, `warnColor`, `dangerColor`, `dangerHoverColor`, `dangerPressedColor`
- **Chrome & overlays**: `fillFaint`, `fillHover`, `fillPressed`, `borderColor`, `hairline`, `hairlineStrong`, `glassTint`, `topHighlight`, `shadowColor`, `overlayTint` (white in Dark, black in Light), `inverseSurfaceColor`, `inverseTextColor`, `inverseBorderColor`, `scrimColor`
- **Color math helpers**: `Theme.withAlpha(color, alpha)`, `Theme.mix(fromColor, toColor, t)`

## 3. Runtime-Overridable Design Tokens

All typography, radius, spacing, and motion tokens can be overridden live at runtime (assigning `0` is valid for sharp corners or disabled animations; call `Theme.resetTheme()` to restore defaults):

- **Typography (`typographyChanged`)**: `fontFamily`, `monoFontFamily`, `fontSizeMicro` (11), `fontSizeSmall` (12), `fontSizeMedium` (13), `fontSizeBase` (14), `fontSizeTitle` (17), `fontSizeHero` (26)
- **Radii (`radiusChanged`)**: `radiusSmall` (6), `radiusMedium` (8), `radiusCard` (12), `radiusGlass` (14)
- **Spacing (`spacingChanged`)**: `spacingXS` (4), `spacingSmall` (6), `spacingMedium` (10), `spacingLarge` (16), `spacingXL` (24)
- **Motion (`motionChanged`)**: `durationFast` (140), `durationNormal` (200), `durationSlow` (260), `durationPress` (110), `durationPopupIn` (150), `durationPopupOut` (110)
- **Constants**: `hairlineWidth` (1 physical px), `disabledOpacity` (0.45), `rowHeight` (32), `titleBarHeight` (42), `sideBarWidth` (268), `iconFontFamily`

## 4. Subclassing & Per-Component Customization

### Tier 1: Override exposed visual properties (recommended for most tweaks)
Keep focus rings, animations, accessibility, and `ButtonGroup` splicing intact:

```qml
// AccentCard.qml
pragma ComponentBehavior: Bound
import QtQuick
import Natiru.Core
import Natiru.Components as N

N.Card {
    fillColor: Theme.accentSoftColor
    borderColor: Theme.accentBorderColor
    radius: Theme.radiusGlass
}
```

### Tier 2: Replace `background:` or `contentItem:`
`Basic.Control` / `Basic.Popup` subclasses (`Button`, `Checkbox`, `Radio`, `Toggle`, `Tab`, `Modal`, `Popover`) defer instantiation of default `background` / `contentItem` when overridden. Bind to standardized public state (`hovered`, `pressed`, `focused`, `visualFocus`, `interactive`, `invalid`):

```qml
N.Button {
    id: customBtn
    text: qsTr("Custom Shell")
    background: Rectangle {
        radius: 999
        color: customBtn.pressed ? Theme.accentPressedColor
            : (customBtn.hovered ? Theme.accentHoverColor : Theme.accentColor)
    }
}
```

### Tier 3: Replace list/toast items via delegates
Use `optionDelegate` on `Select`/`Combobox` or `toastDelegate` on `ToastHost` with minimal `required property` declarations:

```qml
N.Select {
    model: [
        { value: "us", label: "US East", description: "Virginia" },
        { value: "eu", label: "EU West", description: "Frankfurt" }
    ]
    optionDelegate: Rectangle {
        required property string label
        required property bool selected
        required property bool highlighted

        implicitHeight: 34
        radius: Theme.radiusSmall
        color: highlighted ? Theme.fillHover : "transparent"

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 10
            text: parent.label
            color: parent.selected ? Theme.accentTextColor : Theme.textColor
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
        }
    }
}
```
