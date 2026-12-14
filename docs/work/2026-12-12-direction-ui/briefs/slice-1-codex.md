# Slice 1 · Codex: generators, string catalog, lint, captures script, compare script

Read `briefs/slice-1-common.md` first; it applies in full. All paths below are relative to the worktree root.

**Yours only:** `scripts/direction-*`, `scripts/lint-strings.py`, `scripts/sync-strings.py`, `Makefile`,
`Ryft/Direction/Design/Generated/**`, `Ryft/Direction/Resources/Direction.xcstrings`, and the new note
`docs/work/2026-12-12-direction-ui/strings-formats.md`. Three other writers are editing other files in this worktree
right now; don't touch theirs, and **don't run `xcodebuild`** (their builds hold the DerivedData). To typecheck your
generated Swift, use `xcrun -sdk iphonesimulator swiftc -typecheck -D DEBUG -target arm64-apple-ios18.6-simulator <files>`
with any scratch output in `build/scratch/`. Python: standard library only (check whether Pillow is importable; if not,
read and write PNG with `zlib` + `struct`). No network.

## 1. Vectors → Swift (`scripts/direction-icons.py`, `make direction-icons`)

Plan criterion 3 and D-A7. Inputs: `docs/work/2026-12-12-direction-ui/icons.json` (61 icons, 20 × 20 viewBox, stroke
1.6, round cap and join) and `docs/work/2026-12-12-direction-ui/figma/assets/` (see its `index.md`).
Output: Swift under `Ryft/Direction/Design/Generated/`, with the names in `slice-1-interfaces.md` → "Generated vectors":
- `DirectionIcon` (61 cases, rawValue = JSON key, case = lowerCamelCase), `DirectionIconShape`, `DirectionIconView`
  (template: stroked at 1.6 × size / 20 with round cap and join; elements that are filled in the SVG are filled).
- `DirectionWordmark` from `wordmark-ryft.svg` (filled template `Shape`, size 56.08 × 21.08, viewBox kept).
- `DirectionBodyFigure` (front `133-1129.svg`, back `133-1188.svg`): a view of filled paths, each with its own fill
  colour and opacity as in the SVG, viewBox kept. Colours equal to a token in `handover.md` §1 use the token's value; say
  in the report which hex values are not tokens.
- `DirectionGlyph`: the glyphs that are not in `icons.json` and are not charts: Morning briefing sunrise (`116-530`),
  Add food bag (`116-1287`), SpO₂ lungs (`116-1347`), SpO₂ measurement glyph (`116-1426`). Check `index.md` for
  duplicates of the same glyph on other nodes and keep one per distinct drawing. Stroke or fill as in the SVG; template.
  Charts, rings, bars, trends, stages, the status bar and the sleep-dial handles are **not** generated; they stay
  references (they are drawn in code in later slices).
- The parser handles every SVG element and path command these files actually use (including arcs `A`/`a`, converted
  to cubic curves). If a file uses something you can't represent faithfully (mask, filter, gradient, clip path, a
  transform), say so in the report and how you handled it.
- The output is deterministic and idempotent. `make direction-icons` regenerates it. `direction-icons.py --check` exits
  non-zero when the generated files differ from what the inputs produce. Hook the check into `make lint` (a line in the
  existing `lint` recipe, or a new prerequisite of `lint`).
- The generated Swift passes `make style` (SwiftLint and SwiftFormat; look at `.swiftlint.yml` and `.swiftformat` for
  line length and file length before choosing a layout) and typechecks with no warnings.

## 2. String catalog (`scripts/direction-strings.py`, `make direction-strings`)

Plan criterion 5, `owner-prompt.md` → Strings, D-L18. Input `docs/work/2026-12-12-direction-ui/strings.json` (527 keys,
en + de). Output `Ryft/Direction/Resources/Direction.xcstrings` (table `Direction`, source language `en`, every key with
`extractionState: "manual"`, `en` and `de` with `state: "translated"`). Keys are the Figma variable names, unchanged.
- **Format strings.** Every entry whose text contains a sample value (a number, a time, a date, a duration, a
  percentage, a count) becomes a format string with positional, typed placeholders. Decide per entry and keep the
  decision as data in `scripts/direction-strings-formats.json` (key → en and de format, argument list with types and
  what each argument is). Rules:
  - A count that decides the grammar (`18 foods`, `2 activities`) is `%lld` with **plural variations** (`one`, `other`)
    in both languages.
  - A value that must be formatted for the locale (thousands and decimal separators, `1,845` / `1.845`, `7.4` / `7,4`)
    is `%@`, fed later from a formatter. Units stay literal in the format.
  - Times, dates and durations are `%@`, fed from formatters.
  - Text that only looks numeric but is a name (`RYFT 1.0`, `1. What RYFT processes`) stays literal.
  - No sentence is built from fragments: one key stays one string.
  Write `docs/work/2026-12-12-direction-ui/strings-formats.md`: how many keys became formats and how many have plurals,
  and the list of keys whose decision was not obvious.
- **German review (D-L18).** Apply from `docs/work/2026-12-12-direction-ui/strings-review.md` exactly the corrections
  that keep the German string the same length or make it shorter (the brief counts 11; trust the file and report the
  real count). Leave the ones that lengthen a string for later slices. `strings.json` itself is not changed. Report each
  applied correction as key, old, new.
- `make direction-strings` regenerates; `direction-strings.py --check` fails when the catalog is stale. Hook the check
  into `make lint`. Deterministic key order and JSON formatting, matching how the repo's other `.xcstrings` are written
  (2-space indent, `" : "` separators as Xcode writes them; look at `Ryft/Resources/Localizable.xcstrings`).
- `scripts/lint-strings.py`: add the new catalog to `CATALOGS` so it is held to the same rules (source `en`, `en`/`de`
  only, German complete, plurals have `one`/`other`, nothing stale).
- `scripts/sync-strings.py`: an entry in table `Localizable` whose source lies under `Ryft/Direction/` is an error
  (`Direction string without table: "Direction"`), with or without `--check` (`entry.md` §4.2).
- `make lint` must pass with all of this.

## 3. Captures (`scripts/direction-shots.sh`, `make direction-shots`)

Model it on `scripts/ui-shots.sh` and its `ui-shots` target: a throwaway simulator (iPhone 17 Pro or the newest Pro
type installed with a 393 × 852 pt screen; check with `xcrun simctl list devicetypes`), its language set per run, the
Unit test plan with `-only-testing:RyftTests/DirectionScreenshotTests`, `-parallel-testing-enabled NO`,
`-derivedDataPath $(DERIVED)`, env `TEST_RUNNER_RYFT_DIRECTION_SHOTS=1` and `TEST_RUNNER_RYFT_SHOT_LANG=<en|de>`, one
run for `en` and one for `de`, then export the PNG attachments to `build/direction-shots/` with the existing
`scripts/export-ui-shots.sh` (read it; don't change it). `check-derived-data.py` must stay green. The test file itself
(`RyftTests/Direction/DirectionScreenshotTests.swift`) is the test-engineer's; it names its attachments
`<screen>-<lang>-<default|ax3>`. Don't run the target now (the test doesn't exist yet); the lead will ask you later.

## 4. Compare (`scripts/direction-compare.py`)

Plan criterion 9 and D-L5. Usage: `direction-compare.py CAPTURE REFERENCE --out DIR` and
`direction-compare.py --specimen CAPTURE --out DIR`, plus `--self-test`.
- CAPTURE is a 3x PNG of a 393 × 852 pt screen. REFERENCE is a Figma 1x PNG of 409 × 868 px with an 8 pt border.
- Crop the reference's 8 pt border. Downsample the capture to 1x (average 3 × 3 blocks).
- Leave out the status bar band and the home indicator band; constants with flags, documented in the script.
- **Colour**: exact match on sampled flat fills only, meaning pixels whose neighbourhood in the reference is uniform. Not
  on antialiased edges or text.
- **Geometry**: detect element edges in both images (for example the bounding boxes of connected regions that differ
  from the ground colour), pair them, and report every pair whose position or size differs by more than 1 pt.
- Write a side-by-side PNG and a difference PNG to `--out`, and a short text report; exit non-zero when anything fails.
- `--specimen`: the specimen starts with a strip of the ten colour tokens (`slice-1-interfaces.md`: 30 × 30 pt squares, 4
  pt apart, the first at x = 22 pt, the first element under the safe area, on `cloud`). Find the strip and check each
  square's centre colour exactly against the token hex in `DirectionColorToken` order: cloud F2F2F4, pure FFFFFF,
  carbon 151515, volt D1FA38, recovery 24A567, sleep 7862E9, strain FF6334, muted 6C6C73, hairline E4E4E8, inactive
  C9C9CF.
- `--self-test` runs `unittest` cases on synthetic images: a shifted box is caught at > 1 pt and passes at ≤ 1 pt, a
  wrong flat colour is caught, antialiased edges are ignored, the bands are excluded, the specimen strip is found.
- Run the self-test and show its last line.

## 5. Finish
- Run `make lint` and `make style` yourself; both must pass. A failure that comes from a file that isn't yours: report
  it with its log line; don't fix it.
- Read your own diff against the review classes in `slice-1-common.md`.
- Report as `slice-1-common.md` asks, plus: the generated file list with line counts, the number of format keys and
  plural keys, the applied German corrections, and the self-test's last line.
