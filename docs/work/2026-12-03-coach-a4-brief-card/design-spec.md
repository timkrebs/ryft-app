# Coach brief: component spec (T2, RFT-171)

For the ios-developer (T3) and the localization-editor (T5). Built from the design brief (plan §13.3–13.9), the
contract (`build/contract/pr316.diff`, API.md "Coach", 9 fixtures) and the primitives in `Ryft/Design/`. The canvas was
not reachable; nothing here is measured against a mockup, so the owner compares. Dark only (ADR 0016): no light
previews; every component gets dark, AX3 and German previews instead.

## 0. Decisions that differ from the brief, and facts that differ from its summary

| # | What | Why |
|---|---|---|
| D1 | Confidence marks reuse `ConfidenceMark` unchanged: measured = filled disc, estimated = half-filled ring, missing = empty ring in `textTertiary`. The brief said ring / dash. | The shapes already mean this on every other screen. A dash would be a third vocabulary for the same idea. Each mark still has its word. |
| D2 | Mara and Jonas use the fixtures' numbers, not the summary's. **Mara (fixture 1):** 11.2–15.2, 2,395 kcal / P 130 / C 300 / F 75, bed 22:00–22:30, wake 06:45, need 465 min. **Jonas (fixture 2):** 6.7–10.7, 2,900 kcal / P 182 / C 398 / F 64, bed 21:15–21:45, wake 06:30, need 495 min. | The contract's examples are the pinned values (`scripts/check_swift.sh`); previews are built from them. |
| D3 | Jonas's deficit is `loosened`, not paused. It reads as the tag **"Deficit halved today"** (German "Defizit heute halbiert"). The tag "Deficit paused today" is fixtures 4 (paused, `protective`) and 5 (guardrail, `availability`). | Contract: loosened = "running at half". "Eased" would be vaguer than the number. |
| D4 | Stale Train row draws the band and **no needle**. | "Strain so far" is today's; the stale brief's range is yesterday's. A needle would compare two different days. |
| D5 | Reasons are written as one or two short sentences, not joined clauses. | German needs verb-final subordinate clauses; sentence pairs translate cleanly and stay under one line each at default size. |
| D6 | ReasonRow's "usual" band is a **single tick** at `usual` (a zone of zero width marks the nearest tick, `RulerScale.zoneTickIndices`), not a band. | The wire has one `usual` number; a band would need the phone to invent a width. Gap G3. |
| D7 | Visible Train text never says "target" (it says the range, "of 21"); the spoken sentence does ("Strain target 6.7 to 10.7 of 21", the plan's AC 4). | The Strain screen's own rule is "never target" for its moderate band; the coach's range is a separate thing and the contract names it `strain_target`. Owner may prefer "suggested range" in speech too (one string). |
| D8 | The card shows the stance word and the Recover row's label "Recover" on the same card when the stance is `recover`. Kept as briefed. | Flag for the owner's eye: the two words are different things (a stance and a pillar). |
| D9 | When `calibration` is non-null the progress is two `TickRow`s inside the **confidence** element, not a seventh element. | Keeps the VoiceOver order at six. |

## 1. Rules for every component

| Topic | Rule |
|---|---|
| Ground | Cards, rows and panels on `Theme.surface` via `Card` (radius 22, padding 16). The only raised surface is `GuardrailPanel` and chips on `surfaceRaised`. Never `GlowTile`, never `DotNumeral`. |
| Colour | No new colour. `Theme.signal` only on the Train needle (inside `RulerScale`). Teal (`recovery`) never. `strain` band and `sleep` band are `RulerScale.ZoneStyle.strain` / `.sleep`. No icon, tint or gradient for AI. |
| Type | Title `ryft(.title)` (26 Light). Row value `ryftNumber(size: @ScaledMetric(relativeTo: .title2) 24, weight: .light)` as `NeutralTile`. Labels `ryft(.label)` / `ryftLabelStyle()`. Sentences `ryft(.callout)`. Captions `ryft(.caption)`. Axis `ryft(.axis)`. All tabular via the style. Sentence case; no uppercase. |
| Ink for grey text | **Sentences on `surface` or `background`: `textSecondary` (62 %).** `textTertiary` is 48 % and is 4.5:1 on `background` and `surface` (Theme.swift), so it is allowed for short labels and axis labels, not as the colour of a sentence. **Never `textTertiary` on `surfaceRaised`** (3.9:1): use `textSecondary` (5.5:1) or `textPrimary` there. Do not use 45 % or 54 % literals: 45 % fails (4.1:1) and 54 % is not a token. The mockups' 54 % maps to `textSecondary` for sentences. |
| Spacing | `CardSpec.padding` 16; `Theme.Metrics.itemSpacing` 12 between blocks; `sectionSpacing` 24 between sections of the sheet; hairline rule = `Theme.separator`, 1 pt (`Theme.Metrics.hairline`). Min target `minHitTarget` 44. |
| Numbers | Shown as served; format only with `Fmt.strain`, `Fmt.integer`, `Fmt.decimal` (`served(digits:)`), locale from the environment. The phone does not round, shift or compare except: in / below / above the range (min ≤ v ≤ max is inside). Ranges set with an en dash: "6.7–10.7". |
| Motion | The needle's own move (`RulerScale`, 250 ms) and a 250 ms opacity cross-fade (`Theme.Motion.quick`) for a state change (stale to fresh, note arriving, proposal accepted or gone). Nothing else. Reduce Motion: `Theme.Motion.respecting` gives `nil`, so everything is a cut. |
| States | No spinner anywhere. Pending is a ruler with ticks and no band or needle (an outline). Every state has its reason line; an action only where listed. |
| Copy | Wellness only. Never: risk, injury, diagnose, detect, illness, treatment, burn. No streak, no guilt, no Plus ask in the free card. "Above your usual load" is the phrase for load. Status names (sick, injured, ...) never appear in this PR; the status sheet owns them (paused copy says "status"). |
| Previews | Per component per state: dark default width; AX3; German (`.environment(\.locale, de_DE)`) for the long strings. Data from fixtures (Mara, Jonas and the other fixtures' people). Strain so far in previews: Mara 12.4 (inside), Jonas 2.4 (below), guardrail 10.8 (above, range 6.0–10.0). |

## 2. Swift names (final)

| Component | File in `Design/` | Takes |
|---|---|---|
| `BriefCard` | `BriefCard.swift` | `BriefCardContent` (display values from the mapper; never the wire model) |
| `BriefRow` | `BriefRow.swift` | `BriefRowContent`: `.train`, `.fuel`, `.recover` |
| `PillarConfidenceLine` | `PillarConfidenceLine.swift` | three `ConfidenceKind` + words, optional progress rows |
| `BriefStatusControl` | in `BriefCard.swift` | prompt, action closure (nil hides it) |
| `MacroMark` (new primitive) | `MacroMark.swift` | `.protein` (square), `.carbohydrate` (ring), `.fat` (dot) |
| `OutlineTag` (new primitive) | `OutlineTag.swift` | one `Text` |
| `GuardrailPanel` | `GuardrailPanel.swift` | title, since, changes, clears |
| `ReasonRow` | `ReasonRow.swift` | `ReasonRowContent` |
| `CoachRow` | `CoachRow.swift` | `CoachRowContent`, slice `.fitness / .nutrition / .sleep` |
| `NoteBlock` | `NoteBlock.swift` | `.fresh`, `.fromDay`, `.standardAnswer`, `.consentOff` (unavailable = no view) |
| `NumberChip` | `NumberChip.swift` | text, action |
| `ProposalCard` | `ProposalCard.swift` | `.open`, `.accepted`, (declined = removed by the caller) |
| `CoachWhySheet` (PR 2) | `Features/Coach/` | the section list of §11 |

`BriefCardContent` carries: `kicker` (fresh or stale), `stance`, `line`, `rows`, `guardrail?`, `confidence`,
`calibrationProgress?`, `statusPrompt?`. The mapper (`CoachBriefPresentation`) owns every sentence; components only
lay out and read their VoiceOver label from the content (`content.accessibilityLabel` per element).

## 3. BriefCard

### 3.1 Hierarchy (what the eye reads, in order)
1. The stance word (26 Light) and its one line.
2. Three numbers: the Train range, the Fuel kcal, the Recover window (24 Light each).
3. The rulers (needle, bands), then macros, then the confidence line, then the status control.

### 3.2 Anatomy (top to bottom, all inside one `Card`)

| Block | Content | Type / ink | Spacing |
|---|---|---|---|
| Header (one button, the whole block, opens the Why sheet) | kicker `Today's brief` (or the stale date, §3.4) with trailing `Why` + `chevron.right` (small) | kicker `label` `textSecondary`; "Why" `caption` `textSecondary` | |
| | stance word | `title`, `textPrimary` | 4 under kicker |
| | the line | `callout`, `textSecondary`, wraps | 4 under stance |
| Rule | hairline | `separator` | 16 above, 12 below |
| `BriefRow` Train | §4.1 | | 12 between rule and next block; every block separated by a rule with 12 each side |
| `BriefRow` Fuel | §4.2 | | |
| `GuardrailPanel` (only in a guardrail state) | §8 | `surfaceRaised` | directly under Fuel |
| `BriefRow` Recover | §4.3 | | |
| `PillarConfidenceLine` | §5 | | |
| Rule, `BriefStatusControl` | §6 | | 12 above; min height 44 |

### 3.3 States

| State | Fixture / trigger | What changes |
|---|---|---|
| Build | 1 (Mara): `stance build` | all rows full; Train needle inside the range |
| Ease | 2 (Jonas): `stance ease` | Fuel has the "Deficit halved today" tag and a delta line; needle below the range |
| Hold, calibrating | 3: `calibration != nil` | no range (pending ruler); confidence block carries the two progress rows |
| No recovery yet | 9: `confidence.recovery missing` | no range (pending ruler) and the one action "Check in" (§4.1) when `levers` holds `check_in`; no recovery reason |
| No food logged | 6: `confidence.fuel missing`, `fuel != nil` | Fuel shows the plan and one line (§4.2); the confidence mark says it too (the line is said once in the row; the mark is data) |
| Stale | 8: `stale == true` | kicker is the dated line, all inks normal (not greyed), Train has no needle, no so-far line |
| Paused | 4: `stance paused` | no range; the line says status; tag "Deficit paused today"; status control reads "Your status is set. Change it" |
| Guardrail | 5: `guardrails != []` | `GuardrailPanel` under Fuel; stance `recover` |
| Not set up | 7: `fuel == nil` | Fuel row is the no-plan row (§4.2); everything else as served |
| Plus: note | `NoteBlock.fresh` below the confidence line, above the status control | the card is complete without it |
| Plus: AI consent off | `NoteBlock.consentOff` in the same place | one line and a switch |

### 3.4 Kicker
| Case | English |
|---|---|
| Fresh | `Today's brief` |
| Stale, `day` is yesterday | `From yesterday · Sun 17 Jan` (weekday short, day, month short, from `day`, in the environment's locale) |
| Stale, older | `From Sun 17 Jan` |

### 3.5 The one line (mapper rule)
Up to two sentences, from the table in §13.2, chosen in this order: stance `paused` gives the paused sentence;
stance `recover` gives the availability sentence (with the guardrail's `since` when there is one); `calibration` non-null
and the stance `hold` or unknown gives "Your baseline is still building."; `confidence.recovery missing` gives "There
is no recovery yet today."; otherwise the first two mapped sentences of `reasons` in served order, skipping
`recovery_medium` when a load or fuel sentence exists; `build` with no load reason adds "Your load is as usual."; `hold`
with only a recovery sentence adds "A steady day." An unknown stance follows `hold`. A reason code that is unknown is skipped.

### 3.6 Dynamic Type
Below AX1 as drawn. From AX1: the `Why` + chevron drops under the line, leading; every row stacks (§4); the confidence
marks one per line; the status control wraps and the row grows (never truncated, 44 pt minimum). The ruler keeps its 36 pt box.
The stance word is not capped and wraps if it must (the longest German word, "Aufbauen", fits at AX3 on a 321 pt card).

### 3.7 VoiceOver (six elements, in this order; seven with the guardrail panel after Fuel; eight with a note)
1. Stance and line, `isButton`, hint `Opens how today was decided`: `"{Stance}. {Line}"`; stale adds `" From yesterday, Sunday 17 January."` (long date).
2. Train (§4.1). 3. Fuel (§4.2). 4. Recover (§4.3).
5. Confidence (§5). 6. Status control (§6), `isButton`.
The note (when present) is read after confidence, before status. Rulers, marks and rules are hidden from the tree; each
row is `.accessibilityElement(children: .ignore)` with one label. No element is repeated by another.

## 4. BriefRow

Common: label (`label`, `textSecondary`) leading, value trailing on one baseline (`ryftNumber` 24 Light, `textPrimary`; its
unit `caption` `textTertiary`, 3 after, as `NeutralTile`); AX1+: label above value, value leading. 6 under that, the
graphic; 8 under the graphic, the caption line. Rows are one accessibility element each.

### 4.1 Train
| Part | Spec |
|---|---|
| Label / value / unit | `Train` / `6.7–10.7` / `of 21` |
| Graphic | `RulerScale(range: 0...21, value: strainSoFar, zone: RulerScale.zone(lo:hi:), zoneStyle: .strain, tickCount: RulerScale.Ticks.strain, labels: ["0", "21"], size: .regular, followingGap: 8)`. Needle is Volt (the RulerScale's own). Ruler's own accessibility is ignored (the row speaks). |
| Caption (`caption`, `textSecondary`) | below / inside / above, §4.1 table |
| Strain so far | from Today's score read (plan §13.6), not the brief |

| State | Trigger | Graphic | Caption (English) |
|---|---|---|---|
| Below | so far < min | band + needle left of it | `2.4 so far · below the range` |
| Inside | min ≤ so far ≤ max | band + needle in it | `12.4 so far · in the range` |
| Above | so far > max | band + needle right of it | `10.8 so far · above the range` |
| Not scored | so far is nil | band, no needle | `Not scored yet today` |
| Stale | `stale` | band, no needle | `Suggested range` |
| No range, paused | `stance paused` | ticks only (value `–`) | `No range while your status is set` |
| No range, no recovery | `confidence.recovery missing` | ticks only | `No range without a recovery yet` + link `Check in` (44 pt, `ryftLink`, only with a closure; shown when `levers` has `check_in`) |
| No range, calibrating | `calibration != nil` | ticks only | `No range while your baseline builds` |
| No range, other | `strain_target null` | ticks only | `No range today` |

Value when no range: `–` (`Fmt.placeholder`), no unit. The ruler has no zone and no needle (pending outline).
AX3: label above value; the ruler's labels drop to the ends (`RulerLabels`); the caption wraps.

### 4.2 Fuel
| Part | Spec |
|---|---|
| Label / value / unit | `Fuel` / `2,395` / `kcal` |
| Macros | three cells in an `HStack`; each cell: `MacroMark` (8 pt, scaled to `.caption`, `textPrimary`, 1.5 pt strokes), value `callout` `textPrimary` + unit `g` `caption` `textTertiary`; under it the name `caption` `textSecondary`. Protein = square, carbohydrate = ring, fat = dot. No colour. |
| Macro layout | `ViewThatFits`: three cells in one row, else (German "Kohlenhydrate" at large text) the same cells stacked one per line as `mark name ... value`. From AX1 always stacked. A cell's name wraps to two lines before the row gives up. |
| Tag | `OutlineTag` (capsule, 1 pt `textPrimary` at 20 % outline as `PillButton.secondary`, `caption` `textSecondary`, 6 / 3 padding), on the line under the macros. |
| Delta | `caption` `textSecondary`: `+250 kcal vs yesterday's plan` when `delta` is non-null and `energy_kcal != 0`. Same line as the tag when it fits, else under it. |

| State | Trigger | Shows |
|---|---|---|
| Plan | `fuel != nil` | kcal, macros |
| Deficit halved | `deficit loosened` | tag `Deficit halved today` |
| Deficit paused | `deficit paused` | tag `Deficit paused today` (the why is in the Why sheet, not here) |
| Active, none, unknown | otherwise | no tag |
| Nothing counted yet | `confidence.fuel missing`, `fuel != nil` | plan as above and one caption line: `Fuel counts once 2 of your last 3 days are logged.` Said once, here only. |
| No plan | `fuel == nil` | value `–`; macros hidden; caption `No fuel plan yet` and under it the setup line (§13.7); optional link `Set up` (closure nil in PR 1 and 2, so hidden) |

How `loosened` reads, end to end: tag "Deficit halved today" on the card; "+250 kcal vs yesterday's plan" (fixture 2);
in the Why sheet: "Your deficit is halved today because your load is above your usual and you've eaten under your plan."
(from `deficit_signals`, in the served order). Never names a signal the server did not list.
AX3: label above value; macros one per line; tag and delta on their own lines.

### 4.3 Recover
| Part | Spec |
|---|---|
| Label / value | `Recover` / `22:00–22:30` (the window, `bedtime_from`–`bedtime_to`, the locale's short time, en dash) |
| Graphic | `RulerScale(range: 0...180, value: nil, zone: from...to in minutes after 21:00, zoneStyle: .sleep, tickCount: 37, labels: ["21:00", "00:00"], followingGap: 8)`. 5-minute ticks, so quarter-hour edges land on ticks. |
| Domain | Default 21:00–00:00. A window starting before 21:00 or ending after 00:00 widens the domain by whole hours (`BedtimeLayout` does the same); tick count = minutes / 5 + 1; the labels are the new end hours. Never clipped. |
| Caption | `Need 7:45 · wake 06:45` (`Fmt.clock(minutes:)` for the need; wake in the locale's short time) |
| No needle | the plan is a window, not a state |

| State | Trigger | Shows |
|---|---|---|
| Window | `recover != nil` | as above |
| No window | `recover == nil` | value `–`, ticks only, caption `No sleep window yet`, second line `It appears once RYFT knows your usual wake time.` |
| Stale | `stale` | as served, nothing greyed; the card kicker carries the date |

AX3: label above value; the ruler's labels drop to the ends; the caption wraps.

### 4.4 VoiceOver sentences (templates; the mapper fills them, the strings are in §12)
| Row | Template |
|---|---|
| Train, range + so far | `Train. Strain target {lo} to {hi} of 21. {sofar} so far, {below / in / above} the range.` |
| Train, no so-far | `Train. Strain target {lo} to {hi} of 21. Not scored yet today.` |
| Train, stale | `Train. Strain target {lo} to {hi} of 21, from {long date}.` |
| Train, no range | `Train. {No-range caption}.` (+ `Check in` as a custom action when shown) |
| Fuel | `Fuel. {kcal} kilocalories. Protein {p} grams, carbohydrate {c} grams, fat {f} grams. {Tag.} {Delta, e.g. Plus 250 kilocalories against yesterday's plan.} {Not-counted line.}` |
| Fuel, no plan | `Fuel. No fuel plan yet. {Setup line}` |
| Recover | `Recover. Bedtime between {from} and {to}. Sleep need {7 hours 45 minutes}, wake at {wake}.` (`Fmt.spokenDuration`) |
| Recover, none | `Recover. No sleep window yet. It appears once RYFT knows your usual wake time.` |

Example, Jonas: `Train. Strain target 6.7 to 10.7 of 21. 2.4 so far, below the range.` and
`Fuel. 2,900 kilocalories. Protein 182 grams, carbohydrate 398 grams, fat 64 grams. Deficit halved today. Plus 250 kilocalories against yesterday's plan.`

## 5. PillarConfidenceLine

| Part | Spec |
|---|---|
| Items | three: `ConfidenceMark(kind)` + `"{Pillar} {word}"` (`caption`, `textSecondary`): `Training measured`, `Recovery estimated`, `Fuel measured`; separated by 16. |
| Words | measured / estimated / missing, from `confidence.training / recovery / fuel`. An unknown value is drawn as missing. Never a percentage; `overall` is not shown on the card (it decided the stance). |
| Layout | `ViewThatFits`: one line, else one per line. German usually stacks at default size; accepted. From AX1 always one per line. |
| Progress (when `calibration != nil`) | under the items, `TickRow(label: "Load", minutes: load_days, scaleMax: load_days_needed, value: "9/21")` and `TickRow("Nights", nights, nights_needed, "4/7")`; only the one whose count is below its need. 8 between. |
| VoiceOver | one element: `Confidence. Training missing, recovery estimated, fuel missing. Baseline building: load day 9 of 21, night 4 of 7.` (second sentence only when calibrating) |

AX3: items one per line; `TickRow` stacks itself.

## 6. BriefStatusControl

| Part | Spec |
|---|---|
| Label | `Feeling off?` (`callout`, `textSecondary`) then `Set a status` (`callout`, `textPrimary`, underlined at 50 %, as `InlineLink`): one `Button`, one line, min height 44 |
| Paused | `Your status is set. Change it` (same styling, `Change it` underlined) |
| Action | closure; nil in PR 2 until the status sheet exists: then the control is not drawn and VoiceOver has five elements |
| AX3 | wraps to as many lines as needed; padding scales with `@ScaledMetric(relativeTo: .callout)` as `GaugeNoteLink` |
| VoiceOver | `Feeling off? Set a status.` `isButton`; paused: `Your status is set. Change it.` |

## 7. MacroMark and OutlineTag (new primitives)
`MacroMark`: 8 pt scaled with `.caption` (max 14), `textPrimary`; protein = filled square (1 pt radius), carbohydrate =
ring (1.5 pt stroke), fat = filled disc. Hidden from VoiceOver. Previews: three marks at default and AX3.
`OutlineTag`: as §4.2; never a button; hidden hit area none. Previews: both fuel tags, German, AX3 (wraps, never cut).

## 8. GuardrailPanel ("Fuel first")

| Part | Spec |
|---|---|
| Surface | `surfaceRaised` panel inside the card, radius 14 (`CardSpec.radius - 8`), padding 12; no outline, no icon, no tint |
| Content, top to bottom | title `Fuel first` (`headline`, `textPrimary`); `Since Sat 16 Jan` (`caption`, `textSecondary`); label `What changed` (`label`, `textSecondary`) and one `callout` `textPrimary` line per `changed` code (§13.5); label `What brings it back` and the lever sentence from `clears_when` (§13.6) |
| Ink | `textPrimary` and `textSecondary` only (the panel is `surfaceRaised`) |
| Unknown `changed` code | skipped; if none is left the "What changed" label is dropped too |
| Gaps | days: only from `clears_when.days` (`Eat to your plan for 2 days.`); `null` gives `Eat to your plan.` and promises no count |
| AX3 | lines wrap; title, since and groups stacked; panel grows |
| VoiceOver | one element after Fuel: `Fuel first. Since Saturday 16 January. {Changes, one sentence each.} What brings it back: {lever sentence}.` |

## 9. ReasonRow

| Part | Spec |
|---|---|
| Title / value / unit | title `label` `textSecondary`; value `ryftNumber` 24 Light + unit `caption` `textTertiary` (`Load this week` / `810`; `Recovery` / `72` `of 100`) |
| Ruler | `RulerScale(size: .compact, labels: [])` (the regular one is too tall for a list row; 18 pt tick row). `range`: `0...100` for `score` (needle only; no band: the wire has no usual); `0...nice(max(value, usual) × 1.25)` for `load_weekly` (nice = next 100), `zone: usual...usual` (one tick), needle at `value`, `zoneStyle .standard`. **No ruler** for `kcal_per_day` and `kcal_per_kg_ffm` (no reference on the wire). |
| Caption | `Your usual 600` (`caption`, `textSecondary`), and for `estimated` a second line: why (§13.4) |
| Unit text | recovery `of 100`; load none; `kcal a day`; `kcal per kg fat-free mass` |
| Days | `over 3 days` appended to the caption when `days` is set (plural) |

| State | Trigger | Shows |
|---|---|---|
| Measured | `quality measured` | as above |
| Estimated | `quality estimated` | plus one line: `Estimated from your morning check-in.` or `Estimated while your baseline builds: night 4 of 7.` (§13.4) |
| Plus: ask | the caller passes `onAsk` (Plus only) | a last line, `Ask about this` (`ryftLink`, 44 pt). Not in the free sheet. |

Example: `Load this week 810 · your usual 600` (value large, "Your usual 600" beneath the ruler).
AX3: title above value; the compact ruler keeps its height; captions wrap.
VoiceOver, one element: `{Title}. {value} {unit}. {Your usual 600.} {Direction.} {Estimated line.}` where direction is
spoken only from the code (`load_above_usual` gives "Above your usual."), never computed. Recovery: `Recovery. 52 of 100, moderate. Estimated from your morning check-in.`
(band word from the code: `recovery_high / _medium / _low`). Plus adds a custom action `Ask about this`.

## 10. CoachRow

One component, three slices. Neutral tile look (`NeutralTile` anatomy: radius 22, padding 14 / 16 / 12, `surface`),
not a `GlowTile`. The whole tile is a button.

| Part | Spec |
|---|---|
| Kicker | `Today's brief · Ease` (`label`, `textSecondary`); stale: `From yesterday · Sun 17 Jan`. Trailing `chevron.right` (small, `textSecondary`). |
| Fitness | value `6.7–10.7` + `of 21`; compact ruler (no labels) with the strain band, no needle (Today's strain is on its own tile); no caption |
| Nutrition | value `2,900` + `kcal`; one line of three `MacroMark` + value (`182 g`), wraps; tag if `deficit` is halved or paused |
| Sleep | value `21:15–21:45`; compact ruler 21:00–00:00 with the sleep band; caption `Need 8:15 · wake 06:30` |

| State | Trigger | Shows |
|---|---|---|
| Normal | brief with the slice's data | as above |
| Stale | `stale` | dated kicker, nothing greyed |
| Slice empty | `train.strain_target`, `fuel`, or `recover` null | value `–`, pending ruler, the row's no-range / no-plan / no-window caption from §4 |
| Brief absent | flag off or `404` | the view is not drawn |

Opens the Why sheet scrolled to its section (Fitness to Training, Nutrition to Fuel, Sleep to Recovery).
AX3: kicker, then value, then ruler and caption, each on its own line; tile grows.
VoiceOver, one element, `isButton`, hint `Opens how today was decided`: `Today's brief, Ease. Strain range 6.7 to 10.7 of 21.`
(Nutrition: `Fuel plan 2,900 kilocalories. Protein 182 grams, carbohydrate 398 grams, fat 64 grams.` Sleep: `Sleep window 21:15 to 21:45. Need 8 hours 15 minutes, wake at 06:30.`)

## 11. Plus components (built, previewed, not shown by anything yet)

### 11.1 NoteBlock
| Part | Spec |
|---|---|
| Shape | a 24 pt hairline rule (1 pt, `textTertiary`), 6 under it the label, 8 under the label the paragraph indented 12 from the rule's left edge. No icon, no colour, no tint, no card of its own (it sits inside the card or on the screen ground). |
| Label | `Written by AI from your numbers` (`label` 13, `textTertiary` on `surface`: 4.5:1) |
| Paragraph | `callout`, `textSecondary` (softer than `textPrimary`); numbers in it are `NumberChip`s, laid out by a wrapping `Layout`; the paragraph is one VoiceOver element (chips hidden) |
| Fresh | label alone |
| From yesterday | label and date: `Written by AI from your numbers · Sun 17 Jan` |
| Standard answer (medical fixed answer) | same block, label `RYFT's standard answer · not written by AI` |
| Unavailable | no block, no placeholder, no spinner. The card is complete without it. |
| Consent off | one line `Add a short note written by AI from your numbers` and a `Toggle` styled `RyftToggleStyle` (row min 44); on change calls the closure; this row exists only for Plus accounts |
| Arriving | 250 ms opacity, none under Reduce Motion |
| VoiceOver | `Written by AI from your numbers. {Paragraph}.` with the custom action `Show where the numbers come from` (opens the Why sheet). Standard answer: `RYFT's standard answer, not written by AI. {Paragraph}.` |
| AX3 | paragraph wraps; chips flow; label wraps |

### 11.2 NumberChip
Inline in a note: the number as served (tabular, `callout`, `textPrimary`) in a capsule with a 1 pt outline, `textPrimary`
at 50 % (as `DotRow`'s missed dot), 8 / 2 padding; visible height about 24. Hit area is 44 pt tall and at least 44 wide
(`contentShape` outset, layout unchanged). Action: opens the Why sheet at the number's section. Not a standalone VoiceOver
element (the note speaks). AX3: wraps with the text; the capsule grows with the type.

### 11.3 ProposalCard
| State | Layout |
|---|---|
| Open | `Card`. Label `Suggested change` (`label`); title (`headline`); a before to after pair: `Now` `22:30` then `→` then `Proposed` `22:00` (values `ryftNumber` 24 Light, labels `caption`); a one-line reason (`callout`, `textSecondary`); two `PillButton(style: .secondary, size: .regular)` side by side, equal width: `Not now` and `Accept`; under them, centred, `Nothing changes until you accept.` (`caption`, `textSecondary`). |
| Accepted | same card, buttons gone: `Accepted · 22:00` and `Undo` (`ryftLink`, 44 pt) |
| Declined | the card is removed by the caller (250 ms opacity, cut under Reduce Motion) |

Two equal outline pills so neither is the nudge. AX1+: pills stack, `Not now` first, `Accept` second, same width.
VoiceOver: card one container: `Suggested change. {Title}. From 22:30 to 22:00. {Reason}.` then each button, then `Nothing changes until you accept.`
Accepted: `Accepted. 22:00.` then `Undo`.

## 12. Strings (keys `coach.*`; English source; German is a proposal for the localization-editor, informal "du")

German for strain and load: the catalog already uses "Belastung" for both; this spec proposes "Belastung" for strain and
"Trainingslast" for load, so a row can tell them apart. Plural keys (`%d days`, `%d day`) use catalog plural variations.

| Key | English | German |
|---|---|---|
| `coach.card.kicker` | Today's brief | Heutiger Überblick |
| `coach.card.kicker.stance` | Today's brief · %@ | Heutiger Überblick · %@ |
| `coach.card.stale.yesterday` | From yesterday · %@ | Von gestern · %@ |
| `coach.card.stale.day` | From %@ | Vom %@ |
| `coach.card.why` | Why | Warum |
| `coach.card.why.hint` | Opens how today was decided | Öffnet, wie der Tag entschieden wurde |
| `coach.stance.build` | Build | Aufbauen |
| `coach.stance.hold` | Hold | Halten |
| `coach.stance.ease` | Ease | Ruhiger |
| `coach.stance.recover` | Recover | Erholen |
| `coach.stance.paused` | Paused | Pausiert |
| `coach.line.recoveryHigh` | Recovery is high. | Deine Erholung ist hoch. |
| `coach.line.recoveryModerate` | Recovery is moderate. | Deine Erholung ist mittel. |
| `coach.line.recoveryLow` | Recovery is low. | Deine Erholung ist niedrig. |
| `coach.line.loadAsUsual` | Your load is as usual. | Deine Trainingslast ist wie üblich. |
| `coach.line.loadAbove` | Your load is above your usual. | Deine Trainingslast liegt über dem Üblichen. |
| `coach.line.loadBelow` | Your load is below your usual. | Deine Trainingslast liegt unter dem Üblichen. |
| `coach.line.fuelLow` (plural) | You've eaten under your plan for %d days. | Du hast seit %d Tagen weniger gegessen als geplant. |
| `coach.line.availability` | Your fuel has been under your plan since %@. | Deine Energiezufuhr liegt seit %@ unter dem Plan. |
| `coach.line.availability.undated` | Your fuel has been under your plan. | Deine Energiezufuhr liegt unter dem Plan. |
| `coach.line.underfueled` | Yesterday's fuel was under your plan. | Gestern lag deine Energiezufuhr unter dem Plan. |
| `coach.line.calibrating` | Your baseline is still building. | Dein Basiswert entsteht noch. |
| `coach.line.noRecovery` | There is no recovery yet today. | Heute gibt es noch keine Erholung. |
| `coach.line.paused` | Paused while your status is set. | Pausiert, solange dein Status gesetzt ist. |
| `coach.line.steady` | A steady day. | Ein gleichmäßiger Tag. |
| `coach.train.label` | Train | Training |
| `coach.train.unit` | of 21 | von 21 |
| `coach.train.below` | %@ so far · below the range | %@ bisher · unter dem Bereich |
| `coach.train.inside` | %@ so far · in the range | %@ bisher · im Bereich |
| `coach.train.above` | %@ so far · above the range | %@ bisher · über dem Bereich |
| `coach.train.notScored` | Not scored yet today | Heute noch nicht bewertet |
| `coach.train.rangeOnly` | Suggested range | Empfohlener Bereich |
| `coach.train.noRange.paused` | No range while your status is set | Kein Bereich, solange dein Status gesetzt ist |
| `coach.train.noRange.recovery` | No range without a recovery yet | Kein Bereich ohne Erholungswert |
| `coach.train.noRange.calibrating` | No range while your baseline builds | Kein Bereich, solange dein Basiswert entsteht |
| `coach.train.noRange` | No range today | Heute kein Bereich |
| `coach.train.a11y.range` | Strain target %1$@ to %2$@ of 21 | Belastungsziel %1$@ bis %2$@ von 21 |
| `coach.fuel.label` | Fuel | Energie |
| `coach.fuel.kcal` | kcal | kcal |
| `coach.macro.protein` | Protein | Protein |
| `coach.macro.carbs` | Carbs | Kohlenhydrate |
| `coach.macro.fat` | Fat | Fett |
| `coach.fuel.delta` | %@ kcal vs yesterday's plan | %@ kcal gegenüber dem gestrigen Plan |
| `coach.fuel.tag.paused` | Deficit paused today | Defizit heute pausiert |
| `coach.fuel.tag.halved` | Deficit halved today | Defizit heute halbiert |
| `coach.fuel.notCounted` | Fuel counts once 2 of your last 3 days are logged. | Energie zählt, sobald 2 deiner letzten 3 Tage erfasst sind. |
| `coach.fuel.noPlan` | No fuel plan yet | Noch kein Energieplan |
| `coach.fuel.noPlan.add` | Add %@ to get fuel targets. | Ergänze %@, um Energieziele zu sehen. |
| `coach.fuel.noPlan.consent` | Allow nutrition data to get fuel targets. | Erlaube Ernährungsdaten, um Energieziele zu sehen. |
| `coach.fuel.setup` | Set up | Einrichten |
| `coach.setup.goal` | your goal | dein Ziel |
| `coach.setup.height` | your height | deine Größe |
| `coach.setup.weight` | your weight | dein Gewicht |
| `coach.setup.birthYear` | your birth year | dein Geburtsjahr |
| `coach.setup.nutritionAccess` | nutrition access | den Zugang zur Ernährung |
| `coach.recover.label` | Recover | Erholung |
| `coach.recover.need` | Need %1$@ · wake %2$@ | Bedarf %1$@ · Aufwachen %2$@ |
| `coach.recover.none` | No sleep window yet | Noch kein Schlaffenster |
| `coach.recover.none.why` | It appears once RYFT knows your usual wake time. | Es erscheint, sobald RYFT deine übliche Aufwachzeit kennt. |
| `coach.confidence.training` | Training | Training |
| `coach.confidence.recovery` | Recovery | Erholung |
| `coach.confidence.fuel` | Fuel | Energie |
| `coach.confidence.measured` | measured | gemessen |
| `coach.confidence.estimated` | estimated | geschätzt |
| `coach.confidence.missing` | missing | fehlt |
| `coach.confidence.item` | %1$@ %2$@ | %1$@ %2$@ |
| `coach.confidence.a11y` | Confidence | Konfidenz |
| `coach.confidence.baseline.a11y` | Baseline building: load day %1$d of %2$d, night %3$d of %4$d. | Basiswert entsteht: Trainingslast Tag %1$d von %2$d, Nacht %3$d von %4$d. |
| `coach.progress.load` | Load | Trainingslast |
| `coach.progress.nights` | Nights | Nächte |
| `coach.status.prompt` | Feeling off? | Nicht fit? |
| `coach.status.action` | Set a status | Status setzen |
| `coach.status.paused` | Your status is set. Change it | Dein Status ist gesetzt. Ändern |
| `coach.guardrail.title` | Fuel first | Energie zuerst |
| `coach.guardrail.since` | Since %@ | Seit %@ |
| `coach.guardrail.changed` | What changed | Was sich geändert hat |
| `coach.guardrail.clears` | What brings it back | Was es zurückbringt |
| `coach.guardrail.targetCapped` | Today's range is the lighter one. | Der Bereich heute ist der leichtere. |
| `coach.guardrail.deficitPaused` | Your deficit is paused. | Dein Defizit ist pausiert. |
| `coach.guardrail.energyRaised` | Your energy target is raised. | Dein Energieziel ist erhöht. |
| `coach.guardrail.carbFloor` | Carbohydrate has a minimum today. | Kohlenhydrate haben heute ein Minimum. |
| `coach.lever.eatToPlan` | Eat to your plan. | Iss nach Plan. |
| `coach.lever.eatToPlan.days` (plural) | Eat to your plan for %d days. | Iss %d Tage lang nach Plan. |
| `coach.lever.sleepWindow` | Keep to your sleep window tonight: %1$@–%2$@. | Halte dich heute Nacht an dein Schlaffenster: %1$@–%2$@. |
| `coach.lever.sleepWindow.plain` | Keep to your sleep window tonight. | Halte dich heute Nacht an dein Schlaffenster. |
| `coach.lever.easyDay` | Keep today easy. | Halte den Tag locker. |
| `coach.lever.checkIn` | Do your morning check-in. | Mach deinen Morgen-Check-in. |
| `coach.lever.checkIn.action` | Check in | Check-in |
| `coach.reason.title.recovery` | Recovery | Erholung |
| `coach.reason.title.load` | Load this week | Trainingslast diese Woche |
| `coach.reason.title.fuelLow` | Intake against plan | Zufuhr gegenüber Plan |
| `coach.reason.title.availability` | Fuel available | Verfügbare Energie |
| `coach.reason.title.underfueled` | Yesterday against plan | Gestern gegenüber Plan |
| `coach.reason.unit.score` | of 100 | von 100 |
| `coach.reason.unit.kcalPerDay` | kcal a day | kcal pro Tag |
| `coach.reason.unit.kcalPerKg` | kcal per kg fat-free mass | kcal pro kg fettfreier Masse |
| `coach.reason.usual` | Your usual %@ | Dein üblicher Wert %@ |
| `coach.reason.days` (plural) | over %d days | über %d Tage |
| `coach.reason.above` | Above your usual. | Über dem Üblichen. |
| `coach.reason.below` | Below your usual. | Unter dem Üblichen. |
| `coach.reason.band.high` | high | hoch |
| `coach.reason.band.moderate` | moderate | mittel |
| `coach.reason.band.low` | low | niedrig |
| `coach.reason.estimated.checkIn` | Estimated from your morning check-in. | Geschätzt aus deinem Morgen-Check-in. |
| `coach.reason.estimated.baseline` | Estimated while your baseline builds: night %1$d of %2$d. | Geschätzt, solange dein Basiswert entsteht: Nacht %1$d von %2$d. |
| `coach.reason.estimated` | Estimated. | Geschätzt. |
| `coach.reason.ask` | Ask about this | Dazu fragen |
| `coach.row.fitness` | Strain range | Belastungsbereich |
| `coach.row.nutrition` | Fuel plan | Energieplan |
| `coach.row.sleep` | Sleep window | Schlaffenster |
| `coach.note.label` | Written by AI from your numbers | Von KI aus deinen Zahlen geschrieben |
| `coach.note.label.dated` | Written by AI from your numbers · %@ | Von KI aus deinen Zahlen geschrieben · %@ |
| `coach.note.standard` | RYFT's standard answer · not written by AI | RYFT-Standardantwort · nicht von KI geschrieben |
| `coach.note.consent` | Add a short note written by AI from your numbers | Eine kurze, von KI aus deinen Zahlen geschriebene Notiz hinzufügen |
| `coach.note.chipAction` | Show where the numbers come from | Zeigen, woher die Zahlen kommen |
| `coach.proposal.label` | Suggested change | Vorgeschlagene Änderung |
| `coach.proposal.now` | Now | Jetzt |
| `coach.proposal.next` | Proposed | Vorschlag |
| `coach.proposal.notNow` | Not now | Jetzt nicht |
| `coach.proposal.accept` | Accept | Annehmen |
| `coach.proposal.assurance` | Nothing changes until you accept. | Nichts ändert sich, bis du annimmst. |
| `coach.proposal.accepted` | Accepted · %@ | Angenommen · %@ |
| `coach.proposal.undo` | Undo | Rückgängig |
| `coach.why.title` | How today was decided | Wie der Tag entschieden wurde |
| `coach.why.section.training` | Training | Training |
| `coach.why.section.recovery` | Recovery | Erholung |
| `coach.why.section.fuel` | Fuel | Energie |
| `coach.why.section.yesterday` | Yesterday | Gestern |
| `coach.why.section.levers` | What could change this | Was das ändern könnte |
| `coach.why.status` | Your status is set, so today is paused. | Dein Status ist gesetzt, deshalb ist heute pausiert. |
| `coach.why.missing.recovery` | No recovery yet today. | Heute gibt es noch keine Erholung. |
| `coach.why.yesterday.target` | Target | Ziel |
| `coach.why.yesterday.happened` | What happened | Was passiert ist |
| `coach.why.yesterday.changed` | What that changed today | Was das heute geändert hat |
| `coach.why.yesterday.strain` | Strain %1$@ · range %2$@ | Belastung %1$@ · Bereich %2$@ |
| `coach.why.yesterday.energy` | %1$@ of %2$@ kcal | %1$@ von %2$@ kcal |
| `coach.why.yesterday.energyPlanOnly` | Nothing logged · plan %@ kcal | Nichts erfasst · Plan %@ kcal |
| `coach.why.yesterday.stance` | It said %@ | Es lautete: %@ |
| `coach.why.link` | How RYFT scores | So bewertet RYFT |
| `coach.why.close` | Close | Schließen |

(The remaining mapping strings, shift, effect, deficit, delta and signal lines, are keyed in §13 with the code they belong to.)

## 13. Contract code to English line (and key)

All codes are open: an unknown one is skipped (reasons, levers, effects, shifts, changed, signals), shows like `hold`
(stance), shows plan numbers with no label (`deficit`, `session_class`), or is treated as missing (`quality`, pillar
`confidence`) or as `incomplete` (`setup.state`). German in the catalog by the localization-editor; keys below.

### 13.1 Stance
`build`, `hold`, `ease`, `recover`, `paused`: `coach.stance.*` (§12).

### 13.2 `reasons[].code` to the card's line and the Why sheet row
| Code (pillar) | Card line (`coach.line.*`) | Why-sheet row |
|---|---|---|
| `recovery_high` (recovery) | `recoveryHigh` | ReasonRow `Recovery`, value, `of 100`, band word high |
| `recovery_medium` | `recoveryModerate` | same, moderate |
| `recovery_low` | `recoveryLow` | same, low |
| `load_above_usual` (training) | `loadAbove` | ReasonRow `Load this week`, value, `Your usual {usual}`, `Above your usual.` |
| `load_below_usual` | `loadBelow` | same, `Below your usual.` |
| `fuel_low` (fuel) | `fuelLow` with `days` | ReasonRow `Intake against plan`, value (signed kcal a day), `over {days} days` |
| `availability_yellow`, `availability_red` | `availability` / `availability.undated` | ReasonRow `Fuel available`, value, `kcal per kg fat-free mass` |
| `underfueled_yesterday` | `underfueled` | ReasonRow `Yesterday against plan`, value, `kcal a day`, `over 1 day` omitted |
| `status_sick`, `status_injured`, `status_travelling`, `status_on_break` (null) | `paused` (via stance) | one line `coach.why.status`; the status word is never shown here |

Reason value `quality`: `measured` / `estimated` (ReasonRow §9); `missing` is not served as a reason; unknown is treated as estimated.

### 13.3 `train.shift`
| Code | English (Training section, one line each) | Key |
|---|---|---|
| `load_above_usual` | Your range is lower because your load is above your usual. | `coach.shift.loadAbove` |
| `load_below_usual` | Your range is higher because your load is below your usual. | `coach.shift.loadBelow` |
| `fuel_low` | Your range is lower because you've eaten under your plan. | `coach.shift.fuelLow` |
| `availability_red` | Your range is capped at the lighter one. | `coach.shift.availabilityRed` |

### 13.4 `confidence` and `quality`
| Value | Mark | Word |
|---|---|---|
| `measured` | filled | measured |
| `estimated` | half | estimated |
| `missing`, unknown | empty ring | missing |

`overall` (`high / medium / low`) has no string: it is not shown. Estimated-why for a recovery reason (heuristic, gap G2):
`calibration != nil` and `nights < nights_needed` gives `coach.reason.estimated.baseline`; else `coach.reason.estimated.checkIn`;
any other estimated reason gives `coach.reason.estimated`.

### 13.5 `fuel.deficit`, `deficit_reason`, `guardrails[].changed`
| Value | English | Key |
|---|---|---|
| `deficit paused` | tag `Deficit paused today` | `coach.fuel.tag.paused` |
| `deficit loosened` | tag `Deficit halved today` | `coach.fuel.tag.halved` |
| `deficit active`, `none`, unknown | no tag | |
| reason `signals`, paused | Your deficit is paused today because {signals}. | `coach.deficit.paused.signals` |
| reason `signals`, loosened | Your deficit is halved today because {signals}. | `coach.deficit.halved.signals` |
| reason `availability` | Your deficit is paused because your fuel has run under your plan. | `coach.deficit.availability` |
| reason `race_window` | Your deficit is paused around your race. | `coach.deficit.raceWindow` |
| reason `macro_floors` | Your deficit is paused to keep protein and fat at their minimums. | `coach.deficit.macroFloors` |
| reason `rapid_weight_loss` | Your deficit is paused after a fast drop in weight. | `coach.deficit.rapidWeightLoss` |
| reason `protective`, unknown | Your plan pauses the deficit today. | `coach.deficit.other` |
| signal `load_above_usual` | your load is above your usual | `coach.signal.loadAbove` |
| signal `recovery_low` | your recovery is low | `coach.signal.recoveryLow` |
| signal `fuel_low` | you've eaten under your plan | `coach.signal.fuelLow` |

`{signals}` is the served `deficit_signals` in served order, joined with the locale's list "and" (`ListFormatStyle`).
German: `coach.deficit.*.signals` ends the clause with the verb, and each `coach.signal.*` is verb-final ("deine
Trainingslast über dem Üblichen liegt", "du weniger gegessen hast als geplant").
`guardrails[].changed`: `target_capped`, `deficit_paused`, `energy_raised`, `carb_floor` give `coach.guardrail.targetCapped / deficitPaused / energyRaised / carbFloor` (§12).
`fuel.delta.reason` (Why sheet, Fuel): `Plan {+250} kcal on yesterday's, because {reason}.` (`coach.delta.line`); reasons
`deficit_paused` your deficit is paused, `deficit_loosened` your deficit is halved, `deficit_resumed` your deficit is back,
`session_class` today's session or range sets the carbohydrate, `race_window` your race is close; `other` and unknown use
`Plan {+250} kcal on yesterday's.` (`coach.delta.line.plain`). Keys `coach.delta.reason.*`.

### 13.6 `levers[].code` and `guardrails[].clears_when`
`eat_to_plan` (`days`) to `coach.lever.eatToPlan(.days)`; `sleep_window` to `coach.lever.sleepWindow` (with the window) or
`.plain` (when `recover` is null); `easy_day` to `coach.lever.easyDay`; `check_in` to `coach.lever.checkIn`, with the one
action `coach.lever.checkIn.action` only where a closure exists. The same sentences serve `clears_when`. Behaviours only.

### 13.7 `setup` and the no-plan line
`state ready`: no setup line. `not_started`, `incomplete`, unknown: Fuel shows `No fuel plan yet` and, from `missing` in served order
(unknown codes dropped, `consent` handled apart): `Add your goal, your height and your weight to get fuel targets.`
(list via `ListFormatStyle`). If `missing` holds `consent`, the line is `coach.fuel.noPlan.consent` (it replaces the list). Keys `coach.setup.*`.

### 13.8 `yesterday.effect` and fields
| Code | English | Key |
|---|---|---|
| `target_lowered` | Today's range is lower. | `coach.effect.targetLowered` |
| `target_raised` | Today's range is higher. | `coach.effect.targetRaised` |
| `deficit_paused` | Today's deficit is paused. | `coach.effect.deficitPaused` |
| `deficit_loosened` | Today's deficit is halved. | `coach.effect.deficitLoosened` |
| `carbs_raised` | Today has more carbohydrate. | `coach.effect.carbsRaised` |

An empty `effect` shows no "what that changed" block (it may mean no log row, not "nothing changed"). Fields: `strain` and
`strain_target` give `Strain 15.8 · range 10.6–14.6`; `energy_kcal` and `energy_target_kcal` give `2,010 of 2,650 kcal`, or
`Nothing logged · plan 2,420 kcal` when only the target exists (fixture 6); `stance` gives `It said Hold`. A null part is omitted, never `0`.

German strings for §13 follow the same pattern as §12 and go to the localization-editor with the keys above.

## 14. Why sheet ("How today was decided"), for PR 2

| Part | Spec |
|---|---|
| Frame | `SheetFrame(Text("How today was decided"), closeLabel: Text("Close"))`, large detent (`SheetFrameSpec.detents`), grabber visible, close circle. `background` ground. |
| Order | Status line (paused only), stale line (stale only), then sections **Training**, **Recovery**, **Fuel**, then **Yesterday**, then **What could change this**, then the link `How RYFT scores` (`ryftLink`, 44 pt, to the existing scoring explainer). |
| Section | `GroupTitle` (13, `textTertiary`) with the pillar's `ConfidenceMark` and word at its trailing edge; under it a `Card` whose rows are separated by `separator` hairlines. A header trait for VoiceOver. |
| Training | the range (value as in the card, `Suggested range` caption), then `train.shift` lines (§13.3), then the `ReasonRow`s with pillar `training`. Calibrating: the two progress `TickRow`s. |
| Recovery | `ReasonRow`s with pillar `recovery`; missing: `coach.why.missing.recovery` and the `check_in` lever line. |
| Fuel | the deficit sentence (§13.5), the delta line, the `ReasonRow`s with pillar `fuel`; the guardrail's `changed` lines; missing: the not-counted line. No plan: the no-plan line. |
| Yesterday | three small blocks: Target, What happened, What that changed (§13.8). Omitted when `yesterday` is null. |
| What could change this | one line per `levers` entry (§13.6), at most two; omitted when `[]` (and always for `paused`). Nothing else: no advice beyond the contract. |
| Opening at a section | `ScrollViewReader` anchors `training`, `recovery`, `fuel`; no scroll animation under Reduce Motion. |
| AX3 | single column, `ReasonRow`s as §9, sections keep their order, the link wraps and keeps 44 pt. |
| VoiceOver | header, then each section as a heading followed by its rows, `Yesterday`, levers, link. Each `ReasonRow` one element. |
| States | stale: dated line on top, nothing greyed; calibrating: progress rows in Training; consent missing: Fuel section shows the consent line; paused: status line first, no levers. |

## 15. Gaps in the contract (for the architect to file)

| # | Gap | Effect now | Ask |
|---|---|---|---|
| G1 | No "strain so far" in the brief | The needle comes from Today's score read; stale brief has none (D4) | None needed, noted so the owner knows the Train needle is two reads |
| G2 | No source for an `estimated` recovery (check-in vs short baseline) | The why line is a heuristic from `calibration.nights` (§13.4) and can be wrong on a day the baseline is short and the user checked in | `reasons[].source` (`checkin`, `short_history`) |
| G3 | `usual` is one number | ReasonRow's band is one tick (D6); no ruler for score, kcal, availability | `usual_low` / `usual_high` (or a band) on `reasons[]`; optional `scale` min / max |
| G4 | `fuel` `missing` has two causes (nothing logged, or fewer than 2 credible days) | The copy states the rule ("2 of your last 3 days") instead of "nothing logged" | `fuel_days` / `fuel_days_needed` like `calibration` |
| G5 | No note, no consent flag for notes, no proposal shape | Plus components take display values only | C1's contract |
| G6 | No display name for a status | Paused copy says "status" only; the sheet owns the names | Step 3 |
| G7 | `levers[].check_in` and `eat_to_plan` have no deep link | Lines are text; one `Check in` link where a closure exists | None, app side |
| G8 | `session_class` is not shown | Not part of the card or the sheet in this scope | None |
| G9 | `recover` times are local `HH:MM` strings with no date | A window past midnight is placed after 21:00 on the same ruler; the mapper converts from the account's timezone | Confirm account timezone equals the device's (or send an offset) |

## 16. Previews to build (T3 checklist)

| Component | Previews (dark; each also AX3; those marked G also German) |
|---|---|
| `BriefCard` | Build (Mara), Ease (Jonas) G, Hold calibrating (3) G, No recovery (9), No food logged (6), Stale (8), Paused (4) G, Guardrail (5) G, Not set up (7), Plus note, Plus consent off |
| `BriefRow` | Train: below, inside, above, not scored, stale, no range (paused, no recovery, calibrating, other); Fuel: plan, halved tag, paused tag, nothing counted, no plan G; Recover: window, none |
| `PillarConfidenceLine` | Mara, Jonas, calibrating with progress G |
| `MacroMark`, `OutlineTag`, `BriefStatusControl` | default, paused, AX3, G |
| `GuardrailPanel` | fixture 5 G, with `days: 2`, unknown `changed` only |
| `ReasonRow` | measured (load 810 / 600), recovery estimated (52), fuel (-640 over 3 days, no ruler), Plus with ask |
| `CoachRow` | fitness, nutrition, sleep for Mara and Jonas; stale; empty slice |
| `NoteBlock`, `NumberChip`, `ProposalCard` | all states in §11 |
