# Slice 2 · Codex task 1: controls, and the component capture pipeline

Read `briefs/slice-2-common.md` first; its rules, traps, review classes and gate apply to everything below.

## Part A · Components (38 of the 56)

Build these from `figma/components/<slug>.tsx` / `.md`, under `Ryft/Direction/Components/Controls/`:

| Slug | Variants | Swift name | Notes |
|---|---|---|---|
| tab-bar | 4 · Active = Today, Train, Fuel, Health | `DirectionTabBar` | Glass pill (`DirectionEffect.glass`, D-L7/D-L21: a blurred copy of the content behind it, no system material) with four items, plus the Volt Quick Add button (56). Takes the active tab as a binding and a Quick Add action. Each item has a 44 pt hit area and a VoiceOver label with the selected trait. The active fill comes from the read (D-L21 waits for it: `#E9E9ED`?). Add it as a token. |
| circle-button | 8 · Icon = Back, Close, More, Plus, Share, Calendar, Info, Settings | `DirectionCircleButton` | Glass, 40 pt visual, 44 pt hit area, VoiceOver label per icon. |
| progress | 6 · Step = 1…6 | `DirectionOnboardingProgress` | Six ticks; VoiceOver "step n of 6" from an existing key if one exists. |
| toggle | 2 · State = On, Off | `DirectionToggleStyle` | The **system `Toggle`**, styled with a `ToggleStyle` drawn to the read. The thumb's movement respects Reduce Motion. |
| select-row | 8 · Kind = Radio, Check × Selected = No, Yes × Lines = 1, 2 | `DirectionSelectRow` | Selected = Carbon edge 1.5 pt plus a filled mark. All 8 variants. The whole row is the button; VoiceOver gets the selected trait. |
| chip | 3 · State = Default, Active, Dot | `DirectionFilterChip` | 32 high; 44 pt hit area. |
| button-primary | | `DirectionPrimaryButton` | Volt, Carbon label, 56. |
| button-secondary | | `DirectionSecondaryButton` | White, hairline edge, 56. |
| button-dark | | `DirectionDarkButton` | The Sign in with Apple **replica** (D-L9): drawn as the read shows (no Apple logo), inert apart from its action closure. Never `AuthenticationServices`. |
| button-quiet | | `DirectionQuietButton` | Text only, 44. |
| input-field | | `DirectionLabeledField` | Label above value. A real `TextField` bound to a string; no keyboard is raised in previews or tests. |
| segmented | | `DirectionSegmentedSwitch` | Selection as a binding; the active segment uses `DirectionShadow.segmentedActive`. The segment change animates only without Reduce Motion. |
| sheet-header | | `DirectionSheetHeader` | Grabber, title, close (circle button, 44 pt hit area). |

That is 4 + 8 + 6 + 2 + 8 + 3 + 1 + 1 + 1 + 1 + 1 + 1 + 1 = 38 components.

## Part B · The component capture pipeline (used by all three tasks)

Captures of components must be compared with Figma's component screenshots (`figma/components/<slug>.png`, 1x, one per
set or master; batch 6 is reading 19 of them right now, the other 12 come tomorrow). Build:

1. **A catalog** `Ryft/Direction/Components/Gallery/DirectionComponentCatalog.swift`:
   - `enum DirectionComponentSpecimen: String, CaseIterable` with one case per slug of `figma/components.md` (all 31,
     including those that tasks 2 and 3 will build; until then their case renders an empty frame of the right size).
   - For each case: its Figma node, its Figma size (from `components.md`), its variant count (sums to 56), and a view
     that lays out the set's variants **at their Figma positions inside the set**, on the ground Figma renders behind
     them (look at the PNG where it exists; otherwise the read's set background).
   - Tasks 2 and 3 fill in their cases; make that a one-line change per case.
2. **Captures**: extend `RyftTests/Direction/DirectionScreenshotTests.swift` so that, with `RYFT_DIRECTION_SHOTS=1`,
   it also captures every catalog case at its own size at the host's 3x, as attachments named `component-<slug>`, in
   English, default Dynamic Type, Inter (the typeface switch). Keep the specimen captures as they are. Sets wider than
   the screen (select-row is 3096 pt) must still render whole and unscaled.
3. **Compare**: `scripts/direction-compare.py --component <capture.png> <figma.png> --out <dir>`:
   - no status-bar or home-indicator band;
   - it crops Figma's border, if the PNG has one (measure it from the PNG size against the node size), and downsamples
     the 3x capture to 1x;
   - otherwise the D-L5 rules: exact colour on sampled flat fills, geometry within 1 pt from detected element edges, a
     side-by-side and a difference image;
   - a last line `PASS` or `FAIL: <count> differences`, and one line per difference.
   - Add a case to its `--self-test`.
4. **Running it here** (D-L27: the lead runs the simulator step by hand, because your sandbox can't reach CoreSimulator):
   - After your gate's `build-for-testing`, write `build/scratch/direction-shots.xctestrun`: a copy of the built
     `.xctestrun` with `RYFT_DIRECTION_SHOTS=1` and `RYFT_SHOT_LANG=en` in the test target's environment, and the test
     language and region set to English (US). Say its path in your report.
   - Write `scripts/direction-component-compare.sh <xcresult>`: it exports the `component-*` attachments with
     `scripts/export-ui-shots.sh` to `build/direction-shots/components/`, runs the compare for every slug that has a Figma
     PNG, writes `build/direction-shots/components/summary.txt` (one line per slug: PASS/FAIL/no reference) and prints it.
     You will run it in task 2 or later on the lead's xcresult.

## Part C · Tests (`RyftTests/Direction/`)
- `DirectionComponentCatalogTests`: 31 cases, variant counts sum to 56, every case's size equals `components.md`.
- Tab bar: four items plus Quick Add, one selected at a time.
- Select row: exactly 8 variants.
- Circle button and every other control drawn under 44 pt: the hit area is at least 44 × 44 pt (a hosted layout test,
  not a string scan).
- The toggle style is applied to a system `Toggle`.
- Every file in `Ryft/Direction/Components/` has a `#Preview` (a source scan, like the existing scan tests).

Return the report of `slice-2-common.md`.
