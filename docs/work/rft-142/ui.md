# RYFT Age: UI and copy (RFT-142)

Ticket RFT-142, before the app's PR 2. Science and data: `../docs/work/2026-11-18-ryft-age/science-and-data.md`
(read as the project doc `docs/RYFT_AGE.md`, sections 1, 4, 5, 6 and 8). Chart rules: `docs/CHART_STYLE.md`. Dark only:
ADR 0016. Model for this file: `docs/work/2026-11-22-notifications/ui.md`. `GET /v1/age` is not in `API.md` yet, so this
spec names content, never fields; what the screen needs from the contract is in `docs/API_REQUESTS.md` (RA1 to RA8).
Spec, drafts and two primitives: no feature view here. The ios-developer builds the screen in PR 2; the
localization-editor checks all copy and writes the German.

Drafts (HTML with the Nocturne tokens, system font as a stand-in for Satoshi; they show hierarchy and copy, not pixels):

| Draft | Shows |
|---|---|
| `shots/draft-01-insights-card.png` | The entry card on Insights, full, and its other states (medium, low, preliminary, both locked, stale, loading) |
| `shots/draft-02-age-full-mara.png` | The screen, full, confidence high (Mara) |
| `shots/draft-03-age-medium-jonas.png` | The screen at medium confidence (Jonas): estimated rows, no fitness row, three options |
| `shots/draft-04-age-low.png` | Low confidence (Jonas without a watch) |
| `shots/draft-05-age-preliminary.png` | Preliminary (Mara after three valid weeks) |
| `shots/draft-06-age-locked.png` | Locked: short history, and no birth year |
| `shots/draft-07-sheet-how.png` | The sheet "How this is calculated" |
| `shots/draft-08-age-full-ax3.png` | The full screen at AX3 |
| `shots/draft-09-loading-stale.png` | Loading (outline) and offline or stale |

Sources: `shots/mock-*.html`, one per draft.

**Conventions of this file.** In the catalog every number-and-unit pair is joined by a no-break space (U+00A0); here
they are typed with a plain space. House style is the English text as the key, so the "Id" column is a handle for this
spec and for the string's `comment:`. Numbers are formatted for the region ("26.4", German "26,4"); a range is written
with an en dash and spoken with "to". **DE** in a table marks a string the localization-editor must check in German
for length or grammar (§8.4).

**Not read.** `../docs/briefs/2026-11-30-ryft-age-app.md` and the parent repository's copy of the science file were not
reachable from the session that wrote this. Where the app brief says something else, the brief wins and this file is
corrected.

---

## 0. The five decisions (read this first)

| # | Question | Decision | Why |
|---|---|---|---|
| 1 | The hero | The age to one decimal is the screen's one dot numeral. Calendar age stands beside it in Light digits. The difference in words is the line under it, then the range and the confidence. Below that a ruler centred on calendar age: the range is the band, the Volt needle is the age. From AX1 the numeral is Light digits (`DotNumeral` does this itself) | The number is the answer, and a ruler shows a distance from a known point better than a second number can. `DotNumeral` already draws "." and "," (`DotGlyphs.table`), so nothing changes there |
| 2 | Younger and older | By word and by position. **Younger is left on every horizontal scale and down in the chart**: the smaller number. Never green and red, never a minus sign as the only cue | It is the number line as the ruler prints it (21 … 31 … 41), so the ruler, the bars and the chart need no flipped axis, and no position says "good" |
| 3 | Colour | No fourth hue. Rows are neutral. A metric colour appears only as the `LegendMark` at a row's leading edge: recovery for resting heart rate; strain for steps, zone minutes and cardio fitness; sleep for sleep and sleep regularity. Volt is the ruler's needle and nothing else. **No glow tile**, on the screen or on the entry card | A glow tile is filled with one metric's colour, and the age belongs to all three; a glow in any hue would say the age is that metric's. "At most one" allows none |
| 4 | Low confidence | The age and its numeral stay exactly as they are. Three things change: the confidence line is written in `textPrimary` with its reason; the block "Not counted yet" comes first, before "What counts", with what would add each input; the trend moves below the rows. The range band is wider because the data says so. Nothing is dimmed | Greying says "broken". The screen works; it knows less. So it says what it does not know, first, in words |
| 5 | The entry card on Insights | A neutral card after the insight cards and tile, before "Habits": a new block between `.more` and `.behaviors` in `InsightsLayout` | The top of Insights is for what is new today. The age moves over weeks, so it leads the standing part of the page. Insights already has its glow tile |

---

## 1. Purpose and hierarchy

**Purpose.** RYFT Age is the calendar age plus or minus the years that habits and fitness are worth, by a published
formula. The screen makes three things plain at a glance: the age, why (the years each input adds or takes away) and how
sure RYFT is. It is a comparison on a scale of years. It is not a diagnosis and not a prediction, and no string says so
by accident (§8.3).

**The eye sees:**

1. **The age** against calendar age: the dot numeral, "31" beside it, and "4.6 years younger than your calendar age".
2. **How sure**: the range and one word, attached to the number, and the ruler that draws both.
3. **Why**: one row per input with its years, summed in the last row to the difference at the top.

The trend, the options, the chart and the explanation come after and can be scrolled to.

### 1.1 Structure (top to bottom)

```
PushedHeader   ‹   RYFT Age   (i)                      (i) opens the sheet
Hero           RYFT Age [· preliminary]        Calendar age
               [dot numeral 26.4]                        31
               4.6 years younger than your calendar age
               Range 25.9–26.8
               Confidence high[: reason]
               ● 6 measured                             ConfidenceLine
               [3 of 5 weeks ●●●○○ …]                   preliminary only
               [From 27 Nov. You're offline. Try again] stale only
               RulerScale  21 · younger · 31 · older · 41
[Not counted yet]   rows of inputs that are not counted  low confidence: here; otherwise inside "What counts"
Trend          one sentence                             not while preliminary; below the rows at low confidence
What counts    one row per input, then "Together"
If one thing changed   up to three options + one note   only when the server sends options
Last 12 weeks  TrendChart                               not while preliminary
How this is calculated ›                                row, opens the sheet
               the one-sentence explanation, model version and window
```

The page is a `SubpageScaffold` with a `PushedHeader`, pushed from the entry card. Sections are 28 apart
(`sectionSpacing` 24 plus the label's leading); a section label is `ryftLabelStyle()` with the header trait.

### 1.2 The hero

- **Numeral:** `DotNumeral(text, placeholder: "00.0")`, the caller formats to one decimal with the region's separator.
  One per screen; the entry card on Insights uses Light digits (`numberLarge`).
- **Calendar age:** label "Calendar age" (`label`, `textSecondary`) over the age in `metric` (26 Light), trailing,
  bottom-aligned with the numeral. From AX1 it becomes the line "Calendar age 31" under the difference.
- **Difference:** `headline` (17 Medium), `textPrimary`. It may take two lines (German does).
- **Range, then confidence:** `label` (13), `textSecondary`, one line each. At low confidence both are `textPrimary`.
- **`ConfidenceLine`:** one item per quality that occurs, as counts: "3 measured", "2 estimated", "2 missing" (§7.1).
- **Ruler:** `RulerScale(range: (calendar − 10)...(calendar + 10), value: age, zone: lo...hi, zoneStyle: .standard,
  tickCount: RulerScale.Ticks.today, labels: ["21", "younger", "31", "older", "41"])`. 61 ticks over 20 years: three
  ticks a year. When the age or an end of its range is more than 10 years from calendar age the range is ± 15 (two ticks
  a year). `needleFraction` already clamps, so a needle never leaves the scale. From AX1 `RulerLabels` keeps the two end
  labels; the words are in the difference line and in the ruler's VoiceOver value.

---

## 2. States

### 2.1 Page-level states

| State | Trigger | What shows | Copy |
|---|---|---|---|
| **Full** | Five or more valid weeks | Everything in §1.1 | §3 |
| **Preliminary** | Two to four valid weeks | Label "RYFT Age · preliminary"; the hero with its wider range; confidence at most medium; a progress card (weeks as dots, the same marks as `DotRow`: full and outline) with the weeks to full; rows; no trend; no chart | "3 of 5 weeks" · "Two more weeks until your full RYFT Age. Until then the range is wider and there is no trend." |
| **Locked: short history** | Fewer than two valid weeks | No numeral and no placeholder number anywhere. A title, what is needed, progress (weeks, and complete days this week), what the user will see, the sheet row | "Starts after two weeks" · "RYFT Age needs two weeks with at least two complete days each. A complete day has steps and a night of sleep." · "Weeks · 1 of 2" · "This week · 1 of 2 complete days" |
| **Locked: no birth year** | No birth year on the account | Title, one sentence, one `PillButton`, what the user will see, the sheet row | "Add your birth year" · "RYFT Age starts from your calendar age, so it needs the year you were born." · button "Add birth year" (opens Profile → You) |
| **Loading** | First read, nothing cached | The page's outline: `DotNumeral(nil, placeholder: "00.0")`, a `PlaceholderOutline` for the ruler and `PlaceholderRow`s for the rows. No spinner | "Loading your RYFT Age…" (said once; the outlines are hidden from VoiceOver) |
| **Offline or stale** | The read failed and a copy exists | The last age, complete and not dimmed, with one dated line between the confidence line and the ruler, and "Try again" (44 pt) | "From 27 Nov. You're offline." / "From 27 Nov. Couldn't update." · "Try again" |
| **Failed, no copy** | The read failed and nothing is cached | `StatusViews`' failure block as on other subpages, with the request id in Details | existing strings |
| **Under 18, or flag off** | The server says so (RA7) | Nothing anywhere: no card on Insights, no gap where it would be, no route, no placeholder | none |

Low confidence is not a page state. It is the full (or preliminary) page with the changes of decision 4.

### 2.2 Row states

A row is one input: `LegendMark`, name, years in words, value, `SignedYearsBar`, then one `ConfidenceLine` item with the
`SourceBadge`.

| State | Trigger | Years | Bar | Line under the bar |
|---|---|---|---|---|
| **Measured** | quality measured, state ok | "0.6 years younger" | solid | ● "measured" + badge with the source's name ("Apple Watch", "Garmin", "iPhone") |
| **Zero** | the years read 0.0 | "0.0 years" | centre line only | as its quality |
| **Estimated** | quality estimated | "0.0 years", "1.1 years older" | outline | ○ "estimated from your morning check-in" (sleep) / "estimated from your morning check-ins" (regularity); no badge, the sentence names the source |
| **Limited** | state limited (zone minutes with thin daytime heart rate) | the years | solid | ● "measured" + badge, then the note "Little heart-rate data by day. The real value may be better." |
| **Not counted** | quality missing, a core input | "Not counted" (`textPrimary`, no number) | dashed track, no bar | – "Not counted. Wear your watch by day to add your resting heart rate." / "Not counted. Zone minutes need your heart rate by day." No value line |
| **No fitness** | cardio fitness is not in the result | "Not counted" (`textSecondary`) | none | "Add your sex and weight to count your VO₂max." and the link "Open Profile" (44 pt, opens Profile → You) |
| **Regularity absent** | sleep regularity is not in the result | no row | | |
| **Together** | always, last | "4.6 years younger" | none | label "Together", `textSecondary` |

- The rows' years, as shown, sum to the difference at the top (RA2). "Together" makes that checkable.
- One scale for all bars of the screen: `SignedYearsBarSpec.scale(for:)`, the largest value rounded up to a whole
  year, at least 3.
- Order: resting heart rate, steps, sleep, zone minutes, cardio fitness, sleep regularity; the fitness action last
  among the rows. At low confidence the not-counted rows leave this card for "Not counted yet" above it.
- The reason an input is missing decides the sentence, so it must come as a code (RA3). The two sentences above are the
  brief's; a reason without a sentence falls back to "Not counted." alone.

---

## 3. Copy

Number first, then the sentence. Years and behaviours. Never a disease, "risk", "diagnosis", "biological age" or a
promise of a longer life. The name is "RYFT Age" in every string. No AI-written text on this screen.

### 3.1 Hero and states

| Id | Text | |
|---|---|---|
| `age.title` | RYFT Age | |
| `age.label.preliminary` | RYFT Age · preliminary | DE |
| `age.calendar` | Calendar age | DE |
| `age.diff.younger` | %@ years younger than your calendar age | DE |
| `age.diff.older` | %@ years older than your calendar age | DE |
| `age.diff.same` | The same as your calendar age | DE |
| `age.range` | Range %1$@–%2$@ | |
| `age.confidence.high` | Confidence high | DE |
| `age.confidence.medium` | Confidence medium: %@ | DE |
| `age.confidence.low` | Confidence low: %@ | DE |
| `age.reason.sleepEstimated` | sleep is estimated from your check-ins | DE |
| `age.reason.preliminary` | %1$lld of %2$lld weeks so far | |
| `age.reason.notCounted.two` | %1$@ and %2$@ are not counted | DE |
| `age.reason.generic` | some inputs are estimated or missing | DE |
| `age.count.measured` / `.estimated` / `.missing` | %lld measured / %lld estimated / %lld missing | DE (plural: "1 fehlt", "2 fehlen") |
| `age.prelim.progress` | %1$lld of %2$lld weeks | |
| `age.prelim.body` | plural: "One more week until your full RYFT Age. …" / "%lld more weeks until your full RYFT Age. Until then the range is wider and there is no trend." | DE |
| `age.locked.title` | Starts after two weeks | DE |
| `age.locked.body` | RYFT Age needs two weeks with at least two complete days each. A complete day has steps and a night of sleep. | DE |
| `age.locked.weeks` / `age.locked.days` | Weeks · %1$lld of %2$lld / This week · %1$lld of %2$lld complete days | DE |
| `age.locked.what` | What you will see | |
| `age.locked.whatBody` | Your calendar age, plus or minus the years your steps, sleep, resting heart rate and zone minutes are worth. Each year traces to one input you can see and change. | DE |
| `age.birth.title` | Add your birth year | |
| `age.birth.body` | RYFT Age starts from your calendar age, so it needs the year you were born. | DE |
| `age.birth.button` | Add birth year | DE |
| `age.loading` | Loading your RYFT Age… | |
| `age.stale.offline` / `age.stale.failed` | From %@. You're offline. / From %@. Couldn't update. | |

`age.confidence.*` take their reason from codes (RA4). With one reason the sentence names it ("sleep is estimated from
your check-ins"); with reasons the app has no sentence for, `age.reason.generic`.

### 3.2 Rows, trend, options, chart

| Id | Text | |
|---|---|---|
| `age.section.notCounted` | Not counted yet | DE |
| `age.section.rows` | What counts | DE |
| `age.input.rhr` / `.steps` / `.sleep` / `.zone` / `.fitness` / `.regularity` | Resting heart rate / Steps / Sleep / Zone minutes / Cardio fitness / Sleep regularity | DE |
| `age.value.rhr` | %@ bpm | |
| `age.value.steps` | %@ a day | DE |
| `age.value.sleep` | %@ h a night | DE |
| `age.value.zone` | %@ a week | |
| `age.value.fitness` | VO₂max %1$@ · expected %2$@ | DE |
| `age.value.regularity` | Midpoint varies by %@ min | DE |
| `age.years.younger` / `.older` / `.zero` | %@ years younger / %@ years older / %@ years | DE |
| `age.row.notCounted` | Not counted | DE |
| `age.row.estimated.sleep` / `.regularity` | estimated from your morning check-in / estimated from your morning check-ins | DE |
| `age.row.limited` | Little heart-rate data by day. The real value may be better. | DE |
| `age.row.missing.rhr` | Not counted. Wear your watch by day to add your resting heart rate. | DE |
| `age.row.missing.zone` | Not counted. Zone minutes need your heart rate by day. | DE |
| `age.row.fitness.add` / `.link` | Add your sex and weight to count your VO₂max. / Open Profile | DE |
| `age.row.together` | Together | DE |
| `age.section.trend` | Trend | |
| `age.trend.younger` / `.older` / `.same` | Last 28 days: %1$@ · %2$@ years younger than your 90 days. / … older … / Last 28 days: %@ · the same as your 90 days. | DE |
| `age.section.options` | If one thing changed | DE |
| `age.option.steps` | If you averaged %@ steps a day | DE |
| `age.option.zone` | If you reached %@ zone minutes a week | DE |
| `age.option.regularity` | If your sleep midpoint varied by %@ minutes or less | DE |
| `age.option.both` | If you did both | DE |
| `age.option.delta` | %@ years younger than now | DE |
| `age.option.spoken` | %1$@, the formula gives %2$@. (VoiceOver: "If you averaged 9,000 steps a day, the formula gives 38.2.") | DE |
| `age.options.note` | The formula with one input moved and everything else as it is. It leaves out what more activity does to your resting heart rate over time. Not a promise. | DE |
| `age.section.chart` | Last 12 weeks | |
| `age.chart.now` | %@ this week | |
| `age.chart.baseline` | calendar age %@ | DE |
| `age.how.row` | How this is calculated | DE |
| `age.explain` | A comparison of your habits and fitness with what is typical for your age, from a published formula. Not a medical assessment. | DE |
| `age.model` | Model v1, published parameters · 90 days to %@ | DE |

- `age.years.zero` is "0.0 years": the number stays, so the row still shows it was counted.
- The option row leads with the resulting age in `metric` (26 Light), then the sentence, then `age.option.delta`. An
  option that makes the age older is not sent (RA6); the app does not draw one.
- "Zone minutes" is this spec's name for the input the science file calls active-zone minutes (§10, question 1).

### 3.3 The sheet "How this is calculated"

`SheetFrame(Text("How this is calculated"))`, large detent, opened by the header's (i) and by the row. Five blocks, each
a label and text; the second is a list on `surfaceRaised`.

| Id | Text |
|---|---|
| `age.how.formula.title` / `.body` | The formula in words / RYFT Age starts at your calendar age. Each input adds or takes away years, depending on how your last 90 days compare with what is typical. The years add up to the difference you see. |
| `age.how.sources.title` | Where each number comes from |
| `age.how.source.rhr` | No years up to 60 bpm, older above · Zhang, Shen, Qi · CMAJ 2016 |
| `age.how.source.steps` | No years at 8,000 a day; counts up to 9,000 · Master et al. · Nature Medicine 2022 |
| `age.how.source.sleep` | No years between 6 and 9 h a night · Daghlas et al. · J Am Coll Cardiol 2019 |
| `age.how.source.zone` | Counts from 115 a week up to 500 · Kany et al. · Circulation 2024; Wei et al. · Eur Heart J 2026 |
| `age.how.source.fitness` | VO₂max against what is expected for your age, sex and weight · Mandsager et al. · JAMA Netw Open 2018 |
| `age.how.source.regularity` | No years while your sleep midpoint varies by 30 min or less · Huang, Mariani, Redline · J Am Coll Cardiol 2020 |
| `age.how.sure.title` / `.body` | How sure it is / The range shows how much your days vary: if your 90 days are drawn again at random, nine in ten results fall inside it. Confidence says how much of the data was measured, how much was estimated and what is missing. |
| `age.how.not.title` / `.body` | What it is not / Not a medical assessment, not a measurement of your body and not a forecast. The studies describe large groups of people. They do not show what one habit does for one person. |
| `age.how.model.title` / `.body` | The model / Model v1, published parameters. The formula is from "Personalized health coaching via coachable health age and counterfactual wearable trajectories" (Lee, Esmaeilpour et al., 2026), a preprint that is not yet peer reviewed. RYFT did not fit or test these numbers on its own users. |
| `age.how.paper` | Read the paper (opens arxiv.org/abs/2611.08568 in the browser) |

All of it is DE. The journal names and the paper's title stay as published. The sentence about the range needs the
scoring-scientist's yes (it paraphrases the 90 % bootstrap). The model line shows the server's model version (RA8), not
a typed "v1".

### 3.4 The entry card on Insights

A neutral `Card`, one button, pushes the screen. Three lines: the label "RYFT Age" with a chevron; the age in
`numberLarge` (34 Light) beside the difference sentence (`callout`); then confidence and range (`caption`).

| State | Line 2 | Line 3 |
|---|---|---|
| Full | 26.4 · "4.6 years younger than your calendar age" | "Confidence high · range 25.9–26.8" |
| Medium | 39.3 · "1.3 years older than your calendar age" | "Confidence medium · range 38.6–40.1" |
| Low | 38.5 · "0.5 years older than your calendar age" | "Confidence low" in `textPrimary`, then "· range …" |
| Preliminary | label "RYFT Age · preliminary"; 28.8 · the sentence | "3 of 5 weeks · range …" |
| Locked: short history | "Starts after two weeks with steps and sleep." | the week dots and "1 of 2 weeks" |
| Locked: no birth year | "Add your birth year to see your RYFT Age." | "Opens Profile → You" (the card opens Profile → You) |
| Stale | as its state | "From 27 Nov · confidence high · range …" |
| Loading | `PlaceholderRow` at the card's height with the label | |
| Under 18, flag off | no card, and the blocks above and below close up | |

The reason for a medium or low confidence is on the screen, not on the card: the card stays three lines.

---

## 4. Interactions

- **Entry card:** one button, the whole card. Hint: "Opens RYFT Age".
- **(i) and the row "How this is calculated":** both open the sheet. The sheet closes with its circle or a swipe.
- **Rows:** not buttons. The only targets inside the rows are "Open Profile" (no fitness) and nothing else; the
  not-counted sentences name something to do in the world, not in the app.
- **"Add birth year", "Open Profile":** open Profile at You. Coming back re-reads the age.
- **"Try again":** re-reads; the line stays while the read runs (no spinner).
- **Options:** not buttons. They are statements.
- **Chart:** scrubbing as `TrendChart` does it (readout, a haptic per point).
- **"Read the paper":** the system browser.
- Every target is at least 44 pt (`Theme.Metrics.minHitTarget`). No swipe actions, no long press, no pull to refresh of
  its own (Insights refreshes the card; the screen reads on appear).

## 5. Motion

- The ruler's needle arrives as `RulerScale` animates it; the chart fades in (`ChartStyle`, 250 ms).
- Loading to content, and the stale line, cross-fade with `Theme.Motion.quick` (250 ms ease-out). That token is the
  ceiling here; nothing on this screen runs longer.
- The numeral does not count up, the bars do not grow, nothing pulses, nothing loops.
- **Reduce Motion:** `Theme.Motion.respecting(reduceMotion)`: every change is instant. No state needs motion to be
  understood; each is complete as a still.

---

## 6. Accessibility

### 6.1 VoiceOver, in reading order

| # | Element | Spoken |
|---|---|---|
| 1 | Back | "Back" |
| 2 | Header | "RYFT Age", header |
| 3 | (i) | "How this is calculated", button |
| 4 | Hero, one element | "RYFT Age 26.4. 4.6 years younger than your calendar age of 31. Range 25.9 to 26.8. Confidence high." |
| | — preliminary | "Preliminary RYFT Age 28.8. 2.2 years younger than your calendar age of 31. Range 27.6 to 30.1. Confidence medium: 3 of 5 weeks so far." |
| | — low | "RYFT Age 38.5. 0.5 years older than your calendar age of 38. Range 37.4 to 39.7. Confidence low: resting heart rate and zone minutes are not counted." |
| 5 | Confidence line | "3 inputs measured, 2 estimated." |
| 6 | Progress (preliminary) | "3 of 5 weeks. Two more weeks until your full RYFT Age." |
| 7 | Stale line | "From 27 November. You're offline." then "Try again", button |
| 8 | Ruler, one element | label "Scale", value "26.4 on a scale from 21 to 41. Calendar age 31 is the middle. The range runs from 25.9 to 26.8." |
| 9 | Section labels | headers |
| 10 | Trend | "Last 28 days: 26.1, 0.3 years younger than your 90 days." |
| 11 | A row, one element | "Steps: 10,400 a day. 0.6 years younger. Measured, Apple Watch." |
| | — zero | "Sleep: 7.4 hours a night. No years either way. Measured, Apple Watch." |
| | — estimated | "Sleep: 6.9 hours a night. No years either way. Estimated from your morning check-in." |
| | — limited | "Zone minutes: 150 a week. 0.5 years younger. Measured, Garmin. Little heart-rate data by day. The real value may be better." |
| | — not counted | "Resting heart rate: not counted. Wear your watch by day to add your resting heart rate." |
| | — no fitness | "Cardio fitness: not counted. Add your sex and weight to count your VO₂max." then "Open Profile", button |
| 12 | Together | "Together: 4.6 years younger." |
| 13 | An option | "If you averaged 9,000 steps a day, the formula gives 38.2. 1.1 years younger than now." |
| 14 | Options note | the note |
| 15 | Chart | `SeriesChartDescriptor`: "RYFT Age, last 12 weeks", one point per week with its value, and the summary "From 27.6 to 26.4. Calendar age 31." |
| 16 | Sheet row | "How this is calculated", button |
| 17 | Explanation, model | read as text |

- A row's `SignedYearsBar` is one element with a label and a value ("Steps", "0.6 years younger"); inside a row the row
  speaks for it (`.accessibilityElement(children: .ignore)` on the row), so the years are heard once.
- The `LegendMark` and the `ConfidenceMark`s are decoration. The words carry them.
- "0.0 years" is spoken "No years either way", so a zero is not heard as missing.
- Locked: the title is the header; the progress rows read "Weeks: 1 of 2." and "This week: 1 of 2 complete days."
- The entry card: "RYFT Age 26.4. 4.6 years younger than your calendar age. Confidence high. Range 25.9 to 26.8.",
  button.

### 6.2 State is never colour alone

| Meaning | Carried by |
|---|---|
| Younger or older | the word, and the side of the centre line |
| Measured, estimated, missing | the mark's shape (dot, ring, dash), the bar's form (solid, outline, dashed track) and the word |
| Confidence | the word; at low also its place and ink |
| Preliminary, locked, stale | a label or sentence |
| Which screen an input belongs to | the `LegendMark`'s colour only. This is a legend, not a state; the name says the same |

Contrast: every text is `textPrimary`, `textSecondary` or `textTertiary` on `background` or `surface` (≥ 4.5:1 by the
tokens). `textTertiary` is used only for the badge, axis labels and the model line.

### 6.3 Dynamic Type

Supported to AX3 and drawn there (`draft-08`); AX4 and AX5 keep the same layout.

| Element | Below AX1 | From AX1 |
|---|---|---|
| Header | title centred | Back and (i) on a row, the title under it (`PushedHeader`) |
| Numeral | dots | Light digits (`DotNumeral`'s own fallback, about 78 pt at AX3) |
| Calendar age | beside the numeral | the line "Calendar age 31" under the difference |
| Ruler labels | five | the two ends; the ticks do not scale |
| Confidence line | items side by side, wrapping | one item per line (`ConfidenceLine`) |
| Row | name and years on one line; value; bar; mark, word, badge | `LegendMark`, name, years, value, bar, mark and word, badge: each on its own line |
| Option | the age beside the sentence | the age above the sentence |
| Chart | 150 pt high, legend beside the readout | the same height, the legend under the readout, axis labels at `axis` with the system's cap |
| Entry card | number beside the sentence | number above the sentence |

Room for German: the difference line, the confidence sentence, an input's name with its years, and every option may
take two lines at the default size. Nothing in the layout assumes one line; nothing truncates. A name and its years
that do not fit one line stack (`ViewThatFits`, as in the primitives' previews).

### 6.4 Bold Text, Increase Contrast, Reduce Transparency

Bold Text follows the type styles. `SourceBadge` already strengthens its outline under Increase Contrast. The screen
has no blur and no glow, so Reduce Transparency changes nothing.

---

## 7. The two primitives (in this PR)

Both are in `Ryft/Design/`, token-only, with `#Preview`s per state, on a card and at AX3, and tests for their pure
parts. Nothing existing fits: `DotRow` draws days, `TickRow` a quantity from zero, `RangeBar` a value inside a personal
range; none draws a signed quantity from a centre, and none pairs a shape with a word for how a value was obtained.

### 7.1 `ConfidenceLine` (`Design/ConfidenceLine.swift`)

- Three marks, 8 pt, all `textPrimary`: a filled dot (measured), a ring (estimated), a dash (missing). `ConfidenceMark`
  draws one on its own.
- `ConfidenceLine([Item], spoken:)`: items side by side 14 apart, wrapping (`FlowLayout`); one per line from AX1.
  `caption`, `textSecondary`. One accessibility element.
- An `Item` is a mark and a localized text. The three words "measured", "estimated", "missing" are in the catalog
  (English and German) as `ConfidenceLine.Mark.word`.
- Used here in the hero (counts) and in each row (one item). The coach's brief card uses the same line, one item per
  pillar ("Training measured", `docs/COACH.md` §13.4).
- Never a percentage, never a colour.

### 7.2 `SignedYearsBar` (`Design/SignedYearsBar.swift`)

- A 2 pt track in `surfaceRaised`, a centre line in `textSecondary`, and a 6 pt capsule from the centre: left for a
  negative value (younger), right for a positive one. 14 pt high, as wide as its row.
- The bar's form follows the confidence marks: solid (measured), a 1.5 pt outline (estimated), none on a dashed track
  (missing).
- A value that reads 0.0 draws the centre line only; the smallest drawn bar is 4 pt; a value past the scale fills its
  half. `SignedYearsBarSpec.scale(for:)` gives a block of rows one scale.
- One accessibility element with the caller's label and value. Nothing moves.

The sample people for both are in `Preview/MockRyftAge.swift` (display values, not a wire model; PR 2 replaces it with
fixtures decoded from `API.md`).

**Not built here, and why.** No Swift in this PR was compiled or previewed by its author: the session had no Xcode. CI
builds it and runs the tests; the previews must be looked at on a Mac before PR 2 builds on them.

---

## 8. For PR 2 and the localization-editor

### 8.1 Reused as they are

`DotNumeral`, `RulerScale`, `DotRow` (the week dots: full and missed), `LegendMark`, `SourceBadge`, `TrendChart`,
`PushedHeader`, `SubpageScaffold`, `SheetFrame`, `PlaceholderRow` and `PlaceholderOutline`, `PillButton`, `Card`,
`SeriesChartDescriptor`. `NeutralTile`, `GlowTile`, `TickRow` and `DeltaLabel` are not used: the screen has no tile
grid, no glow, no quantity from zero, and `DeltaLabel`'s colour comes from a polarity the age must not have.

### 8.2 To check when building

- **The chart.** `TrendChart` draws a daily series, breaks its line at missing days and takes one constant `band`. The
  drafts show twelve weekly points, the calendar age as the dashed `baseline`, the line in `Theme.textPrimary`
  (`color:`), no band. Either the history comes as one point a day (RA5) or `TrendChart` learns a weekly cadence; that
  is the ios-developer's call with the contract in hand. The y axis is years, not inverted, three to five ticks, the top
  one "32 yr". RYFT Age needs a `MetricSpec` with neutral polarity.
- **The age floor.** The formula stops at 18. When it does, the rows no longer sum to the difference; the screen needs
  to know (RA2) and says "18 is the lowest age the formula gives." under "Together".
- **Previews PR 2 must ship:** full (Mara), medium (Jonas), low, preliminary, both locked states, loading, stale,
  limited row, floor at 18, each also at AX3; the entry card in every state of §3.4; the sheet.

### 8.3 Words that must not appear

disease, illness, risk, diagnosis, biological age, lifespan, live longer, mortality, heart age, body age, and any other
product's name for a number like this one. "Typical", "published formula", "comparison", "years" and "habits" are the
vocabulary.

### 8.4 German: what to check

- "years younger / older": "Jahre jünger / älter"; with "1,0" still "Jahre".
- "Calendar age": "Kalendarisches Alter" is long for the hero's trailing column; it may wrap to two lines there.
- "Confidence": one word that is not "Vertrauen" in the personal sense; it stands before "high / medium / low".
- "measured / estimated / missing" after a count: "1 fehlt", "2 fehlen" needs a plural; this PR's catalog entry for
  the bare word is "fehlt".
- "Not counted", "Together", "What counts", "If one thing changed": short labels, check they stay labels.
- The option sentences are conditional ("If you averaged …"): German word order must still end before the number the
  row leads with.
- "Midpoint varies by 34 min": needs a plain German phrase for the middle of the night's sleep.
- Everything in §3.3.

---

## 9. Sample data in the drafts

From the brief, exactly: both people's inputs and years, 26.4 / 25.9–26.8 / high, 39.3 / 38.6–40.1 / medium, Jonas's
three options (38.2, 37.9, 36.8), the low case (38.5, steps 0.5 older, sleep 0.0, two inputs not counted) and the
preliminary case (28.8, two more weeks).

**Not in the brief, and marked here so nobody takes them for the sample:**

| Where | Value in the draft | Status |
|---|---|---|
| Range at low confidence | 37.4–39.7 | placeholder |
| Range while preliminary | 27.6–30.1 | placeholder |
| Trend sentences | Mara 26.1, Jonas 39.6, low 38.6 | placeholders |
| Mara's options | 500 zone minutes → 26.0; midpoint within 30 min → 26.2 | computed from the formula in the science file §3, not from the brief |
| The 12-week series | both charts | placeholders ending at the sample's age |
| Preliminary rows | not drawn | the brief gives the age only |
| "From 27 Nov" | stale state | placeholder |

`Preview/MockRyftAge.swift` holds only the brief's values.

---

## 10. Open questions for the owner

1. **"Zone minutes" or "Active-zone minutes"?** The longer name is a device maker's term for its own measure. The drafts
   say "Zone minutes".
2. **Low confidence without a regularity row.** The brief's low case counts sleep from check-ins but lists no
   regularity; with it the age would be 39.6, not 38.5. The draft follows the brief (no row). Is that the rule?
3. **Options at low confidence.** The draft shows none. Does the server send any?
4. **The placeholders of §9** need real numbers before anything is shown outside the team.
5. **The trend at low confidence** is drawn below the rows. If a 28-day age is not computed there, the block goes.
6. **Rows are not buttons.** A tap on "Steps" could open Fitness. Left out to keep the screen an explanation.
