# Slice 3 · Codex task 1: Inter as the variable font (D-A9)

Read `briefs/slice-3-common.md` first (it points you to `slice-2-common.md`). Then this.

## Why
Slice 2 accepted 7 text runs that are 2–4 pt narrower than Figma (`compare.md` → "Text widths and optical size").
The cause is optical size. Figma sets Inter 4 as the variable font, whose `opsz` axis follows the font size (clamped to
14–32). The bundle has only the static 18 pt and 28 pt cuts, so text below 18 pt runs narrow. The head architect
measured it with HarfBuzz, Medium: "Strain yesterday" at 13 pt is 101.01 pt with the variable font and 99.30 with the
18 pt cut; "Recovery is ready" at 15 pt is 127.84 against 126.09.

## Do
1. **Copy byte for byte** (`cp -p`, then `cmp` each):
   - `/Users/tim.krebs/Development/Projects/ryft/docs/work/2026-12-12-direction-program/fonts/Inter[opsz,wght].ttf`
     → `Ryft/Direction/Resources/Fonts/DirectionInterVariable.ttf`
   - `…/fonts/Inter-OFL.txt` → `Ryft/Direction/Resources/Fonts/Inter-OFL.txt`
   Report the two `cmp` exit codes and the file sizes.
2. **Register at runtime**, Debug and prototype only: one file under `Ryft/Direction/Design/` (for example
   `DirectionInterVariable.swift`) finds the file with `Bundle.main.url(forResource: "DirectionInterVariable",
   withExtension: "ttf")` and calls `CTFontManagerRegisterFontsForURL(url, .process, &error)` once (a `static let`, so
   it runs once per process; "already registered" counts as success). No `Info.plist` change, no `UIAppFonts` entry.
3. **Look the font up by its URL, not by family name.** The variable font's family is "Inter", and the bundled static
   cuts (`Inter18pt-*`, `Inter28pt-*`, listed in `UIAppFonts`) may answer the same family or PostScript name. Take the
   descriptor from `CTFontManagerCreateFontDescriptorsFromURL(url)` and build every font from that descriptor.
4. **Each style** (in `DirectionTextStyle`): when the typeface is `.inter` and the variable font registered, build the
   font from the descriptor with the variation axes `wght` (the style's weight: 400 / 500 / 600 / 700 as the style
   says) and `opsz` = the point size after Dynamic Type, clamped to 14…32. Use the axis identifiers (`wght` =
   0x77676874, `opsz` = 0x6F70737A) in `kCTFontVariationAttribute`. Return a SwiftUI `Font` (`Font(ctFont)`) and a
   `UIFont` for `uiFont(…)`. Cache per (weight, scaled size).
   - Dynamic Type: the size is the scaled size (`scaledSize(for:)`), so `opsz` follows it. Check that the existing
     `font(_:)` path (with `relativeTo:`) can't leave `opsz` at the unscaled size; if it can, route `.inter` through the
     scaled-size path.
   - If registration fails (file not in the bundle), fall back to today's 18 pt static cuts, unchanged.
   - Tracking and fixed line heights stay as they are (D-L22).
5. **Isolation (T4, `DirectionIsolationTests`)**: add `CoreText` to the allowed imports and the CoreText calls you use
   to the allowlist, and nothing else. Keep the allowlist tight. If `Bundle.main.url` trips a scan, allow it by name in
   that file only.
6. **Tests** in `RyftTests/Direction/DirectionTypeTests.swift` (or a new `DirectionInterVariableTests.swift`):
   - the variable font registers, and the `.inter` font of a 13 pt Medium style carries `opsz` 14 and `wght` 500, a
     15 pt style `opsz` 15, a 34 pt style `opsz` 32 (read back from `CTFontCopyVariation`);
   - the font's URL attribute is the bundle's `DirectionInterVariable.ttf` (not a static cut);
   - widths with Core Text glyph advances, Medium, tracking 0: "Recovery is ready" at 15 pt is 127.84 ± 0.3 pt, and
     "Strain yesterday" at 13 pt is wider than 100.5 pt (the static 18 pt cut gives 99.30). Note: at 13 pt the axis is
     clamped to 14, so 101.01 may not be reached exactly; report the value you expect.
   - the fallback: with no URL, the style still returns a font.
7. **Docs**: add **D-A9** to `decisions.md` under "Head architect" (the cause, the fix, the fallback, and that the static
   cuts stay for the fallback and the app), and update `slice-1-interfaces.md` if it describes the Inter faces.

Don't re-capture anything; the lead does. Don't touch other files.
