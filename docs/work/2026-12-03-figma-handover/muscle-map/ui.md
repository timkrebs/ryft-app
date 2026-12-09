# Muscle map: spec for the Fitness tab

Frames: [`f1`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-482) Fitness,
[`f7`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-833) Muskelfrische,
[`f7b`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1094) filtered to fatigued,
[`f8`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1278) Muskuläre Belastung,
[`f11`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1537) the female figure,
[`f9`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1798) and
[`f13`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1936) muscle sheets,
[`f10`](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=14-2038) load detail.

## 0. What the owner decided

1. A flat muscle chart, front and back side by side, near the top of the Fitness tab, so the state is visible at once.
   Since A-4 (2026-12-08) it comes right after the day's strain, not before it (section 7).
2. One body per sex, a strong build, drawn as a single continuous outline with a soft white glowing edge.
3. The muscles use the three tile colours (recovery, sleep, strain), not amber and coral.
4. A muscle's fill is full colour at its edge and fades dark towards its centre, like the "Belastung heute" tile.
5. A screen "Muskelgruppen" with two tabs (Muskuläre Belastung, Muskelfrische), state filters, a date bar and the list.
6. **Three states, as the contract has them** (2026-12-03).
7. **A muscle's colour strength comes from its sets in the last 7 days** (2026-12-03).
8. **The glass look goes into the app** (2026-12-03); see `tokens.md` → Glass.

The frames follow 6 to 8 since 2026-12-03: they show only what `DayDetail.muscles` and `training_load.muscular`
serve, with the German words of the string catalog.

## 1. The figure

`muscle-map.json` holds four figures (`male_front`, `male_back`, `female_front`, `female_back`) in a 200 × 480 box:
`outline`, one closed SVG path for the whole body, and `muscles`, a map from a group to its closed paths (both body
sides). The `preview-*.svg` files show them. Head, hands and feet have no muscle shapes.

- Drawing: the outline first, then each muscle shape with a 0.9 separator stroke in the body's dark colour.
- Outline: fill white from 17 % at the top to 3 % at the feet, a 0.5 inner stroke at 60 %, an inner white glow (soft,
  radius about 11 at a 400 pt figure, and a tight one of about 2), and a soft outer glow.
- Muscle fill: the state colour, with a centred radial dark fade on top (the screen colour at 74 % in the centre to 0 %
  at the edge, radius 0.42 of the shape's box). A muscle without a value uses a flat resting grey.
- Size in the frames: 392 to 400 pt high, two figures on a 353 pt row.

In SwiftUI the paths can be parsed once into `Path`s and drawn in a `Canvas`, scaled from the 200 × 480 box. The file
is a design hand-over in `docs/`; if the app ships it, it moves into the bundle as a resource, and the names change to
the contract's (section 2).

## 2. Mapping to the contract

`DayDetail.muscles` has 18 entries in a closed vocabulary. The figure has 18 groups with German working names. They
do not match one to one.

| Figure group | Contract muscle | Note |
| --- | --- | --- |
| Brust | `chest` | |
| Schultern | `front_delts`, `side_delts`, `rear_delts` | **One shape per side for three muscles** (owner decision A-2, 2026-12-08): the shape is not split. It takes the state and strength of the shoulder muscle with the lowest `freshness`. The list and the sheet still name all three. |
| Bizeps | `biceps` | |
| Trizeps | `triceps` | Front view shows a sliver, back view the muscle. |
| Unterarme | `forearms` | |
| Bauch | `abs` | |
| Seitlicher Rumpf | `obliques` | Includes the three small shapes on the ribs. |
| Trapez | `traps` | Front and back. |
| Oberer Rücken | `upper_back` | |
| Lat | `lats` | |
| Unterer Rücken | `lower_back` | |
| Gesäß | `glutes` | |
| Quadrizeps | `quads` | |
| Beinbeuger | `hamstrings` | |
| Adduktoren | `adductors` | |
| Waden | `calves` | Front and back. |
| Nacken | none | Not in the vocabulary. Drawn in the resting grey and not tappable (owner decision A-3). |
| Schienbein | none | Same (A-3). |

## 3. States and colours

| Contract | Catalog (en / de) | Colour | Figma variable |
| --- | --- | --- | --- |
| `fresh` (≥ 80) | Fresh / Erholt | `Theme.recovery` | `muscle/fresh` |
| `recovering` (50–79) | Recovering / In Erholung | `Theme.metricSleep` | `muscle/recovering` |
| `fatigued` (< 50) | Fatigued / Ermüdet | `Theme.metricStrain` | `muscle/fatigued` |

No new colour token: the three are the app's metric colours. The state comes from the served `state`; the phone does
not derive it from `freshness`.

Every state is also a word in the legend, the filter and the list. Colour never carries it alone.

## 4. Strength from sets in 7 days

A group's opacity runs from 0.28 to 1.0 with `sets_7d`, scaled to the highest `sets_7d` of that day's 18 entries. A
muscle with 0 sets is at 0.28, except a `fatigued` one.

A `fatigued` muscle is drawn at a strength of at least 0.5, whatever its sets (owner decision A-5, 2026-12-08), so a
fatigued muscle with few sets isn't drawn pale. So the strength is the sets only above that floor: a fatigued muscle
with few sets can look stronger than a fresh one with a few more. The hint under the figure says both, for example
"Stronger colour, more sets in 7 days. Fatigued muscles always show at least half strength." (English and German in
the catalog, worded in PR 5). The state word in the list and the sheet still carries the state.

## 5. Screens

### Fitness tab (`f1`)

Order in the frame: header; a line "5 of 18 muscles fresh" with "Details"; the two figures; the hint; legend; a strip
with three values; then strain, target, start training, week, activities, cardio fitness.

- The app's order today is board, load, cardio, muscles, Train (`StrainView`). The owner decided (A-4, 2026-12-08):
  the day's strain first, then the figure, not the frame's order.
- Tapping the figure or "Details" opens Muskelgruppen as a sheet.
- The strip: muscular load (`training_load.muscular.acute_7d` with its state word), the count of `fresh` entries of
  18, the count of `fatigued` entries of 18.

### Muskelgruppen (`f7`, `f7b`, `f8`, `f11`)

- Header: close, title, and a control that swaps the figure. In the app the figure follows the profile's `Sex`; the
  swap control is a prototype device and goes. `Sex.unspecified` or no sex shows the male figure (A-1, section 7).
- Tabs: Muskuläre Belastung, Muskelfrische.
- Muskelfrische: a filter row (All, Fresh, Recovering, Fatigued), one state at a time; a filtered figure colours only
  that state. The list shows a row per muscle that is not fresh, "state · freshness of 100" and the sets in 7 days,
  and one closing row that names the fresh ones.
- Muskuläre Belastung: the figure in the strain colour, strength by `sets_7d`, no filter. A summary row with the
  muscular load, its state word and the optimal band opens `f10`. The list shows all 18 muscles, sorted by sets, with
  no collapsed tail (A-6).
- Date bar: back, the day, calendar, forward (disabled on today). `DayDetail.muscles` is per day, so this works with
  the existing `GET /v1/days/{day}`.

### Muscle sheet (`f9`, `f13`)

The state, freshness on a ruler from 0 to 100 with the fresh zone from 80 marked, last trained (`last_trained_at`),
sets in 7 days, and the last session. The session row needs a way from a muscle to a session; if there is none, it
goes.

### Load detail (`f10`)

The muscular load with its optimal band and the words "optimal", "below", "above", and the sentence that the band
is a training guide and says nothing about injury risk. Of its two lower cards, "Verteilung" (a split by body region)
is not served and is left out. "Größte Beiträge" is served for strength sessions only, from
`SessionSummary.muscular_trimp` (audit 2, ticket A5): it ranks the window's completed strength sessions that have a
served `muscular_trimp`, by that value. A session without the value (not completed, or not served) is left out, and
runs and rides are not in it. There is no "Letzte 7 Tage" chart (A-7).

## 6. States the frames do not draw

| State | When | What to show |
| --- | --- | --- |
| No session yet | `muscles == nil` | The figure in resting grey, one line that the map fills from logged sets, and the way to start or import training. No legend, no filters. |
| Loading | first load of a day | The outline only. |
| Offline or stale | cached day | The cached map with the app's stale line. |
| Other day | date bar | The map as evaluated at the end of that day. |
| Unknown muscle | a name outside the enum | Ignored (`MuscleFreshness.known`). |
| Building load | `training_load.muscular.state == nil` | The load value with "building, N of 21 days", no band. |

## 7. Decisions (were open; the owner answered audit 2 on 2026-12-08)

1. `Sex.unspecified` or no sex: the male figure (A-1).
2. Shoulders: one shape per side, coloured with the lowest freshness of the three shoulder muscles (A-2).
3. Nacken and Schienbein stay as grey shapes that can't be tapped (A-3).
4. Fitness shows the day's strain first, then the figure (A-4).
5. A fatigued muscle has a strength of at least 0.5 (A-5).
6. Load mode lists all 18 muscles, sorted by sets (A-6).
7. `f10` has no "Letzte 7 Tage" chart (A-7).

**Light mode (2026-12-08, ADR 0030 §5).** The frames `f1`, `f7`–`f11` and `f13` exist on the page `Hell · App` too
(node IDs in `../../2026-12-08-light-mode/frames.md`). In dark the body is glass as in section 1. In light it is a
grey body with a white outline, and the muscle fills fade to white instead of dark. The `muscle/*` colours are the
same in both modes. The light frames are read in the muscle map PR (plan PR 5).

Contrast in light: a light muscle fill (state colour fading to white) is under 3:1 on the light ground, and the
figure follows Figma anyway. The figure is exempt from ADR 0030 §7's rule that a data series reaches 3:1 by itself.
In Muskelgruppen every muscle's state is a word in the list and the sheet (section 3). On the Fitness card (`f1`) the
figure is a summary: the strip gives the counts, "Details" opens the per-muscle list, and each pose's VoiceOver
summary (section 8) names every muscle that is not fresh, with its state. The legend and list dots are
small marks that carry a state, so in light they get the 1 pt ink outline (ADR 0030 §7) and reach 3:1.

## 8. Accessibility

- The figure is one element per view. Its summary gives the counts and then names every muscle that is not fresh,
  with its state ("Front: 2 fatigued, chest and triceps; 9 recovering, …; 5 fresh"), so the Fitness card (`f1`) is
  usable without the fills (ADR 0030 §7). The list carries the rest of the detail (freshness, sets). The existing row
  labels and values in `FitnessMuscles.Row` stay.
- The fade and the strength lower a fill's contrast against the body. Do not rely on a fill to be read; check the
  state dots in legend and list at 3:1 against their ground.
- Dynamic Type to AX3: the figure keeps its size; legend, filters and list wrap.
- Reduce Motion: no animated fill.

## 9. What is not designed

Empty and error states (section 6), the English copy, the landscape and small-phone layouts, and the tap targets on
the figure (the frames have none on the muscles themselves).
