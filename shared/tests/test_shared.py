"""Check the checked-in Qt and GPUI assets without building either backend."""

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "shared"))

import gen_icons as icons
import gen_tokens as tokens


class SharedTests(unittest.TestCase):
    def setUp(self):
        self.data = json.loads(tokens.TOKENS_PATH.read_text(encoding="utf-8"))
        self.qt = tokens.QT_OUT_PATH.read_text(encoding="utf-8")
        self.rust = tokens.RUST_OUT_PATH.read_text(encoding="utf-8")

    def test_generated_sources(self):
        self.assertEqual(self.qt, tokens.emit_qt_header(self.data))
        self.assertEqual(self.rust, tokens.emit_rust(self.data))
        self.assertEqual(tokens.QT_COMPONENTS.read_text(encoding="utf-8"), tokens.emit_qt_components(self.data))

    def test_palette_channels(self):
        fields = re.findall(r"std::uint32_t (\w+);", self.qt)
        for mode, dark in [("Dark", "true"), ("Light", "false")]:
            table = self.qt.split(f"k{mode}Accents", 1)[1].split("}};", 1)[0]
            for name, spec in self.data["accents"].items():
                with self.subTest(mode=mode, accent=name):
                    block = table.split(f'"{name}",', 1)[1].split("}", 1)[0]
                    argb = re.findall(r"0x([0-9A-F]{8})u", block)
                    qt = {tokens.snake(k): v[2:] + v[:2] for k, v in zip(fields, argb, strict=True)}
                    case = self.rust.split(f"(Self::{tokens.title(name)}, {dark}) => Palette {{", 1)[1].split("}", 1)[0]
                    rust = dict(re.findall(r"(\w+): rgba\(0x([0-9A-F]{8})\)", case))
                    self.assertEqual(qt, rust)
                    self.assertEqual(qt["accent"], spec["primary"][1:].upper() + "FF")
                    self.assertEqual(qt["canvas"], self.data["modes"][mode.lower()]["canvas"][1:].upper() + "FF")

    def test_component_size_order(self):
        for name, definition in self.data["components"].items():
            if "sizes" not in definition:
                continue
            with self.subTest(component=name):
                qml = "Input" if name == "field" else tokens.title(name)
                source = (ROOT / "qt" / "src" / "Natiru" / "Components" / f"{qml}.qml").read_text(encoding="utf-8")
                sizes = source.split("enum Size {", 1)[1].split("}", 1)[0]
                self.assertEqual(re.findall(r"\w+", sizes.lower()), definition["sizes"])

    def test_glyphs_and_licenses(self):
        entries = icons.icon_entries(json.loads(icons.INFO_PATH.read_text(encoding="utf-8")))
        qt = icons.QT_OUT_PATH.read_text(encoding="utf-8")
        rust = icons.RUST_OUT_PATH.read_text(encoding="utf-8")
        self.assertEqual(qt, icons.emit_qt_header(entries))
        self.assertEqual(rust, icons.emit_rust(entries))
        self.assertEqual(re.findall(r"(\w+) = 0x([0-9A-F]+),", qt),
                         re.findall(r"const (\w+): Self = Self\('\\u\{([0-9A-F]+)\}'\)", rust))
        assets = ROOT / "gpui" / "assets"
        for source in [*sorted((ROOT / "shared" / "fonts").glob("*.ttf")),
                       *sorted((ROOT / "shared" / "fonts").glob("*-OFL.txt")),
                       icons.INFO_PATH.parent / "lucide.ttf", icons.INFO_PATH.parent / "LICENSE"]:
            with self.subTest(asset=source.name):
                self.assertTrue((assets / source.parent.name / source.name).read_bytes() == source.read_bytes())
        self.assertEqual((ROOT / "gpui" / "LICENSE").read_bytes(), (ROOT / "LICENSE").read_bytes())


if __name__ == "__main__":
    unittest.main()
