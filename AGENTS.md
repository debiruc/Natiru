# AGENTS.md

Guidance for AI agents working in the `Natiru` repository — a cross-native-framework UI library targeting Qt Quick (C++17+ / QML) and GPUI (Rust) with unified visual tokens and separate idiomatic native backends.

## 1. Architecture & Layout

```text
shared/
  tokens.json                   Single source of truth for Dark/Light palette seeds, accents, type scale, spacing, radii, and motion
  gen_tokens.py                 Deterministic sRGB token generator emitting exact RGBA tables per backend
  gen_icons.py                  Lucide codepoint generator emitting strongly typed icon enums per backend
  fonts/                        Lightweight Latin-only fonts (Inter Regular/Medium, JetBrains Mono Regular)
  icons/lucide/                 Optional upstream lucide-static icon font (lucide.ttf, info.json, LICENSE)
  tests/                        Cross-backend token and resource checks
qt/
  CMakeLists.txt                Qt project entry point
  src/Natiru/
    Core/                       QML URI: Natiru.Core (C++ Theme singleton, Dark/Light/System modes) -> CMake target Natiru::Core
    Components/                 QML URI: Natiru.Components (reusable UI controls) -> CMake target Natiru::Components
    Icons/                      QML URI: Natiru.Icons (optional Lucide icon-font singleton) -> CMake target Natiru::Icons
    CMakeLists.txt              QML URI: Natiru (umbrella module re-importing Core + Components) -> CMake target Natiru::UI
  gallery/                      Minimal standalone showcase app verifying consumer integration and live styling
  tests/consumer/               External FetchContent project for the Qt source archive
gpui/
  Cargo.toml                    Rust package entry point
  tests/dpi.rs                  Windows rendering checks across display scales
tools/
  build.bat                     MSVC + Qt environment build wrapper
```

### Core Boundaries
- **Separate Idiomatic Backends, Shared Data Only:** Never bridge widgets across C++/Rust FFI. Share only neutral data and static assets under `shared/`.
- **Zero Bundled Business SVGs:** Core UI modules must not bundle application icon packs. Keep any built-in control micro-glyphs inline and accept icons from callers via decoupled interfaces (or an optional external icon-font package).
- **Lightweight Fonts:** Keep bundled fonts to Latin subsets only (`NATIRU_EMBED_FONTS` option). Desktop CJK falls back to OS fonts; WASM previews handle CJK fonts inside their own host shell.
- **Deterministic Palette Math:** Derive semantic colors exclusively inside `shared/gen_tokens.py` using explicit sRGB operations so Qt and future GPUI backends produce bit-for-bit identical RGBA values. Never hand-edit `GeneratedTokens.h`.

## 2. Qt Quick Module & IDE (`qmlls`) Contracts

- **All QML Lives in `qt_add_qml_module`:** Never list `.qml` files inside `.qrc` or `qt_add_resources`.
- **Declarative C++ Registration Only:** Expose C++ types and singletons with `QML_ELEMENT` / `QML_NAMED_ELEMENT` / `QML_SINGLETON` (via `Qt6::QmlIntegration`), never runtime `qmlRegisterType` or `qmlRegisterSingletonInstance`, so `qmlls` and `qmllint` see every property, signal, and enum.
- **Directory Mirrors URI:** Place QML module `A.B` under `qt/src/A/B/` and connect inter-module imports with `IMPORTS TARGET <cmake-target>` (Qt 6.8 `QTP0005`).
- **One-Line Consumer Linking:** Every static QML module exposes an `INTERFACE` alias (`Natiru::Core`, `Natiru::Components`, `Natiru::UI`) bundling both the backing library and its `<target>plugin` so consumers never hit missing-module link errors.
- **Strong Typing for Autocomplete:** Prefer QML `enum` / `Q_ENUM` over magic strings for component variants and sizes, include `pragma ComponentBehavior: Bound`, and mark internal helper QML files with `QT_QML_INTERNAL_TYPE TRUE`.
- **Scoped Style Imports:** Only import `QtQuick.Controls.Basic` inside component files that customize control internals (`background`, `contentItem`, `indicator`, `handle`).
- **No Hardcoded Tokens:** Read colors, font families/sizes, spacing, radii, `Theme.hairlineWidth`, and motion durations from `Theme`.

## 3. Code Style & Commenting Rules

### Commenting Rules
- **NO Narration or Process Comments:** Never use code comments to narrate your steps, development history, or what you changed (e.g., no `// Added check for...`, `// Step 1: ...`, `// Here we handle...`, `// Keep existing behavior`). Put all explanations of your changes in the chat response, never in the source code.
- **Seamless Edits:** When editing files, match the surrounding spacing and paragraph rhythm. Do not insert extra blank lines or divider comments (e.g., `// --- Section ---`) to isolate your edits.
- **Maintainer Perspective:** Write comments as the codebase author, not an external assistant explaining syntax to a reader (avoid "we" or "you").
- **Comment Only the Unobvious "Why":** Only document workarounds, invariants, cross-file contracts, or non-obvious gotchas. Skip anything the code already expresses.
- **Formatting:**
  - Language: English only. Batch (`.bat`) files must stay strict ASCII-only so `cmd.exe` byte-parsing never breaks.
  - Wrapping: Single `//` line if <= 150 columns; `/* ... */` block if > 150 columns so `clang-format` reflows it with `*` gutters. Do not stack consecutive single-line `//` comments.
  - Punctuation: No trailing period at the end of a comment line (internal periods between sentences stay).

## 4. Workflow & Commands

1. **Minimal Implementation:** Make the smallest change that satisfies the request. Avoid speculative abstractions or premature components.
2. **Regenerate Tokens After Editing `shared/tokens.json`:**
   ```powershell
   python shared/gen_tokens.py
   ```
3. **Configure & Build (Qt 6.8+ / MSVC / Ninja):**
   ```powershell
   cmake -S qt -B qt/build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DCMAKE_PREFIX_PATH=<path-to-Qt6>
   ./tools/build.bat
   ```
4. **Verify QML Static Checks & Non-Intrusive Runtime:** Confirm the build succeeds and `all_qmllint` reports zero warnings. For automated startup or visual checks, run `natiru_gallery` with `QT_QPA_PLATFORM=offscreen` and `--screenshot <path>` (or `--no-activate` when a visible window is required) so verification never steals foreground focus or interrupts fullscreen apps.
