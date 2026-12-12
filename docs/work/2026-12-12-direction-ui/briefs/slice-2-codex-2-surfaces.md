# Slice 2 · Codex task 2: surfaces and rows

Read `briefs/slice-2-common.md` first; its rules, traps, review classes and gate apply. Task 1 built the controls,
`DirectionComponentCatalog` and the capture and compare pipeline (`Ryft/Direction/Components/`, `scripts/direction-*`).
Reuse its components (circle button, chip, quiet button, …) wherever a read nests them. Don't restyle task 1's files
unless a component here needs a parameter added; say so in the report.

## Components (11 of the 56), under `Ryft/Direction/Components/Surfaces/`

| Slug | Swift name | Notes |
|---|---|---|
| card | `DirectionCard` | Flat white, radius 24, no shadow or stroke; a container with content. |
| banner | `DirectionBannerRow` | Radius 20. |
| list-row | `DirectionSettingsRow` | Icon tile, label, value, then a chevron or a toggle (task 1's `DirectionToggleStyle` on a system `Toggle`). 52 minimum. |
| list-row-two-lines | `DirectionSettingsRow` (two-line form) | 60 minimum. |
| metric-tile | `DirectionMetricTile` | Icon, label, value, unit, delta. **D-L6:** the delta is Carbon text with a 6 pt state dot in front, not the muted text the read draws; `compare.md` records it. |
| stage-row | `DirectionStageRow` | |
| macro-row | `DirectionMacroRow` | |
| notification | `DirectionNotificationPreview` | Preview only (a sample notification), `DirectionEffect.notificationFloat`. |
| empty-state | `DirectionEmptyState` | Icon circle, title, one or two lines, optional action pill (40). |
| announcement-card | `DirectionAnnouncementCard` | 130 minimum. Volt icon tile, "New" label, title, two lines, a text link with a chevron, a close button (28 pt visual, 44 pt hit area). The whole card is one button that opens the target; close is a separate button. |
| feature-row | `DirectionFeatureRow` | 76 minimum. Icon circle, title, one or two lines; the text block is centred vertically. |

Then fill these cases in `DirectionComponentCatalog` (variants at their Figma positions, on Figma's ground).

## Tests (`RyftTests/Direction/`)
- Metric tile: the delta is drawn with a state dot and Carbon text (no coloured small text), for each state.
- Announcement card: the close button has a 44 × 44 pt hit area and its own VoiceOver label; the card is one element
  with the title as its label.
- List row: the chevron form and the toggle form both build; the toggle form uses a system `Toggle`.
- Update the catalog tests if a count changes.

## Captures and compare
The lead will have run the captures for task 1 before this task starts. If `build/scratch/shots-en.xcresult` exists,
run `scripts/direction-component-compare.sh build/scratch/shots-en.xcresult` first, read
`build/direction-shots/components/summary.txt` and each failing side-by-side, and **fix task 1's components** until they
match (within 1 pt, exact colour). Then build this task's components. Write one line per variant of task 1's components
into `docs/work/2026-12-12-direction-ui/compare.md` under a new `## Slice 2 · Components` table
(`| Component | Variant | Node | Result |`): `matches`, or the remaining difference with its reason (D-L6, D-L7 glass,
renderer antialiasing, …). If a capture can't be compared yet, say why.

At the end, rewrite `build/scratch/direction-shots.xctestrun` from your new `build-for-testing`, as task 1 did.

Return the report of `slice-2-common.md`, plus the compare summary for task 1's slugs.
