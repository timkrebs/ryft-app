# Slice 2 · Codex task 3: instruments

Read `briefs/slice-2-common.md` first; its rules, traps, review classes and gate apply. Tasks 1 and 2 built the controls,
the surfaces, `DirectionComponentCatalog` and the capture and compare pipeline.

## Components (7 of the 56), under `Ryft/Direction/Components/Instruments/`

Drawn with `Canvas`, `Shape`s or Swift Charts, from the sample values in their reads. Every instrument takes its values
as parameters (fixtures in the preview). The phone computes no score: an instrument only draws what it is given.

| Slug | Swift name | Notes |
|---|---|---|
| ruler | `DirectionRulerGauge` | Track, an optional band (usual, optimal or estimate range), and a needle or a fill. |
| score-ring | `DirectionScoreRing` | Ring with the score in its centre (Score style). VoiceOver: label and value. |
| dial | `DirectionLoadDial` | Sweeps 240° with an optimal band. VoiceOver: label and value. |
| sleep-dial | `DirectionSleepDial` | 24-hour ring, bedtime and wake handles, the duration in the centre. **Both handles can be dragged**; this is state only (bindings for bedtime and wake, in minutes since midnight, snapped as the read implies or to 5 min). The duration follows. Each handle is an adjustable VoiceOver element (increment/decrement by 5 min) with its time as its value. The Figma PNG has 4 px on the right and 2 px on top for the handle shadows: the catalog case keeps the 250 × 250 node, and the compare handles the extra margin. |
| trend | `DirectionTrend` | Swift Charts or a `Shape`, as the read draws it. |
| bars | `DirectionBars` | Inactive bars `#C9C9CF` (the token). |
| week-day | `DirectionWeekDay` | |

Then fill these cases in `DirectionComponentCatalog`.

## Tests (`RyftTests/Direction/`)
- Sleep dial: the pure angle ↔ minutes mapping (including the wrap at midnight), the snap, the duration across midnight,
  and the accessibility increment/decrement. No wall clock: fixed minutes only.
- Dial: the 240° sweep maps the minimum and maximum to its two ends; values outside are clamped.
- Score ring: the arc fraction is clamped to 0…1.
- Every instrument has a non-empty accessibility label (a hosted or inspection test, not a source scan).

## Strings the export lacks (lead's decision D-L29)
Tasks 1 and 2 used stand-in keys where the owner's `strings.json` has no key: "Carbs" for Protein, "Deep" for REM,
"Not now" for Close, and more (Back, Close, Share, Calendar, Info, Settings, "Step n of 6", and others). For copy and
VoiceOver that is wrong (review class 10). Fix it:
- Add `scripts/direction-strings-extra.json`, in the same shape as `strings.json` (key → en, de), for prototype-only keys:
  the accessibility labels and the sample labels that Figma draws but doesn't bind (Protein, REM, …). Take the English
  from the Figma reads where it is drawn. German per the handover §3 glossary, "du" form.
- `scripts/direction-strings.py` merges it after `strings.json`. A key in both files is an error. Regenerate
  `Direction.xcstrings` with `make direction-strings` (or the script directly) and keep it idempotent.
- Replace every stand-in in tasks 1 and 2 with the right key. List each key added, with en and de, in your report.
- Update every test that pins the key count (527) and say what the new count is (trap 7).

## Captures and compare
If `build/scratch/shots-en.xcresult` is newer than task 2's report, run `scripts/direction-component-compare.sh` on it
first, fix task 2's components until they match, and add task 2's lines to the `## Slice 2 · Components` table in
`compare.md`, as task 2 did for task 1. Then build this task's components.

At the end, rewrite `build/scratch/direction-shots.xctestrun` from your new `build-for-testing`.

Return the report of `slice-2-common.md`, plus the compare summary for task 2's slugs.
