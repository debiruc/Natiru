#!/usr/bin/env python3
"""Generate deterministic Dark and Light theme token tables from shared/tokens.json."""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS_PATH = ROOT / "shared" / "tokens.json"
QT_OUT_PATH = ROOT / "qt" / "src" / "Natiru" / "Core" / "GeneratedTokens.h"
QT_COMPONENTS = QT_OUT_PATH.parent / "include" / "Natiru" / "Core" / "ComponentTokens.h"
RUST_OUT_PATH = ROOT / "gpui" / "src" / "theme" / "generated.rs"

Rgba = tuple[float, float, float, float]


def parse_hex(value: str) -> Rgba:
    raw = value.lstrip("#")
    if len(raw) == 6:
        r, g, b = int(raw[0:2], 16), int(raw[2:4], 16), int(raw[4:6], 16)
        return (r / 255.0, g / 255.0, b / 255.0, 1.0)
    if len(raw) == 8:
        a, r, g, b = int(raw[0:2], 16), int(raw[2:4], 16), int(raw[4:6], 16), int(raw[6:8], 16)
        return (r / 255.0, g / 255.0, b / 255.0, a / 255.0)
    raise ValueError(f"Unsupported hex color: {value}")


def clamp01(v: float) -> float:
    return max(0.0, min(1.0, v))


def with_alpha(color: Rgba, alpha: float) -> Rgba:
    return (color[0], color[1], color[2], clamp01(alpha))


def mix(src: Rgba, dst: Rgba, t: float) -> Rgba:
    k = clamp01(t)
    inv = 1.0 - k
    return (
        src[0] * inv + dst[0] * k,
        src[1] * inv + dst[1] * k,
        src[2] * inv + dst[2] * k,
        src[3] * inv + dst[3] * k,
    )


def to_argb_u32(color: Rgba) -> str:
    r = round(clamp01(color[0]) * 255)
    g = round(clamp01(color[1]) * 255)
    b = round(clamp01(color[2]) * 255)
    a = round(clamp01(color[3]) * 255)
    return f"0x{a:02X}{r:02X}{g:02X}{b:02X}u"


def derive_palette(data: dict, mode_name: str, accent_spec: dict) -> dict[str, Rgba]:
    mode = data["modes"][mode_name]
    sem = data["semantic"]
    is_dark = mode_name == "dark"

    canvas = parse_hex(mode["canvas"])
    surface = parse_hex(mode["surface"])
    text = parse_hex(mode["text"])
    bright = parse_hex(mode["brightText"])
    overlay = parse_hex(mode["overlayTint"])
    glass_base = parse_hex(mode["glassBase"])
    shadow_base = parse_hex(mode["shadowColor"])
    white: Rgba = (1.0, 1.0, 1.0, 1.0)
    black: Rgba = (0.0, 0.0, 0.0, 1.0)

    accent = parse_hex(accent_spec["primary"])
    aura = parse_hex(accent_spec["aura"])
    rules = data["accentRules"]
    accent_text = parse_hex(accent_spec["liftedText"]) if is_dark else mix(accent, black, rules["pressedMix"])

    warn = parse_hex(sem["warn"])
    success = parse_hex(sem["success"])
    danger = parse_hex(sem["danger"])
    info = parse_hex(sem["info"])

    elevated = (
        parse_hex(mode["elevated"])
        if "elevated" in mode
        else (mix(surface, white, mode["elevatedMix"]) if is_dark else surface)
    )

    return {
        "canvas": canvas,
        "surface": surface,
        "elevated": elevated,
        "text": text,
        "mutedText": mix(canvas, text, 0.68),
        "placeholderText": mix(canvas, text, 0.45),
        "faintText": mix(canvas, text, 0.30),
        "brightText": bright,
        "accent": accent,
        "accentHover": mix(accent, white if is_dark else black, rules["hoverMix"]),
        "accentPressed": mix(accent, black, rules["pressedMix"]),
        "accentText": accent_text,
        "accentSoft": with_alpha(accent, rules["softAlpha"][mode_name]),
        "accentBorder": with_alpha(accent, rules["borderAlpha"][mode_name]),
        "aura": aura,
        "warn": warn,
        "success": success,
        "danger": danger,
        "dangerHover": mix(danger, white if is_dark else black, 0.08),
        "dangerPressed": mix(danger, black, 0.16),
        "info": info,
        "fillFaint": with_alpha(overlay, mode["fillFaintAlpha"]),
        "fillHover": with_alpha(overlay, mode["fillHoverAlpha"]),
        "fillPressed": with_alpha(overlay, mode["fillPressedAlpha"]),
        "border": with_alpha(overlay, mode["borderAlpha"]),
        "hairline": with_alpha(overlay, mode["hairlineAlpha"]),
        "hairlineStrong": with_alpha(overlay, mode["hairlineStrongAlpha"]),
        "glassTint": with_alpha(glass_base, mode["glassAlpha"]),
        "topHighlight": with_alpha(white, mode["topHighlightAlpha"]),
        "shadow": with_alpha(shadow_base, mode["shadowAlpha"]),
        "overlayTint": overlay,
        "inverseSurface": parse_hex(mode["inverseSurface"]),
        "inverseText": parse_hex(mode["inverseText"]),
        "inverseBorder": with_alpha(parse_hex(mode["inverseBorder"]), mode["inverseBorderAlpha"]),
        "scrim": with_alpha(parse_hex(mode["scrim"]), mode["scrimAlpha"]),
    }


def emit_accent_table(data: dict, mode_name: str, var_name: str, field_names: list[str]) -> list[str]:
    accents: dict[str, dict] = data["accents"]
    out = [f"inline constexpr std::array<AccentEntry, {len(accents)}> {var_name}{{{{"]
    for accent_id, spec in accents.items():
        pal = derive_palette(data, mode_name, spec)
        out.append("    {")
        out.append(f'        "{accent_id}",')
        out.append("        {")
        for name in field_names:
            out.append(f"            {to_argb_u32(pal[name])},")
        out.append("        },")
        out.append("    },")
    out.append("}};")
    return out


def title(name: str) -> str:
    return name[0].upper() + name[1:]


def snake(name: str) -> str:
    return re.sub(r"(?<=[a-z])(?=[A-Z])", "_", name).lower()


def preset_fields(data: dict) -> dict[str, int]:
    sizes = {"fontSize" + title(k): v for k, v in data["typography"]["scale"].items()}
    metrics = {k: v for k, v in data["metrics"].items() if k.startswith(("radius", "spacing"))}
    fields = sizes | metrics | data["motion"]
    for name, overrides in data["presets"].items():
        if unknown := overrides.keys() - fields.keys():
            raise ValueError(f"Unknown {name} overrides: {unknown}")
    return fields


def component_fields(data: dict):
    for group, spec in data["components"].items():
        sizes = spec.get("sizes", [])
        for key, value in spec.items():
            if key == "sizes":
                continue
            if isinstance(value, list) and len(value) != len(sizes):
                raise ValueError(f"Wrong size count in {group}.{key}")
            yield group + title(key), value, sizes


def emit_qt_components(data: dict) -> str:
    lines = [
        "#pragma once", "", "// Generated by shared/gen_tokens.py from shared/tokens.json", "",
        "#include <QObject>", "#include <QtQmlIntegration/qqmlintegration.h>", "",
        "namespace natiru", "{", "", "class ComponentTokens", "{",
        "    Q_GADGET", "    QML_VALUE_TYPE(componentTokens)", "",
    ]
    methods = []
    for name, value, sizes in component_fields(data):
        if isinstance(value, list):
            kind = "int" if all(isinstance(x, int) for x in value) else "qreal"
            fallback = sizes.index("sm" if name.startswith("button") else "md")
            values = ", ".join(map(str, value))
            methods.extend([
                f"    Q_INVOKABLE {kind} {name}(int size) const", "    {",
                f"        constexpr {kind} values[] = {{{values}}};",
                f"        return values[size >= 0 && size < {len(value)} ? size : {fallback}];", "    }",
            ])
        else:
            kind = "int" if isinstance(value, int) else "qreal"
            expr = f"m_dark ? {value['dark']} : {value['light']}" if isinstance(value, dict) else value
            lines.append(f"    Q_PROPERTY({kind} {name} READ {title(name)} CONSTANT)")
            methods.append(f"    {kind} {title(name)}() const {{ return {expr}; }}")
    lines.extend(["", "public:", "    ComponentTokens() = default;",
                  "    explicit ComponentTokens(bool dark) : m_dark(dark) {}", "", *methods,
                  "", "private:", "    bool m_dark = true;", "};", "", "} // namespace natiru", ""])
    return "\n".join(lines)


def custom_channels(data: dict):
    # A channel lookup preserves the exact sRGB rounding for runtime colors, including alpha
    rule = data["accentRules"]
    for name, target, amount in [
        ("HoverDark", 1, rule["hoverMix"]), ("HoverLight", 0, rule["hoverMix"]),
        ("Pressed", 0, rule["pressedMix"]), ("Lift", 1, rule["customLift"]),
    ]:
        yield name, [round(((i / 255.0) * (1 - amount) + target * amount) * 255) for i in range(256)]


def custom_alphas(data: dict):
    for name in ("softAlpha", "borderAlpha"):
        for mode, alpha in data["accentRules"][name].items():
            yield title(name) + title(mode), round(clamp01(alpha) * 255)


def emit_qt_extras(data: dict) -> list[str]:
    fields = preset_fields(data)
    lines = ["struct Preset", "{", "    std::string_view id;"]
    lines.extend(f"    int {key};" for key in fields)
    lines.extend(["};", "", f"inline constexpr std::array<Preset, {len(data['presets'])}> kPresets{{{{"])
    for name, overrides in data["presets"].items():
        values = ", ".join(str(overrides.get(k, -1)) for k in fields)
        lines.append(f'    {{"{name}", {values}}},')
    lines.extend(["}};", ""])
    for name, channel in custom_channels(data):
        lines.append(f"inline constexpr std::array<std::uint8_t, 256> k{name}{{")
        for start in range(0, 256, 16):
            lines.append("    " + ", ".join(map(str, channel[start:start + 16])) + ",")
        lines.append("};")
    for name, value in custom_alphas(data):
        lines.append(f"inline constexpr int k{name} = {value};")
    return lines + [""]


def emit_qt_header(data: dict) -> str:
    accents: dict[str, dict] = data["accents"]
    typo = data["typography"]
    scale = typo["scale"]
    metrics = data["metrics"]
    motion = data["motion"]

    sample_palette = derive_palette(data, "dark", next(iter(accents.values())))
    field_names = list(sample_palette.keys())

    lines: list[str] = [
        "#pragma once",
        "",
        "// Generated by shared/gen_tokens.py from shared/tokens.json",
        "",
        "#include <array>",
        "#include <cstdint>",
        "#include <string_view>",
        "",
        "namespace natiru::tokens",
        "{",
        "",
        "struct PaletteRgba",
        "{",
    ]
    for name in field_names:
        lines.append(f"    std::uint32_t {name};")
    lines.extend(
        [
            "};",
            "",
            "struct AccentEntry",
            "{",
            "    std::string_view id;",
            "    PaletteRgba palette;",
            "};",
            "",
            f'inline constexpr std::string_view kDefaultAccent = "{data["defaultAccent"]}";',
            f'inline constexpr std::string_view kFontFamily = "{typo["fontFamily"]}";',
            f'inline constexpr std::string_view kMonoFontFamily = "{typo["monoFontFamily"]}";',
            "",
            f'inline constexpr int kFontSizeMicro = {scale["micro"]};',
            f'inline constexpr int kFontSizeSmall = {scale["small"]};',
            f'inline constexpr int kFontSizeMedium = {scale["medium"]};',
            f'inline constexpr int kFontSizeBase = {scale["base"]};',
            f'inline constexpr int kFontSizeTitle = {scale["title"]};',
            f'inline constexpr int kFontSizeHero = {scale["hero"]};',
            "",
            f'inline constexpr int kRadiusSmall = {metrics["radiusSmall"]};',
            f'inline constexpr int kRadiusMedium = {metrics["radiusMedium"]};',
            f'inline constexpr int kRadiusCard = {metrics["radiusCard"]};',
            f'inline constexpr int kRadiusGlass = {metrics["radiusGlass"]};',
            "",
            f'inline constexpr int kSpacingXS = {metrics["spacingXS"]};',
            f'inline constexpr int kSpacingSmall = {metrics["spacingSmall"]};',
            f'inline constexpr int kSpacingMedium = {metrics["spacingMedium"]};',
            f'inline constexpr int kSpacingLarge = {metrics["spacingLarge"]};',
            f'inline constexpr int kSpacingXL = {metrics["spacingXL"]};',
            "",
            f'inline constexpr double kDisabledOpacity = {metrics["disabledOpacity"]};',
            f'inline constexpr int kRowHeight = {metrics["rowHeight"]};',
            f'inline constexpr int kTitleBarHeight = {metrics["titleBarHeight"]};',
            f'inline constexpr int kSideBarWidth = {metrics["sideBarWidth"]};',
            "",
            f'inline constexpr int kDurationFast = {motion["durationFast"]};',
            f'inline constexpr int kDurationNormal = {motion["durationNormal"]};',
            f'inline constexpr int kDurationSlow = {motion["durationSlow"]};',
            f'inline constexpr int kDurationPress = {motion["durationPress"]};',
            f'inline constexpr int kDurationPopupIn = {motion["durationPopupIn"]};',
            f'inline constexpr int kDurationPopupOut = {motion["durationPopupOut"]};',
            "",
        ]
    )

    lines.extend(emit_qt_extras(data))
    lines.extend(emit_accent_table(data, "dark", "kDarkAccents", field_names))
    lines.append("")
    lines.extend(emit_accent_table(data, "light", "kLightAccents", field_names))
    lines.extend(
        [
            "",
            "constexpr const PaletteRgba& PaletteFor(bool dark, std::string_view id)",
            "{",
            "    const auto& table = dark ? kDarkAccents : kLightAccents;",
            "    for (const auto& entry : table)",
            "    {",
            "        if (entry.id == id) return entry.palette;",
            "    }",
            "    return table.front().palette;",
            "}",
            "",
            "} // namespace natiru::tokens",
            "",
        ]
    )
    return "\n".join(lines)


def emit_enum(name: str, variants: dict, default: str) -> list[str]:
    lines = ["#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]", f"pub enum {name} {{"]
    for key in variants:
        if key == default:
            lines.append("    #[default]")
        lines.append(f"    {title(key)},")
    cases = ", ".join(f"Self::{title(k)}" for k in variants)
    lines.extend(["}", "", f"impl {name} {{", f"    pub const ALL: [Self; {len(variants)}] = [{cases}];",
                  "", "    pub const fn as_str(self) -> &'static str {", "        match self {"])
    for key in variants:
        lines.append(f'            Self::{title(key)} => "{key}",')
    lines.extend(["        }", "    }", "}", ""])
    return lines


def emit_rust(data: dict) -> str:
    accents = data["accents"]
    fields = list(derive_palette(data, "dark", next(iter(accents.values()))))
    lines = ["// Generated by shared/gen_tokens.py from shared/tokens.json", "",
             "use gpui::{Rgba, rgba};", "",
             f'pub const FONT_FAMILY: &str = "{data["typography"]["fontFamily"]}";',
             f'pub const MONO_FONT_FAMILY: &str = "{data["typography"]["monoFontFamily"]}";', ""]
    lines.extend(emit_enum("Accent", accents, data["defaultAccent"]))
    lines.extend(emit_enum("Preset", data["presets"], "default"))
    metrics = preset_fields(data) | data["metrics"]
    lines.extend(["#[derive(Clone, Copy, Debug, PartialEq)]", "pub struct Metrics {"])
    for key in metrics:
        kind = "u64" if key.startswith("duration") else "f32"
        lines.append(f"    pub {snake(key)}: {kind},")
    lines.extend(["}", "", "impl Preset {", "    pub const fn metrics(self) -> Metrics {", "        match self {"])
    for name, overrides in data["presets"].items():
        lines.append(f"            Self::{title(name)} => Metrics {{")
        for key, value in (metrics | overrides).items():
            expr = value if key.startswith("duration") else float(value)
            lines.append(f"                {snake(key)}: {expr},")
        lines.append("            },")
    lines.extend(["        }", "    }", "}", "", "pub mod component {"])
    for key, value, _ in component_fields(data):
        name = snake(key)
        if isinstance(value, list):
            lines.append(f"    pub const {name.upper()}: [f32; {len(value)}] = {list(map(float, value))};")
        elif isinstance(value, dict):
            lines.extend([f"    pub const fn {name}(dark: bool) -> f32 {{",
                          f"        if dark {{ {value['dark']} }} else {{ {value['light']} }}", "    }"])
        elif key.endswith("Duration"):
            lines.append(f"    pub const {name.upper()}: u64 = {value};")
        else:
            lines.append(f"    pub const {name.upper()}: f32 = {float(value)};")
    lines.extend(["}", ""])
    for name, channel in custom_channels(data):
        lines.append(f"pub(super) const {snake(name).upper()}: [u8; 256] = [")
        for start in range(0, 256, 16):
            lines.append("    " + ", ".join(map(str, channel[start:start + 16])) + ",")
        lines.append("];")
    for name, value in custom_alphas(data):
        lines.append(f"pub(super) const {snake(name).upper()}: u8 = {value};")
    lines.extend(["", "#[derive(Clone, Copy, Debug, PartialEq)]", "pub struct Palette {"])
    lines.extend(f"    pub {snake(k)}: Rgba," for k in fields)
    lines.extend(["}", "", "impl Palette {", "    pub(super) fn interpolate(self, to: Self, t: f32) -> Self {", "        Self {"])
    for key in fields:
        field = snake(key)
        lines.append(f"            {field}: super::mix(self.{field}, to.{field}, t),")
    lines.extend(["        }", "    }", "}", "", "impl Accent {",
                  "    pub fn palette(self, dark: bool) -> Palette {", "        match (self, dark) {"])
    for mode in ("dark", "light"):
        for key, spec in accents.items():
            lines.append(f"            (Self::{title(key)}, {str(mode == 'dark').lower()}) => Palette {{")
            for name, color in derive_palette(data, mode, spec).items():
                rgba = "".join(f"{round(clamp01(c) * 255):02X}" for c in color)
                lines.append(f"                {snake(name)}: rgba(0x{rgba}),")
            lines.append("            },")
    lines.extend(["        }", "    }", "}", ""])
    return "\n".join(lines)


def main() -> None:
    data = json.loads(TOKENS_PATH.read_text(encoding="utf-8"))
    for path, emit in [(QT_OUT_PATH, emit_qt_header), (QT_COMPONENTS, emit_qt_components), (RUST_OUT_PATH, emit_rust)]:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(emit(data), encoding="utf-8")
        print(f"Generated {path.relative_to(ROOT)}")
    # Cargo only packages files inside the crate directory
    assets = ROOT / "gpui" / "assets" / "fonts"
    assets.mkdir(parents=True, exist_ok=True)
    for name in ("Inter-Regular.ttf", "Inter-Medium.ttf", "JetBrainsMono-Regular.ttf", "Inter-OFL.txt", "JetBrainsMono-OFL.txt"):
        shutil.copyfile(ROOT / "shared" / "fonts" / name, assets / name)
    shutil.copyfile(ROOT / "LICENSE", ROOT / "gpui" / "LICENSE")


if __name__ == "__main__":
    main()
