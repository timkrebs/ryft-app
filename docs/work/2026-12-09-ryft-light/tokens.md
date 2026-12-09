# Ryft light system · colour and spacing tokens

Source: Figma file `MAChpyOXAIV6loMbRtzZx4`, page "Design System", variable collection **Ryft**, one mode **Light**,
read on 2026-12-09 (`figma/variables.md`, calls 6 and 9 in `figma/calls.md`). ADR 0031 holds the rules.
PR 2 adds the Swift names in the last column. No value in this table is eyeballed.

## Colours (all 16 variables)

| Figma variable | Hex | `Theme.swift` name (PR 2) | Use |
| --- | --- | --- | --- |
| `base/paper` | `#FFFFFF` | `Theme.Ryft.paper` | The ground of every screen, top-level cards, content on the active tab and on `ink` fills |
| `base/panel` | `#F0F5EF` | `Theme.Ryft.panel` | Nested cards (no line), table bands, chip fill, switch-off track |
| `base/line` | `#CDD7CD` | `Theme.Ryft.line` | Every 1 pt line: card edges, row rules, the nav bar's top line. Decorative only (see contrast) |
| `base/ink` | `#101611` | `Theme.Ryft.ink` | Text, numbers, icons, the active tab's fill, primary button fill, selected chip, switch-on, control outlines |
| `base/muted` | `#505B52` | `Theme.Ryft.muted` | Secondary text, labels, units, timestamps, inactive tab content |
| `base/forest` | `#154E42` | `Theme.Ryft.forest` | Text on the Recovery tint; text links |
| `topic/recovery/primary` | `#5CC68B` | `Theme.Ryft.recoveryPrimary` | Recovery data marks; muscle state "recovered" |
| `topic/recovery/tint` | `#BDF2C5` | `Theme.Ryft.recoveryTint` | Recovery score tile, highlight card, topic pill |
| `topic/sleep/primary` | `#B0CDF0` | `Theme.Ryft.sleepPrimary` | Sleep data marks |
| `topic/sleep/tint` | `#C6E4FF` | `Theme.Ryft.sleepTint` | Sleep score tile, highlight card, topic pill |
| `topic/strain/primary` | `#EDAC65` | `Theme.Ryft.strainPrimary` | Strain data marks; muscle state "fatigued" |
| `topic/strain/tint` | `#FFDDB0` | `Theme.Ryft.strainTint` | Strain score tile, highlight card, topic pill |
| `topic/workouts/primary` | `#B99BEA` | `Theme.Ryft.workoutsPrimary` | Workout data marks; muscle state "recovering" |
| `topic/workouts/tint` | `#E5D5FF` | `Theme.Ryft.workoutsTint` | Workouts/Training tile, highlight card, topic pill |
| `topic/nutrition/primary` | `#E097BC` | `Theme.Ryft.nutritionPrimary` | Nutrition journal marks |
| `topic/nutrition/tint` | `#FFDAEA` | `Theme.Ryft.nutritionTint` | "Nutrition · Journal" pill and journal highlight card (never a score tile) |

Lookups PR 2 adds next to the constants:

- `enum RyftTopic { case recovery, sleep, strain, workouts, nutrition }`, with `Theme.Ryft.primary(_:)`,
  `Theme.Ryft.tint(_:)` and `Theme.Ryft.textOnTint(_:)` (`forest` for `.recovery`, `ink` for the others).
- `Theme.Ryft.muscle(_ state: FreshnessState)`: `.fresh` ("recovered" in the design) → `recoveryPrimary`,
  `.recovering` → `workoutsPrimary`, `.fatigued` → `strainPrimary` (owner decision 3). `FreshnessState` is the decoded
  wire enum (`Models.swift`); its cases are not renamed.

**Where the values live:** as asset-catalog colour sets with one universal value each (`RyftPaper`, `RyftPanel`,
`RyftLine`, `RyftInk`, `RyftMuted`, `RyftForest`, `RyftRecoveryPrimary`, `RyftRecoveryTint`, … one per row above),
named by the `Theme.swift` constants. Colour sets because ADR 0010 has colours shared with the widget resolve by
asset name in both targets, `scripts/check-shared-types.py` compares the widget's literals with the app's colour sets,
and the launch screen needs a named colour. A unit test (`RyftTokenTests`, PR 2) pins every set's hex to this table.
At cutover the widget moves to the same names and the parity check moves from the Nocturne sets (`Signal`,
`Brand.signal`) to these (ADR 0031 §9).

**Completeness:** `get_variable_defs` on the Design System frame (`96:514`) returned these 16 colours and the 12 text
styles; the Colour section labels the collection "Ryft · Light" with these 16 swatches. A full enumeration through the
Plugin API (`use_figma`) was refused in both sessions that tried it, and call 9 on `96:513` returned a selection error.
**Decision:** the collection is these 16 colours. Spacing, radius and line width are rules (owner decision 2), not
variables; if a tab PR's design context binds a numeric variable, it adds it here.

## Spacing, lines and sizes (rules, not Figma variables)

| Rule | Value | `Theme.swift` name (PR 2) |
| --- | --- | --- |
| Grid | 4 pt; every padding, gap and size is a multiple of 4, except the 1 pt line and a Figma component's own dimensions (switch 46 × 28, topic pill 25) | `Theme.Ryft.grid` = 4, `Theme.Ryft.space(_ n: Int)` = 4·n |
| Line | 1 pt | `Theme.Ryft.lineWidth` = 1 |
| Corner radius | 0 everywhere | none: no radius token exists, and `cornerRadius`/`RoundedRectangle`/`Capsule`/`Circle` clips are review findings |
| Shadow, blur, material, gradient | none | none |
| Smallest hit area | 44 × 44 pt | `Theme.Metrics.minHitTarget` (kept) |
| Screen side padding | 20 pt (393 − 353, from the 353 pt components) | `Theme.Ryft.screenPadding` = 20 |
| Button height | 52 pt default and **minimum** (`Ryft/Button/*`); a label that wraps at large Dynamic Type grows the button and its hit area together | `Theme.Ryft.buttonMinHeight` = 52 |
| Chip height | 36 pt visual minimum, grows with its label; 44 pt hit area (`Ryft/Chip/*`) | `Theme.Ryft.chipMinHeight` = 36 |
| Switch | 46 × 28 pt visual, 44 pt hit area (`Ryft/Schalter/*`) | `Theme.Ryft.switchSize` |
| Nav bar | 64 pt **minimum** + bottom safe area, full width (`Ryft/Tabs/*`); grows with large Dynamic Type labels | `Theme.Ryft.tabBarMinHeight` = 64 |
| Header | 44 pt **minimum** (`Ryft/Kopf/*`); a wrapped title or a control stacked below it at accessibility sizes grows the header (the AX3 title-and-control separation of `ScreenHeader` stays) | `Theme.Ryft.headerMinHeight` = 44 |

20 and 52 are multiples of 4; 46 × 28 (switch) and 25 (topic pill) are Figma component sizes and stay as drawn. The
tab PRs take every other size from their frame's design context. Every height in this table is the size at the
default text size and a minimum: nothing that holds text has a fixed height.

## Retired tokens

With the flag on, nothing reads these. The cutover PR deletes them.

| Today (`Theme`) | With `app.design_ryft` on |
| --- | --- |
| `background` | `paper` |
| `surface`, `surfaceRaised` | `paper` with a `line` (top level), `panel` (nested) |
| `textPrimary` | `ink` |
| `textSecondary`, `textTertiary` | `muted` (one secondary ink: 7.10:1 on paper) |
| `separator` | `line` |
| `recovery`, `metricSleep`, `metricStrain` | `recoveryPrimary`, `sleepPrimary`, `strainPrimary` for marks; the tints for tiles |
| `signal` (Volt), `onSignal` | gone: the active tab and selections are `ink` with `paper` content; markers are `ink` |
| `accentSecondary`, `warning`, `alert`, `band(forScore:)`, `color(for: InsightSeverity)` | gone: a band or severity is said in words and with a square status mark in `ink`, never by hue (ADR 0031 §3) |
| `Metrics.*Radius`, `circleButton`, `pillHeight`, `controlOutline` (1.5) | radius 0; 44 pt icon buttons; 52 pt buttons; 1 pt outlines (`ink` where tokens rule 3 asks for it) |
| `Theme.Motion`, `ringAnimation` | kept unchanged (Reduce Motion rules still apply) |

## Contrast (WCAG 2.x, computed from the hex values)

Computed with relative luminance in sRGB on 2026-12-09; verdicts use the unrounded ratio. **The project's floor is
4.5:1 for all text at every size** (`CLAUDE.md`, the owner's per-PR check), stricter than WCAG's 3:1 for large text.
3:1 applies only to non-text marks that carry meaning (WCAG 1.4.11). **Bold = under 4.5:1.**

### Text on fills

| Text ↓ / ground → | paper | panel | sleep tint | recovery tint | strain tint | workouts tint | nutrition tint |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ink | 18.34 | 16.61 | 13.92 | 14.56 | 14.17 | 13.36 | 14.38 |
| muted | 7.10 | 6.42 | 5.39 | 5.63 | 5.48 | 5.17 | 5.56 |
| forest | 9.54 | 8.64 | 7.25 | 7.58 | 7.37 | 6.95 | 7.48 |

| Text ↓ / ground → | sleep primary | recovery primary | strain primary | workouts primary | nutrition primary | ink | forest |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ink | 11.21 | 8.65 | 9.34 | 7.81 | 8.14 | — | — |
| muted | **4.34** | **3.35** | **3.61** | **3.02** | **3.15** | — | — |
| forest | 5.83 | 4.50 | 4.86 | **4.06** | **4.24** | — | — |
| paper | — | — | — | — | — | 18.34 | 9.54 |

Every pair the structural rules call for passes: ink and muted on paper, panel and every tint; forest on the
Recovery tint (7.58); paper on the ink active tab and primary button (18.34).

### Topic primaries and the line as marks on the ground

| Mark ↓ / ground → | paper | panel |
| --- | ---: | ---: |
| sleep primary | **1.64** | **1.48** |
| recovery primary | **2.12** | **1.92** |
| strain primary | **1.96** | **1.78** |
| workouts primary | **2.35** | **2.13** |
| nutrition primary | **2.25** | **2.04** |
| line | **1.48** | **1.34** |

### Rules from the contrast table (ADR 0031 §3)

1. **Text on a primary fill is `ink`.** Never `muted` (3.02–4.34) and never `forest` on Workouts or Nutrition primary.
2. **A primary is never text,** and it never carries meaning alone: every series, bar, ring and muscle has a visible
   `ink` label *and* value, tied to it by position or text rather than by hue, plus VoiceOver text naming both. Wherever a mark's geometry carries information (a bar's length, a
   ring segment's extent, a muscle's outline), it gets a 1 pt `ink` edge, on any ground: a primary is under 3:1 on
   paper and panel (1.48–2.35, above) and on its own tint (1.24–1.77), so neither ground alone shows the shape.
3. **`line` is decorative only** (1.48:1): it separates cards and rows that are also separated by space or fill. A
   control without text that names it, whose edge or fill is the only thing that shows it and its state (a switch's
   off track, a checkbox, a radio mark, an empty text field's box), draws that edge in `ink`, not `line`. Buttons and
   chips with a text label take their edge and fill from their Figma component; their state is also said by the fill
   (`ink` when selected) and in VoiceOver.
