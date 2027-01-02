# Shared design data

[`tokens.json`](tokens.json) defines the palette seeds, typography, metrics, motion, presets and component values for both renderers. Keep platform behavior, event handling and layout code in the native backends.

## Changing a value

1. Edit the neutral data. Define component values once, in logical pixels, milliseconds or unitless ratios. Use a dark/light pair for a mode-dependent value.
2. Run `python shared/gen_tokens.py` from the repository root. It writes the Qt palette and component headers, the Rust theme module, the Cargo font copies and the package license.
3. Run `python shared/gen_icons.py` after updating Lucide. It regenerates both glyph catalogs and the Cargo copy of the font and license.
4. Run `python shared/tests/test_shared.py`. Check the relevant gallery pages in dark and light modes and with Compact selected. Include the generated outputs with the source edit.

## Contracts

| Data | Qt Quick | GPUI |
| --- | --- | --- |
| Palette storage | `0xAARRGGBB` | `0xRRGGBBAA` |
| Button height | `Theme.components.buttonHeight(Button.MD)` | `component::BUTTON_HEIGHT[Size::Md as usize]` |
| Field height | `Theme.components.fieldHeight(Input.MD)` | `component::FIELD_HEIGHT[1]` |
| Preset | `Theme.applyPreset("compact")` | `theme.apply_preset(Preset::Compact)` |
| Glyph | `Lucide.Folder` | `Lucide::Folder` |

- `gen_tokens.py` mixes sRGB channels before quantization. Runtime custom accents use generated channel tables so the two renderers share rounding, including the alpha channel. Presets change metrics and keep the current mode and accent.
- Size arrays follow the order of `sizes` in each component group. Buttons and spinners start at XS; fields, selection controls, radios, labels, kbd and progress start at SM; badges support SM and MD. Qt Input, Select and Combobox use the same field chrome.
- Icon aliases can share a glyph. The Rust catalog uses typed constants to preserve the same names as Qt. Application-specific graphics stay outside the library.
- The original fonts and their licenses live in `shared/`. Cargo includes files within the crate directory, so `gpui/assets/` contains generated copies. Qt packages use the originals. Consumer builds do not run Python.
