#!/usr/bin/env python3
"""Generate deterministic Dark and Light theme token tables from shared/tokens.json."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS_PATH = ROOT / "shared" / "tokens.json"
QT_OUT_PATH = ROOT / "qt" / "src" / "Natiru" / "Core" / "GeneratedTokens.h"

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
    accent_text = parse_hex(accent_spec["liftedText"]) if is_dark else mix(accent, black, 0.16)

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
        "accentHover": mix(accent, white if is_dark else black, 0.08),
        "accentPressed": mix(accent, black, 0.16),
        "accentText": accent_text,
        "accentSoft": with_alpha(accent, 0.14 if is_dark else 0.12),
        "accentBorder": with_alpha(accent, 0.42 if is_dark else 0.36),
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


def main() -> None:
    data = json.loads(TOKENS_PATH.read_text(encoding="utf-8"))
    QT_OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    QT_OUT_PATH.write_text(emit_qt_header(data), encoding="utf-8")
    print(f"Generated {QT_OUT_PATH.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
