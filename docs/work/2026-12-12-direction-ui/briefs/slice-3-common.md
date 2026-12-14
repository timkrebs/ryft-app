# Slice 3 · rules for every Codex task (read first)

Read `briefs/slice-2-common.md` in full: its Read list, Hard rules, Every component, Traps, Review classes, Gate and
Report apply unchanged to slice 3, with these changes:

- **Screens**, not only components. Screens live in `Ryft/Direction/Screens/<Tab>/`, fixtures in
  `Ryft/Direction/Mock/`. Every value of a screen comes from its frame read: `figma/frames/<node>.tsx` and `.md`, and the
  frame screenshot `figma/frames/<node>.png` (1x, 409 × 868 with an 8 pt border). Never eyeball a value.
- **Reuse slice 2's components** (`Ryft/Direction/Components/**`, `figma/components.md` maps them). Don't fork a
  component; give it a parameter if a frame needs a variant the component lacks.
- **Every number on a screen is a fixture value** from the frame, in `Ryft/Direction/Mock/`. Nothing is computed. Doubles
  through `served(digits:)` / `servedPrecision(_:)`, integers through `formatted()`, dates and times through formatters.
- **Strings**: the `Direction` table only. A string the frame draws that has no key goes into
  `scripts/direction-strings-extra.json` (D-L29) with English and German, then `python3 scripts/direction-strings.py`
  regenerates the catalog. Never edit `Direction.xcstrings` or `strings.json` by hand. List every new key in your report.
- **Navigation only from a read tap target** (plan.md → Rules). A control whose target is not drawn or not in this slice
  is inert: it has its look and its 44 pt hit area, does nothing, and is listed in your report.
- **Tests you add** go in `RyftTests/Direction/`. You can't run the simulator; list each new test's identifier. The lead
  runs them.
- **No attribution lines**, no git writes, `build/scratch/` for scratch, `-derivedDataPath build/DerivedData` on every
  `xcodebuild`.
- **Gate step 3** builds the Unit plan for testing, as in slice 2; also run
  `xcodebuild build -scheme Ryft -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES CODE_SIGNING_ALLOWED=NO 2>&1 | tail -3`
  (the device build; the head architect installs from it).

Keep your report under 400 words, in the shape of `slice-2-common.md` → Report.
