# RFT-142 PR 2: RYFT Age, the design spec

Ticket 2 of `plan-pr2.md`. Spec only: no Swift, no strings catalog. The builder (ticket 3) works from this file; the
localization editor (ticket 4) takes the copy tables in section 12 (English source, German proposal).

Contract: `GET /v1/age` in platform API.md (D333-D336), `docs/RYFT_AGE.md`, copy rules in `science-and-data.md` section 8.
A copy of the contract is in `build/age-contract.diff`. Models, fixtures and the flag are ticket 1's (fixtures
`RyftTests/Fixtures/age_ok.json`, `age_preliminary.json`, `age_check_in_only.json`, `age_no_sex_weight.json` are the sources for the previews).

## 1. Purpose and hierarchy

RYFT Age says how old the user's habits are worth, in years, next to their calendar age, and shows every year it
claims: one input per row, with where the number came from. It is an instrument reading, not a verdict: no colour
judges it, no sentence is written by a model, and a thin data basis is said in words next to the number.

What the eye sees, in order, on the screen:

1. The age (the one dot numeral) beside the calendar age.
2. The one sentence that says what the gap is worth, in years.
3. The range under it, as a thin bar.
4. Confidence as a word, with the three-mark line.
5. The rows (numbers first), then the what-if, the history, and last the method.

On the Insights page the entry is one card between the insight cards and Habits. It is not the first thing on the
page: a notice or warning must still lead.

## 2. What shows when (the hiding rule, binding)

RYFT Age leaves no trace unless the platform answered with an age or a way to get one. Not a card, not a locked card, not
an explanation, no "coming soon".

| Situation | Insights card | RYFT Age screen |
| --- | --- | --- |
| `age.enabled` false or absent in the last `GET /v1/config` | none; no request is made | cannot be reached |
| Config not loaded yet | none | |
| `GET /v1/age` answers `404` (no `code`) | none | if open: pops back to Insights, no message |
| `403`, any `code` (`consent_required`, `invite_required`, `app_attest_required`) | none | as above. No consent screen, no retry loop (plan decision) |
| `200` `status` `unavailable` | none | as above |
| `200` with an unknown `status` | none | as above |
| `200` `locked` with an unknown `locked.reason` | none | as above |
| `200` `locked` `not_enough_data` with `progress` null | derive from `window.valid_weeks` against 2 and 5; if `window` is null too, none | |
| Decode failure | none | as above |
| `401` | the app's normal sign-out path; none | |
| `429`, `503`, offline, with no earlier answer this session | none (no error card, no outline, no spinner: an outline would reveal the feature) | |
| `429`, `503`, offline, with an earlier answer this session | the last answer stays, with the stale line (section 4) | same |
| `200` `ok`, `preliminary`, `locked` (known reason) | the card of section 4 | the screen of sections 5 to 8 |

The "earlier answer" is held in memory for the session only: nothing about RYFT Age is persisted (the contract says never
keep `history` as the truth). There is no pending state by design: before the first answer there is nothing to outline.

## 3. Components

New components are marked **new**. Everything else exists and is reused as is.

| Component | Where | Use |
| --- | --- | --- |
| `ConfidenceLine` **new** | `Design/ConfidenceLine.swift` | the word and the three-mark line; shared with the coach's brief card later (section 3.1) |
| `ConfidenceMark` **new** | same file | one mark, also the leading mark of each input row |
| `AgeRangeBar` **new** | `Design/AgeRangeBar.swift` | the age inside its range, the calendar age as a tick (section 3.2) |
| `RyftAgeView` (screen), `RyftAgeViewModel` | `Features/RyftAge/` | the pushed screen; the model holds the answer, the stale state and the hide rule |
| `AgeHero`, `AgeInputRow`, `AgeOptionRow`, `AgeHistoryRow`, `AgeLockedView`, `AgeMethodSheet` | `Features/RyftAge/` | feature views, token-only |
| `AgeEntryCard` | `Features/Insights/` | the Insights card; `InsightsLayout.Block` gains `.age` |
| `RyftAgeCopy` | `Features/RyftAge/` | pure helpers: years phrases, value formats, need lines, source labels, the confidence counts; no view code, unit-tested |
| `DotNumeral` | `Design/` | the age on the screen only |
| `Card`, `GroupedCard`, `GroupTitle`, `GroupFooter`, `GroupedRow` | `Design/` | the cards; `groupedRowHairline()` on the custom rows |
| `PartsLine` | `Design/` | every joined caption (stacks one part per line from AX1) |
| `TrendLine` | `Design/` | the 12-week line |
| `ImportProgressBar` | `Design/` | weeks of data (a plain determinate bar; no colour) |
| `CircleButton`, `SubpageScaffold` (`.back`, and `.close` for the sheet), `ryftLink()` | `Design/` | header, sheet, links |

Not used on purpose, so the builder does not reach for them:

- `RangeBar`: tied to `MetricSpec`, "below / in range / above" words and a baseline; the age is always inside its range.
- `DeltaLabel`: arrows, a bare minus sign and metric colours. RYFT Age says "0.6 years younger", never a sign alone.
- `InsightCard`, `InsightTile`: severity dots, the Volt hint dot, the dismiss cross. RYFT Age is not an insight.
- `GaugeNote` or any note block, and anything model-written: none on this screen.
- `LegendMark`, `OrbitGauge`: the orbit belongs to the three metrics.

### 3.1 `ConfidenceLine` (new, reusable)

The confidence as a word, then three marks with their counts. It knows nothing about RYFT Age: the caller maps its own
inputs to counts, so the coach's brief card can use it later.

```
ConfidenceLine(_ level: Level, counts: Counts, label: Text = Text("Confidence"), style: Style = .standard)

enum Level  { case high, medium, low }                       // closed; the word, never a percent
struct Counts: Equatable { var measured: Int; var estimated: Int; var missing: Int }
enum Style  { case standard, inline }
enum ConfidenceKind { case measured, estimated, missing }
ConfidenceMark(_ kind: ConfidenceKind)                        // decoration, hidden from VoiceOver
```

The marks (12 pt at the default size, `@ScaledMetric(relativeTo: .caption)`, capped at 20). Shape carries the meaning, ink is
only ink:

| Kind | Drawn | Word |
| --- | --- | --- |
| `measured` | a filled disc, `textPrimary` | measured |
| `estimated` | a 1.5 pt ring in `textPrimary` with its left half filled | estimated |
| `missing` | a 1.5 pt ring in `textTertiary`, empty | missing |

(`textTertiary` is 4.54:1 on `surface`, above the 3:1 a graphic needs. No metric colour, no Volt.)

`.standard`, on `surface`, three rows with 6 between them:
1. the label, `.label` (13), `textSecondary`: "Confidence";
2. the word, `.headline` (17 Medium), `textPrimary`: "High", "Medium", "Low";
3. the line: mark, 4, count and word in `.caption` (12), `textSecondary` ("3 measured"), 16 between the three groups. All
   three always show, zeros included ("0 missing"), so the line has a fixed shape. Below AX1 the line is one row;
   `ViewThatFits(in: .horizontal)` drops it to one group per row when it does not fit (XXXL, German); from AX1 it is always one
   group per row.

`.inline`: the word (`.headline`) and the three marks with counts only ("3", "1", "0", `.caption`), on one line; wraps
under the word from AX1. For a brief card that has no room for the words.

VoiceOver: one element, `children: .ignore`. Label: the `label`. Value: "{Word}. {n} measured, {n} estimated, {n} missing." Never "percent".

Previews the builder must add for it: high / medium / low; zeros; `.inline`; AX3; German; and a `.preferredColorScheme(.light)`
preview that looks identical (the app is dark only, ADR 0016, assets have one value; the preview proves the component
does not adapt).

### 3.2 `AgeRangeBar` (new)

A thin instrument: a track, the range as a band, the age as a marker, the calendar age as a tick. It is decoration; the
sentence beside it carries every number, so it is hidden from VoiceOver.

```
AgeRangeBar(age: Double, low: Double, high: Double, reference: Double?, referenceLabel: String?)
```

- Axis: from `min(low, reference ?? low)` to `max(high, reference ?? high)`, padded on both sides by
  `max(0.5, 0.12 x span)` years (padding may go below 18; it is only the axis). `span` of 0 centres the marker.
- Drawn like `RangeBar` so the two read as one family: a 6 pt `surfaceRaised` capsule across the width; the range as a
  6 pt capsule in `textPrimary` at 45 % (at least 4 pt wide; verify at least 3:1 against `surfaceRaised` in the preview
  and raise the opacity if it falls short); the age as a 2 x 16 pt rounded marker in `textPrimary`, clamped inside the
  track; the calendar age as a 1 x 12 pt tick in `ChartStyle.reference`.
- The calendar age is labelled directly above its tick with `referenceLabel` ("29") in `ChartStyle.axisFont`
  (11), `textTertiary`, centred on the tick and clamped to the bar's edges. No other labels on the bar: the band and the
  marker are named by the caption under it. Without a `reference` there is no label row and no tick.
- Total height: 14 (label row) + 4 + 16 (bar). The bar spans the content width.
- Motion: the band and the marker settle to their place in 250 ms ease-out (`Theme.ringAnimation`) on appear and when the
  values change; Reduce Motion: they are simply there.
- States the builder previews: age inside the range, with the calendar age far above (the sample case: 25.9 to 27.6, age 26.0, calendar 29);
  at the floor (18.0 to 19.0, age 18.0, calendar 19: the tick sits on the band's end); a wide preliminary range
  (42.7 to 46.1); low equal to age; AX3.

## 4. Insights entry card (`AgeEntryCard`)

Placement: a new `InsightsLayout.Block.age`, after the insight blocks (`.attention`, `.tile`, `.empty`, `.more`) and before
`.behaviors`. Gap above: `sectionGap` (24), except under the header (`headerToFirstBlock`, 22) and the issue card (24) as
the other blocks. `InsightsPageContent.tileOnly` is false whenever the card is present, so tile to card is 24. The card
exists only when section 2 says so; with it absent the page is exactly what it is today.

Frame: the trend card's: `surface`, radius 24 (`InsightsLayout.trendCardRadius`), padding 14 / 16, no minimum height. No glow tile,
so nothing changes under Reduce Transparency. The whole card is one button (a push, not an expand) except the birth-year
card, whose only control is its link.

Tokens:

| Element | Style | Ink |
| --- | --- | --- |
| Head: "RYFT Age" | `.label` (13) | `textSecondary` |
| Chevron (not on the birth-year card) | 12 pt `chevron.right`, regular | `textSecondary` |
| The age "26.0" | `.metric` (26 Light), the Light number, not the dot numeral | `textPrimary` |
| "years" after it, 3 pt | `.caption` | `textTertiary` |
| "Calendar age 29", 8 pt after, first baselines aligned | `.caption` | `textTertiary` |
| The qualifier line | `.caption` through `PartsLine` | `textTertiary` |
| The sentence | `.callout` | `textSecondary` |
| Weeks line (preliminary) | `.caption` | `textTertiary` |

Gaps: head to value 2, value to qualifier line 6, qualifier line to sentence 8, sentence to weeks line 6.

This is the page's only RYFT Age figure, and it is in Light digits. Insights gets no dot numeral from this change (it has none today).

Card states:

| State | Trigger | Content (copy keys in section 12) |
| --- | --- | --- |
| Full | `status` `ok`, `confidence` `high` | head; "26.0 years" and "Calendar age 29"; qualifier line "Range 25.9 to 27.6"; sentence |
| Full, thinner basis | `ok`, `confidence` `medium` or `low` | the same; the qualifier line adds "Medium confidence" or "Low confidence", right after the range |
| Preliminary | `status` `preliminary` | the same; the qualifier line adds "Preliminary" (before the confidence word); under the sentence "3 more weeks of data for a full age." (5 minus `window.valid_weeks`) |
| At the floor | `floor_applied` | as above; the qualifier line adds "RYFT Age doesn't go below 18" (the sentence keeps the delta from the data) |
| Stale | a refresh failed, an earlier answer is held | as the state it was; the qualifier line adds "Couldn't refresh. Last updated 14:05." (time of the last good answer) |
| Locked, not enough data | `locked.reason` `not_enough_data` | head; "1 of 2 weeks" in `.metric` with "weeks" as the unit; a 3 pt `ImportProgressBar` at `valid_weeks / weeks_for_preliminary`, 8 under; caption "Your first RYFT Age appears after 2 weeks of data. A full one takes 5." Whole card pushes to the locked screen |
| Locked, birth year | `locked.reason` `birth_year_missing` | head; the sentence "Add your birth year to see your RYFT Age."; caption "RYFT Age compares your habits with what is typical, in years. It is for adults, from the year you turn 19."; the link "Add birth year" (`ryftLink()`, opens Profile, Body and baselines, where the birth year menu is). No chevron, no push. After Profile closes the app reads `GET /v1/age` again |
| Anything in section 2's "none" rows | | no card |

The sentence is the same template as the screen's hero sentence (section 12.2), so the card and the screen never differ.

VoiceOver: one button. Label: the sentence "RYFT Age: 26.0 years, 3.0 years younger than your calendar age of 29." Value: "Range 25.9 to 27.6. Low confidence. Preliminary." (only the parts that apply, joined with ". "). Hint: "Opens RYFT Age". Locked: label "RYFT Age: not yet", value "1 of 2 weeks of data", same hint. Birth-year card: the text reads as a static element, then the link ("Add birth year", hint "Opens your profile").

Identifiers: `insights.age`, `insights.age.link`.

## 5. The screen

A pushed page: `SubpageScaffold(Text("RYFT Age"), navigation: .back())`, one trailing `CircleButton(systemImage: "info", label: "How this is calculated")` that opens the sheet (section 8). Content 20 from the sides; blocks 24 apart; inside a group the title is 8 above its card and the footer 8 below (`GroupedListSpec`). Dark only, one value per colour.

Blocks, top to bottom, and when each shows:

| # | Block | ok | preliminary | locked | Absent when |
| --- | --- | --- | --- | --- | --- |
| A | Hero | yes | yes, with label and weeks | replaced by the locked block (section 7) | never |
| B | Confidence | yes | yes | no | locked |
| C | The 28-day sentence | if `trend` not null | never (`trend` is null) | no | `trend` null |
| D | What counts (rows) | yes | yes | no | locked |
| E | If you changed one habit | if `options` not empty and not `floor_applied` | same | no | `floor_applied`; locked |
| F | Last 12 weeks | yes | yes | only if `history` not empty | locked with `history` empty |
| G | How this is calculated | yes | yes | yes | never |
| H | The wellness footer (the Insights page's existing line, string "RYFT is a wellness tool, not a medical device. Talk to a doctor about health concerns.", `.caption`, `textTertiary`, with its glyph) | yes | yes | yes | never |

### 5.1 A: Hero

Top to bottom, `background`, no card:

1. Two numerals, bottom-aligned, 28 apart:
   - Left, the one dot numeral on the screen: `DotNumeral("26.0", style: .dots, glyphGap: DotNumeral.glyphGapDetail)`, `textPrimary`,
     decimal separator from the locale ("26,0": the table has both). Under it, 6 below, "RYFT Age" in `.label`, `textSecondary`.
   - Right, "29": the calendar age in the Light number style at 34, scaled with `@ScaledMetric(relativeTo: .largeTitle)` and
     `Font.ryftNumber(size:weight: .light)` (as `InsightTile` scales its title), `textPrimary`. Under it "Calendar age" in `.label`, `textSecondary`.
   - From AX1 `DotNumeral` is Light 52 scaled by itself and the two groups stack, age first, 12 apart.
2. 12 below: the qualifier chips, only the ones that apply, 8 apart: "Preliminary", then "Medium confidence" or "Low confidence".
   A chip is a `surfaceRaised` capsule, `.caption`, `textPrimary`, padding 4 / 10 (11.6:1). From AX1 one chip per row. High confidence has no chip
   (the confidence block says it). The word sits next to the age on purpose: low confidence never hides the age and is never below the fold.
3. 12 below: the sentence, `.headline` (17 Medium), `textPrimary`: "Your habits are worth 3.0 years younger than your calendar age."
   (older: "... 3.4 years older than ..."; 0.0: "Your habits are worth the same as your calendar age.") Always from `delta`.
4. If `floor_applied`, 6 below: "RYFT Age doesn't go below 18." in `.callout`, `textSecondary`. The age reads 18.0 while `delta` still says what the habits are worth;
   the screen shows both as given and says why they differ.
5. 14 below: `AgeRangeBar(age:low:high:reference: chronological_age, referenceLabel:)`.
6. 8 below: `PartsLine(["Range 25.9 to 27.6 years", "33 days up to 29 Nov"])`, `.caption`, `textTertiary`. When stale a third part: "Couldn't refresh. Last updated 14:05."
7. Preliminary only, 16 below: "Preliminary: 2 of 5 weeks" in `.label`, `textSecondary`; 6 below a 3 pt `ImportProgressBar` at `valid_weeks / 5`;
   6 below "3 more weeks of data for a full age. Until then the range is wider." in `.callout`, `textSecondary`. The 5 is the
   contract's `weeks_for_full` (`locked.progress` is null for `preliminary`); keep it as one named constant.

VoiceOver: the hero is one element (`children: .ignore`). Label: "RYFT Age: 26.0 years, 3.0 years younger than your calendar age of 29." Value: "Low confidence.
Preliminary, 2 of 5 weeks. Range 25.9 to 27.6 years, from 33 days up to 29 November." Floor: the value ends "RYFT Age doesn't go below 18."
Identifier `age.hero`.

### 5.2 B: Confidence

`Card` containing `ConfidenceLine(.medium, counts:)`, then 10 below the reason sentence (`.callout`, `textSecondary`), then
under the card a `GroupFooter`: "Confidence rests on resting heart rate, steps, sleep and heart-zone minutes."

The counts are over those four inputs only (the ones that move confidence: VO2 max and sleep regularity never do, which is why
they are not counted here). Find them by `input`, not by index. Per input:

- `quality` `missing` (or `state` `missing`): missing;
- `quality` `estimated`, or `state` `limited`: estimated (a limited number is counted but not fully trusted; the reason sentence names the exact case);
- otherwise measured.

The reason sentence is the fixed fragments below joined with a space, in the order resting heart rate, steps, sleep, heart-zone
minutes, preliminary; it lists only what costs a point. For `high` it is the one "all measured" sentence. No generated text.

Preliminary adds a point without any input being thin, so the reason sentence says it.

### 5.3 C: the 28-day sentence

A `Card` with one sentence in `.body` (16), `textPrimary`; no title: "The last 28 days are worth 0.4 years younger than your 13-week figure."
Negative `trend` is younger, positive older, 0.0 "match". Not shown when `trend` is null.

### 5.4 D: What counts

`GroupedCard(Text("What counts"), footer: ...)` with the six rows in the contract's order (`components` as given, an unknown `input`
skipped, never re-sorted) and a seventh row, "Together".

The years in the rows are shown exactly as given, and so is the total: the contract guarantees the six `years` add up to `delta`
in tenths. The app does not add, round or derive them again. The "Together" row prints `delta`; it is not a sum made on the phone.
Add one test over the four fixtures that sums `years` in tenths (integers) and compares it with `delta` in tenths, so a
contract change shows up in CI rather than on a screen.

Row (`AgeInputRow`), 12 above and below, 16 at the sides, with `groupedRowHairline()`; the row is one element for VoiceOver:

```
[mark]  Title                                   0.3 years younger
        8,500 a day
        From Apple Health
```

| Part | Style | Ink |
| --- | --- | --- |
| Leading mark (`ConfidenceMark`), 12 gap to the text, centred on the title's first line | 12 pt scaled | as section 3.1 |
| Title | `.callout` (15) | `textPrimary` |
| Years, trailing, first baselines aligned | `.callout`, tabular | `textPrimary` |
| Value line | `.label` (13) | `textSecondary` |
| Note line | `.caption` (12) | `textTertiary` |
| "Not counted", in the years' place | `.callout` | `textSecondary` |

The mark follows `quality`/`state` as in section 5.2 (measured, estimated or limited: the half-filled mark, missing: the empty ring). The mark and the words
say the state; colour says nothing here.

From AX1 the years go under the title (the value goes under the title in `GroupedRow` too), then the value line, then the note;
the mark stays on the title's first line. Below AX1, if the title and the years do not fit on one line (XXXL, German), the years
drop under the title the same way (`ViewThatFits`).

What each state shows:

| Row state | Years | Value line | Note line |
| --- | --- | --- | --- |
| `ok`, `measured`, source `apple_health` | the phrase | the value | "From Apple Health" |
| `ok`, `measured`, source `both` | the phrase | the value | "From Apple Health and your morning check-in" |
| `ok`, `measured`, source `check_in` | the phrase | the value | "From your morning check-in" |
| `ok`, `estimated`, source `check_in` | the phrase | the value | "Estimated from your morning check-in." and, for `watch_sleep`, "Wear your watch at night to measure it." |
| `ok`, `estimated`, source `both` | the phrase | the value | "Estimated: some nights are from your morning check-in." and the same need line |
| `limited` | the phrase | the value | "Heart-rate data was thin, so the real value may be better. Wear your watch by day to fill it in." (this line already answers `daytime_heart_rate`; any other need is added after it) |
| `missing` | none; "Not counted" | the need lines, joined with a space (no value, no number anywhere) | none |
| an unknown or null `source` | the phrase | the value | no source line |

For a `missing` row the two parts together read as the sentence the brief asks for: "Not counted" and "No resting heart rate yet. Wear your watch by day to add it."
If a `missing` row has no known need (`needs` empty or all unknown): the value line is "Not enough data yet."

Needs map to one line each (EN in section 12.4). The mapping, in the contract's terms:

| `needs` | Line | Where it shows |
| --- | --- | --- |
| `sex` and `weight` together | "Add your sex and weight in your profile to count this." (merged, one line) | `vo2max`, missing |
| `sex` | "Add your sex in your profile to count this." | `vo2max`, missing |
| `weight` | "Add your weight in your profile to count this." | `vo2max`, missing |
| `vo2max_reading` | "No VO2 max reading yet. A watch that estimates it will add one." | `vo2max`, missing |
| `consent` | "Needs your consent to use your profile and fitness data." | `vo2max`, missing (cannot arise today) |
| `watch_resting_hr` | "No resting heart rate yet. Wear your watch by day to add it." | `resting_hr`, missing |
| `watch_sleep` | "Wear your watch at night to measure it." | `sleep_duration`, `sleep_regularity`, estimated |
| `more_nights` | "Needs at least 7 nights of sleep to count." | `sleep_regularity`, missing |
| `more_days` | "Needs at least 4 days of heart-zone minutes. New days fill it in." | `heart_zone_minutes`, missing |
| `daytime_heart_rate` | missing: "Little or no heart rate during the day. Wear your watch by day to add it." limited: the limited note above | `heart_zone_minutes` |
| anything else | ignored | |

The action: a `vo2max` row with `sex` or `weight` in `needs` is a button (trailing chevron, hint "Opens your profile") that
opens Profile, where those fields are set. Sex and weight editors arrive with PR 1 (#170); until that is merged the row has no
chevron and no hint (the line is still true). No other row has an action: "wear your watch" is not something the app can do
for the user.

Value line formats (pure helpers in `RyftAgeCopy`; the number as given, the locale's separators; units from the input, never from the `unit` string):

| `input` | Title | Value line | Spoken |
| --- | --- | --- | --- |
| `resting_hr` | Resting heart rate | "60.0 bpm" | "60 beats per minute" |
| `steps` | Steps | "8,500 a day" | "8,500 steps a day" |
| `sleep_duration` | Sleep | "7 h 30 min a night" (whole hours: "7 h a night") | "7 hours 30 minutes a night" |
| `heart_zone_minutes` | Heart-zone minutes | "420 min a week" | "420 minutes a week" |
| `vo2max` | Cardio fitness (VO2 max) | "38.0 ml/kg/min, against 35.8 expected" (no `expected`: "38.0 ml/kg/min") | "38.0 millilitres per kilogram per minute, against 35.8 expected" |
| `sleep_regularity` | Sleep regularity | "Varies by 24.0 min" | "Varies by 24 minutes" |

(In the catalog and in the UI the subscript is written "VO₂ max".)

The years phrase (one helper, used everywhere): `years < 0`: "{n} years younger"; `years > 0`: "{n} years older"; `|years| < 0.05`: "{n} years" with
"0.0" and no direction. `{n}` is the absolute value with one decimal, the locale's decimal separator. There is no minus sign or plus
sign anywhere in RYFT Age, and "years" is plural for every number, including 1.0.

Spoken for a row: "{Title}: {spoken value}, {phrase}. {Note}." For example, "Steps: 8,500 steps a day, 0.3 years younger. From Apple Health."
The zero case: "Steps: 8,000 steps a day, no effect on your age." A missing row: "Resting heart rate: not counted. No resting heart rate yet. Wear your watch by day to add it."
Identifier `age.row.<input>`.

"Together": the last row, `.headline` title and years, `textPrimary`, no mark (leading space the width of a mark so the titles line up),
`groupedRowHairline()`. Years: the phrase from `delta`. Spoken: "Together: 3.0 years younger." Identifier `age.row.together`. Footer under the card:
"Each line is what that input is worth, in years. Together they add up to the total."

### 5.5 E: If you changed one habit

Shown when `options` is not empty and `floor_applied` is false. Nothing in `options` is computed on the phone; an option with an unknown `input` is skipped.

`GroupedCard(Text("If you changed one habit"), footer:)`, 1 to 3 `AgeOptionRow`s in the order given (best first, the platform's order),
12 above and below, 16 at the sides:

```
8,200 steps a day                                      32.3
Now 7,500 a day · 0.4 years younger
```

| Part | Style | Ink |
| --- | --- | --- |
| Behaviour, leading ("8,200 steps a day", "5 h 50 min of sleep a night", "150 heart-zone minutes a week") | `.callout` | `textPrimary` |
| The age it projects, trailing | `.headline` (17 Medium), tabular | `textPrimary` |
| "Now ... · ... years younger" (current in the value format of 5.4) | `.label` | `textSecondary` |

From AX1 the projected age goes under the behaviour. The rows are not controls: no chevron, no tap, no "try this". The `years_gained` is at least 0.1,
so the phrase is always "younger".

Footer (`GroupFooter`): "A what-if changes one habit and leaves the rest as it is. It leaves out the slower change in resting heart rate that more activity can bring."

Spoken: "8,200 steps a day instead of 7,500 a day would give a RYFT Age of 32.3, 0.4 years younger." Identifier `age.option.<input>`.

When `options` is empty and not `floor_applied`: the group stays, with a `Card` holding one sentence in `.callout`, `textSecondary`: "No single habit would change your age by 0.1 years or more right now." (and the same footer).
With `floor_applied` the group is absent and the hero already says why ("RYFT Age doesn't go below 18.").

### 5.6 F: Last 12 weeks

The 12 newest of `history` (it arrives newest first; keep that order in the list). `GroupedCard(Text("Last 12 weeks"), footer:)`:

1. A chart row: `TrendLine(values:, color: Theme.textPrimary, bandOpacity: 0.06, accessibilityLabel: "RYFT Age over the last 12 weeks", spokenLatest:)`, 48 high, with the ages oldest first
   (the reverse of the list), padding 14 / 16, no band. A single week is a dot (TrendLine's own rule). The line is read as a whole; the rows carry every value.
2. Then one row per week (`AgeHistoryRow`), 12 above and below, with `groupedRowHairline()`:

```
Week ending 29 Nov                                       26.0
3.0 years younger · Preliminary · Low confidence
```

| Part | Style | Ink |
| --- | --- | --- |
| "Week ending 29 Nov" (`week_end`, short date) | `.callout` | `textPrimary` |
| Age, trailing | `.callout`, tabular | `textPrimary` |
| `PartsLine`: the years phrase of `delta`; "Preliminary" when `status` is `preliminary`; "Medium confidence" or "Low confidence" when not high | `.caption` | `textTertiary` |

From AX1 the age goes under the title and `PartsLine` stacks one part per line. Footer: "Each week ends on a Sunday. A past week can change when late data arrives."
Spoken: "Week ending 29 November: RYFT Age 26.0, 3.0 years younger. Preliminary." Identifier `age.history.<week_end>`.

`history` empty while `ok` or `preliminary` (right after a profile change the server rebuilds it): the group stays with a `Card` and one sentence in `.callout`, `textSecondary`:
"Your weekly values appear here. They grow by one each Sunday." (no chart.)

### 5.7 G: How this is calculated

`GroupedCard { GroupedRow.push(Text("How this is calculated"), value: Text("Model 2026.11.3"), hint: ...) }` (`model_version` from the data, "Model {version}"; no value text when it is null). Opens the sheet of section 8. Same as the header's info circle. Identifier `age.method`.

## 6. Colour, type and spacing: the answer in one table

No metric colour appears anywhere in RYFT Age, and neither does Volt. The reason is the Nocturne accent map (class G): a
metric colour is only for a value that is that metric; teal is recovery only (L27); Volt marks a position or a today (ruler needle, today dot,
tab dot, hint dot). An age is none of those, and "younger" is not "good" to be painted teal or "older" "bad" to be painted coral: the
words say it. Everything is ink on `background` and `surface`.

| Token | Where in RYFT Age |
| --- | --- |
| `background` | the screen and the sheet |
| `surface` | `Card`, `GroupedCard`, the Insights card |
| `surfaceRaised` | the range track, the qualifier chips, the progress track (via `ImportProgressBar`'s own 16 % ink) |
| `textPrimary` | numerals, titles, years, the marks' fill, the range band (45 %) and marker |
| `textSecondary` | labels, value lines, reason and explanation sentences, "Not counted" |
| `textTertiary` | notes, captions, footers, the empty mark's ring, the calendar tick's label |
| `separator` | row hairlines (`groupedRowHairline()`) |
| `metricSleep`, `metricStrain`, `recovery`, `signal`, `warning`, `alert`, `accentSecondary` | not used |

The one dot numeral: the age on the RYFT Age screen (block A). That makes the screen a fourth home for the dot numeral after Today, Sleep and
Strain (an open question, section 14). Insights has none: its card shows the age in `.metric` Light digits. The locked screen, the sheet and
the card have none, and there is never an unlit placeholder grid: a locked account has no age, so nothing that looks like one.

Type: only `Font.ryft(...)` styles (Satoshi, tabular digits on every style) and `Font.ryftNumber(size:weight:)` for the scaled calendar numeral, as listed in
the tables of sections 4 and 5. No new text style. Spacing: 20 at the sides, 24 between blocks, 8 title to card, 8 card to footer, 12 inside a row, 16 row inset.

## 7. Locked screen (`AgeLockedView`)

Reached from the locked card (`not_enough_data`), or if the screen is open when a reload turns `locked`. Same scaffold and header. No age, no numeral, no confidence, no rows, no what-if.

`not_enough_data`:

1. "Not enough data yet" in `.headline`, `textPrimary`.
2. 8 below: "1 of 2 weeks" in the Light number style at 34 (scaled), `textPrimary`; "weeks" is part of the string.
3. 10 below: `ImportProgressBar(fraction: valid_weeks / weeks_for_preliminary)`, 3 pt.
4. 10 below: `.callout`, `textSecondary`: "Your first RYFT Age appears after 2 weeks of data. A full one takes 5, with a narrower range."
5. 12 below: `.callout`, `textSecondary`: "A week counts when it has at least 2 full days. A day is full with steps and a night's sleep, measured or from your morning check-in."
6. Group G (how this is calculated), then the history group (F) only when `history` is not empty (an account that once had an age and stopped syncing), then H.

`birth_year_missing` (rare: the card has no push; only a reload can land here): "Add your birth year" (`.headline`), the card's caption sentence in `.callout`, `textSecondary`, the link "Add birth year" (`ryftLink()`), then G and H. History is always empty here.

VoiceOver: block 1 to 5 as one element each, in that order; the progress bar is hidden and the value sits in the "1 of 2 weeks" element ("1 of 2 weeks of data"). Identifier `age.locked`.

## 8. The sheet: How this is calculated (`AgeMethodSheet`)

`SubpageScaffold(Text("How this is calculated"), navigation: .close(), isSheet: true)`; detents from `SheetFrameSpec.detents(for:)` (`.large` from XL, otherwise medium and large). `background` behind, groups 18 apart. Body text is
static copy from the catalog; the only values filled in are the ones from the response. Nothing here is model-written.

| # | Group | Content |
| --- | --- | --- |
| 1 | "The formula in words" | a `Card` with three paragraphs, `.callout`, `textSecondary`, 12 apart |
| 2 | "Where each number comes from" | `GroupedCard`, one row per input and "Calendar age": title `.callout` `textPrimary`, the sentence `.label` `textSecondary`, 4 under the title; no marks, no years |
| 3 | "Your numbers" | a `Card` with one paragraph (the window), then `GroupedRow.value` facts, below |
| 4 | "Where the formula comes from" | a `Card` with two paragraphs, then the six studies as rows (input as title `.callout`, citation `.caption` `textTertiary`) |
| 5 | "Confidence and range" | a `Card`, four paragraphs |
| 6 | "What RYFT Age is not" | a `Card`, three paragraphs |

Group 3's facts, from `window` and `model_version` (a fact with no data is left out; with `birth_year_missing` the whole facts block is left out):

| Row | Value | Field |
| --- | --- | --- |
| Model version | "2026.11.3" | `model_version` |
| Days counted | "33" | `window.counted_days` |
| Weeks counted | "5 of 13" | `window.valid_weeks` of `window.weeks` |
| Window | "31 Aug to 29 Nov" | `window.from` to `window.to` |
| Range | "90 percent" | `interval.level` |

Interaction: scroll and close. VoiceOver reads the title, then each group title (a header), then its text; each fact row is one element ("Model version, 2026.11.3"). Reduce Motion: the system's sheet transition only.

## 9. Interactions and motion

- Card to screen: a push (the stack's own transition; the interactive back swipe works). Info circle and the bottom row: the sheet.
- No other control: no share, no copy, no pull-to-refresh on the screen (Insights' refresh reloads the card; the screen reloads when it appears and when `lastUpdated` moves).
- When a reload changes the answer, the changed block cross-fades in 250 ms (`Theme.Motion.quick`); under Reduce Motion it just changes. No count-up, no spring, no entrance sequence.
- `AgeRangeBar`: settles in 250 ms, none under Reduce Motion. `ImportProgressBar`: its own 150 ms ease-out, none under Reduce Motion.
- Pressed rows: `GroupedRow`'s own press fill (8 %); the entry card uses `PressableButtonStyle`.
- Analytics, logs and push carry no RYFT Age value (contract). A tap event, if one is added, carries none.

## 10. Accessibility

Reading order, top to bottom, one element each unless said:

1. Header: Back, "RYFT Age" (header), the info circle ("How this is calculated").
2. Hero: "RYFT Age: 26.0 years, 3.0 years younger than your calendar age of 29." (value: qualifiers and range).
3. "Confidence" (value "Medium. 3 measured, 1 estimated, 0 missing."), then the reason sentence, then the footer.
4. The 28-day sentence.
5. "What counts" (header), the six rows in order, "Together", the footer.
6. "If you changed one habit" (header), each option, the footer.
7. "Last 12 weeks" (header), the chart (label "RYFT Age over the last 12 weeks", value: the latest age), each week, the footer.
8. "How this is calculated" (button, hint "Opens how RYFT Age is calculated"), the wellness footer.

Rules:

- The age and each row are single sentences of the form shown (a subject, a colon, the number with its unit, the years phrase, then the source or state sentence). Years are always spoken as "0.3 years younger", "2.2 years older", or "no effect on your age".
- State is never colour alone, because no colour carries anything here: the mark's shape, the words "Estimated", "Limited", "Not counted", "Preliminary", "younger", "older" and the confidence word do. The marks all pass 3:1 and the meaning is also in the row's words, so they are redundant by design.
- Text contrast: every text token is at least 4.5:1 on its ground (`textTertiary` 4.54 on `surface`). `textTertiary` is not used on `surfaceRaised` (3.9:1); the chips use `textPrimary`.
- Group titles carry the header trait; the screen reads in the order drawn at every size.
- Targets: the info circle, the bottom row, the entry card and the links are at least 44 pt.
- Reduce Motion: section 9. Reduce Transparency: nothing here is translucent. Bold Text and Increase Contrast: the system's; no custom handling.
- No glyph carries meaning alone: the chevron and the info circle each have a label.

Dynamic Type up to AX3 (what reflows):

| Element | Below AX1 | From AX1 to AX3 |
| --- | --- | --- |
| Age numeral | dot grid, 47 pt high | Light 52, scaled (about 78 at AX3), `minimumScaleFactor` 0.5; the two numerals stack |
| Qualifier chips | one row | one chip per row |
| `AgeRangeBar` | full width, 14 + 4 + 16 high | the same; its label scales with the axis font |
| Caption parts (`PartsLine`) | one line | one part per line, no dangling "·" |
| `ConfidenceLine` | one row of three groups (drops to rows if it does not fit) | one group per row; marks scale up to 20 pt |
| Input rows | title and years on one line | years under the title, value line, note line; the mark stays on the title's first line |
| Option rows, history rows | age trailing | age under the title |
| Insights card value row | age, "years", "Calendar age 29" on one line | stacked, left aligned |
| Sheet | medium and large | `.large` from XL; the facts rows stack value under title |
| Group titles | 13 pt | capped at AX3 by `GroupTitle` |

Nothing is truncated: no `lineLimit` except the numerals' own scale factor; every text wraps and the row grows. German is the long case (compound words): the previews include it at AX3.

## 11. Rules the build must keep

- Years and behaviours only. Banned in every string, English and German, and checked by a test over the catalog entries of this feature: risk, disease, diagnos*, biological age, lifespan, longevity,
  "live longer", mortality, and the German equivalents (Risiko, Krankheit, Diagnose, biologisches Alter, Lebenserwartung, Lebensdauer, länger leben, Sterblichkeit). Also no other wearable brand's feature
  name ("Active Zone Minutes" and the like) and no brand name at all in the study text. The citations in group 4 are author and journal names and contain none of these words.
- The name is "RYFT Age" in both languages, with a capital A; never "RYFT-Alter", never "biological age".
- A positive `years` or `delta` is older, a negative one younger; both are always phrased with a word (section 5.4). No minus sign, no plus sign, no arrow on any RYFT Age number.
- Nothing is computed from the answer except presentation: the counts of section 5.2 and the progress fractions are comparisons of fields the platform sent. No year is added, rounded or derived.
- The age never has a placeholder, an unlit grid, a dash or an estimate: while there is no age, there is no numeral.
- No AI-written text and no note block on the screen, the card or the sheet.

## 12. Copy (English source, German proposal)

The catalog key is the English text; `%@`, `%lld` are the builder's placeholders; `{...}` below only names what goes in. German uses "du" as the rest of the app, decimal comma and thousand dots from the locale for numbers that
come from the data (the static numbers in sentences are written as the language writes them: "8,000" / "8.000"). German terms are proposals (the localization editor checks them against the catalog's glossary,
section 14).

### 12.1 Names, units and small words

| English | German |
| --- | --- |
| RYFT Age | RYFT Age |
| Calendar age | Kalenderalter |
| Calendar age {n} | Kalenderalter {n} |
| years | Jahre |
| Range {low} to {high} | Spanne {low} bis {high} |
| Range {low} to {high} years | Spanne {low} bis {high} Jahre |
| {n} days up to {date} | {n} Tage bis {date} |
| Preliminary | Vorläufig |
| High confidence | Hohe Verlässlichkeit |
| Medium confidence | Mittlere Verlässlichkeit |
| Low confidence | Geringe Verlässlichkeit |
| Confidence | Verlässlichkeit |
| High | Hoch |
| Medium | Mittel |
| Low | Niedrig |
| {n} measured | {n} gemessen |
| {n} estimated | {n} geschätzt |
| {n} missing | {n} fehlend |
| {n} years younger | {n} Jahre jünger |
| {n} years older | {n} Jahre älter |
| {n} years (zero) | {n} Jahre |
| no effect on your age (spoken) | ohne Einfluss auf dein RYFT Age |
| RYFT Age doesn't go below 18. | RYFT Age geht nicht unter 18. |
| Couldn't refresh. Last updated {time}. | Aktualisierung nicht möglich. Zuletzt aktualisiert: {time}. |
| Not counted | Nicht gezählt |
| Together | Zusammen |
| How this is calculated | So wird es berechnet |
| Model {version} | Modell {version} |
| Opens RYFT Age (hint) | Öffnet RYFT Age |
| Opens your profile (hint) | Öffnet dein Profil |
| Opens how RYFT Age is calculated (hint) | Öffnet die Erklärung zur Berechnung von RYFT Age |

### 12.2 Hero, card and the 28-day sentence

| Where | English | German |
| --- | --- | --- |
| Sentence, younger | Your habits are worth {n} years younger than your calendar age. | Deine Gewohnheiten entsprechen einem Alter, das {n} Jahre unter deinem Kalenderalter liegt. |
| Sentence, older | Your habits are worth {n} years older than your calendar age. | Deine Gewohnheiten entsprechen einem Alter, das {n} Jahre über deinem Kalenderalter liegt. |
| Sentence, zero | Your habits are worth the same as your calendar age. | Deine Gewohnheiten entsprechen deinem Kalenderalter. |
| Spoken hero and card | RYFT Age: {age} years, {phrase} than your calendar age of {n}. | RYFT Age: {age} Jahre, {phrase} als dein Kalenderalter von {n}. |
| Preliminary progress label | Preliminary: {n} of {m} weeks | Vorläufig: {n} von {m} Wochen |
| Weeks to full (one) | 1 more week of data for a full age. Until then the range is wider. | Noch 1 Woche Daten bis zum vollständigen RYFT Age. Bis dahin ist die Spanne größer. |
| Weeks to full (other) | {n} more weeks of data for a full age. Until then the range is wider. | Noch {n} Wochen Daten bis zum vollständigen RYFT Age. Bis dahin ist die Spanne größer. |
| Weeks to full, card (one) | 1 more week of data for a full age. | Noch 1 Woche Daten bis zum vollständigen RYFT Age. |
| Weeks to full, card (other) | {n} more weeks of data for a full age. | Noch {n} Wochen Daten bis zum vollständigen RYFT Age. |
| 28 days, younger | The last 28 days are worth {n} years younger than your 13-week figure. | Die letzten 28 Tage entsprechen einem Alter, das {n} Jahre jünger ist als dein 13-Wochen-Wert. |
| 28 days, older | The last 28 days are worth {n} years older than your 13-week figure. | Die letzten 28 Tage entsprechen einem Alter, das {n} Jahre älter ist als dein 13-Wochen-Wert. |
| 28 days, zero | The last 28 days match your 13-week figure. | Die letzten 28 Tage entsprechen deinem 13-Wochen-Wert. |

(The spoken `{phrase}` is the years phrase without the number's unit repeated: "3.0 years younger"; in the spoken hero it reads "3.0 years younger than your calendar age of 29".)

### 12.3 Confidence reasons

| Case | English | German |
| --- | --- | --- |
| All four measured | Resting heart rate, steps, sleep and heart-zone minutes are all measured. | Ruhepuls, Schritte, Schlaf und Herzzonen-Minuten sind alle gemessen. |
| Resting heart rate missing | Resting heart rate is not counted. | Der Ruhepuls wird nicht gezählt. |
| Heart-zone minutes missing | Heart-zone minutes are not counted. | Die Herzzonen-Minuten werden nicht gezählt. |
| Sleep estimated | Sleep is estimated from your morning check-in. | Der Schlaf ist aus deinem Morgen-Check-in geschätzt. |
| Heart-zone minutes limited | Heart-zone minutes are limited: heart-rate data was thin. | Die Herzzonen-Minuten sind eingeschränkt: Es lagen wenig Herzfrequenzdaten vor. |
| Preliminary | This is a preliminary age, from fewer than 5 weeks of data. | Das ist ein vorläufiges RYFT Age aus weniger als 5 Wochen Daten. |
| Footer | Confidence rests on resting heart rate, steps, sleep and heart-zone minutes. | Die Verlässlichkeit stützt sich auf Ruhepuls, Schritte, Schlaf und Herzzonen-Minuten. |

### 12.4 Rows: titles, values, sources, states, needs

| Where | English | German |
| --- | --- | --- |
| Title | Resting heart rate | Ruhepuls |
| Title | Steps | Schritte |
| Title | Sleep | Schlaf |
| Title | Heart-zone minutes | Herzzonen-Minuten |
| Title | Cardio fitness (VO₂ max) | Ausdauerfitness (VO₂max) |
| Title | Sleep regularity | Schlafregelmäßigkeit |
| Value | {n} bpm | {n} bpm |
| Value | {n} a day | {n} pro Tag |
| Value | {h} h {m} min a night | {h} Std. {m} Min. pro Nacht |
| Value | {h} h a night | {h} Std. pro Nacht |
| Value | {n} min a week | {n} Min. pro Woche |
| Value | {n} ml/kg/min | {n} ml/kg/min |
| Value | {n} ml/kg/min, against {e} expected | {n} ml/kg/min, erwartet: {e} |
| Value | Varies by {n} min | Schwankt um {n} Min. |
| Source | From Apple Health | Aus Apple Health |
| Source | From your morning check-in | Aus deinem Morgen-Check-in |
| Source | From Apple Health and your morning check-in | Aus Apple Health und deinem Morgen-Check-in |
| Estimated, check-in | Estimated from your morning check-in. | Geschätzt aus deinem Morgen-Check-in. |
| Estimated, both | Estimated: some nights are from your morning check-in. | Geschätzt: Einige Nächte stammen aus deinem Morgen-Check-in. |
| Limited | Heart-rate data was thin, so the real value may be better. Wear your watch by day to fill it in. | Es lagen wenig Herzfrequenzdaten vor, der tatsächliche Wert kann besser sein. Trag deine Uhr tagsüber, um mehr zu erfassen. |
| Need `sex` and `weight` | Add your sex and weight in your profile to count this. | Ergänze Geschlecht und Gewicht in deinem Profil, damit es zählt. |
| Need `sex` | Add your sex in your profile to count this. | Ergänze dein Geschlecht in deinem Profil, damit es zählt. |
| Need `weight` | Add your weight in your profile to count this. | Ergänze dein Gewicht in deinem Profil, damit es zählt. |
| Need `vo2max_reading` | No VO₂ max reading yet. A watch that estimates it will add one. | Noch keine VO₂max-Messung. Eine Uhr, die sie schätzt, liefert sie nach. |
| Need `consent` | Needs your consent to use your profile and fitness data. | Dafür brauchen wir deine Einwilligung, dein Profil und deine Fitnessdaten zu nutzen. |
| Need `watch_resting_hr` | No resting heart rate yet. Wear your watch by day to add it. | Noch kein Ruhepuls. Trag deine Uhr tagsüber, um ihn zu ergänzen. |
| Need `watch_sleep` | Wear your watch at night to measure it. | Trag deine Uhr nachts, um den Schlaf zu messen. |
| Need `more_nights` | Needs at least 7 nights of sleep to count. | Dafür braucht es mindestens 7 Nächte Schlafdaten. |
| Need `more_days` | Needs at least 4 days of heart-zone minutes. New days fill it in. | Dafür braucht es mindestens 4 Tage mit Herzzonen-Minuten. Neue Tage füllen sie auf. |
| Need `daytime_heart_rate`, missing | Little or no heart rate during the day. Wear your watch by day to add it. | Tagsüber wenig oder keine Herzfrequenz. Trag deine Uhr tagsüber, um sie zu ergänzen. |
| No known need | Not enough data yet. | Noch nicht genug Daten. |
| Group title | What counts | Was zählt |
| Group footer | Each line is what that input is worth, in years. Together they add up to the total. | Jede Zeile zeigt, wie viele Jahre dieser Wert ausmacht. Zusammen ergeben sie die Summe. |
| Spoken row | {title}: {spoken value}, {phrase}. {note} | {title}: {spoken value}, {phrase}. {note} |
| Spoken row, missing | {title}: not counted. {need lines} | {title}: nicht gezählt. {need lines} |
| Spoken row, zero | {title}: {spoken value}, no effect on your age. | {title}: {spoken value}, ohne Einfluss auf dein RYFT Age. |

### 12.5 What-if and history

| Where | English | German |
| --- | --- | --- |
| Group title | If you changed one habit | Wenn du eine Gewohnheit änderst |
| Option, steps | {n} steps a day | {n} Schritte pro Tag |
| Option, sleep | {duration} of sleep a night | {duration} Schlaf pro Nacht |
| Option, heart-zone minutes | {n} heart-zone minutes a week | {n} Herzzonen-Minuten pro Woche |
| Option detail | Now {current} · {n} years younger | Jetzt {current} · {n} Jahre jünger |
| Option, spoken | {target} instead of {current} would give a RYFT Age of {age}, {n} years younger. | {target} statt {current} ergäbe ein RYFT Age von {age}, {n} Jahre jünger. |
| Footer | A what-if changes one habit and leaves the rest as it is. It leaves out the slower change in resting heart rate that more activity can bring. | Ein Was-wäre-wenn ändert eine Gewohnheit und lässt alles andere, wie es ist. Die langsamere Veränderung des Ruhepulses, die mehr Bewegung mit sich bringen kann, ist darin nicht enthalten. |
| Empty | No single habit would change your age by 0.1 years or more right now. | Im Moment würde keine einzelne Gewohnheit dein RYFT Age um 0,1 Jahre oder mehr ändern. |
| History title | Last 12 weeks | Letzte 12 Wochen |
| Week | Week ending {date} | Woche bis {date} |
| Chart label | RYFT Age over the last 12 weeks | RYFT Age der letzten 12 Wochen |
| History footer | Each week ends on a Sunday. A past week can change when late data arrives. | Jede Woche endet an einem Sonntag. Eine vergangene Woche kann sich ändern, wenn Daten später eintreffen. |
| History empty | Your weekly values appear here. They grow by one each Sunday. | Hier erscheinen deine Wochenwerte. Jeden Sonntag kommt einer dazu. |

### 12.6 Locked

| Where | English | German |
| --- | --- | --- |
| Card, progress | {n} of {m} weeks | {n} von {m} Wochen |
| Card, caption | Your first RYFT Age appears after {m} weeks of data. A full one takes {f}. | Dein erstes RYFT Age erscheint nach {m} Wochen Daten. Ein vollständiges braucht {f}. |
| Card, birth year | Add your birth year to see your RYFT Age. | Trag dein Geburtsjahr ein, um dein RYFT Age zu sehen. |
| Card, birth year caption | RYFT Age compares your habits with what is typical, in years. It is for adults, from the year you turn 19. | RYFT Age vergleicht deine Gewohnheiten mit dem Üblichen, in Jahren. Es gibt es für Erwachsene, ab dem Jahr, in dem du 19 wirst. |
| Link | Add birth year | Geburtsjahr eintragen |
| Screen heading | Not enough data yet | Noch nicht genug Daten |
| Screen, after the bar | Your first RYFT Age appears after {m} weeks of data. A full one takes {f}, with a narrower range. | Dein erstes RYFT Age erscheint nach {m} Wochen Daten. Ein vollständiges braucht {f}, mit einer engeren Spanne. |
| Screen, what counts as a week | A week counts when it has at least 2 full days. A day is full with steps and a night's sleep, measured or from your morning check-in. | Eine Woche zählt, wenn sie mindestens 2 volle Tage hat. Ein Tag ist voll mit Schritten und einer Nacht Schlaf, gemessen oder aus deinem Morgen-Check-in. |
| Screen, birth year heading | Add your birth year | Trag dein Geburtsjahr ein |
| Spoken card | RYFT Age: not yet. {n} of {m} weeks of data. | RYFT Age: noch nicht. {n} von {m} Wochen Daten. |

### 12.7 The sheet

Group titles, paragraphs and rows, in order. Paragraph breaks are the table rows.

| Where | English | German |
| --- | --- | --- |
| Title | How this is calculated | So wird es berechnet |
| Group 1 title | The formula in words | Die Formel in Worten |
| 1.1 | RYFT Age starts from your calendar age and adds or takes away years. Each input is compared with what is typical, using published figures, and turned into years: younger, older, or no change. | RYFT Age geht von deinem Kalenderalter aus und addiert oder zieht Jahre ab. Jeder Wert wird anhand veröffentlichter Zahlen mit dem Üblichen verglichen und in Jahre umgerechnet: jünger, älter oder unverändert. |
| 1.2 | The inputs are weighted, because habits like steps and heart-zone minutes overlap. RYFT adds the years up. Your RYFT Age is your calendar age plus that total, and never below 18. | Die Werte werden gewichtet, weil sich Gewohnheiten wie Schritte und Herzzonen-Minuten überschneiden. RYFT addiert die Jahre. Dein RYFT Age ist dein Kalenderalter plus diese Summe, aber nie unter 18. |
| 1.3 | Four inputs are always asked for: resting heart rate, steps, sleep and heart-zone minutes. Cardio fitness and sleep regularity count when there is enough data. An input that isn't counted adds 0 years, which can make your result look better or worse than it would with all the data. That is why confidence drops. | Vier Werte werden immer gebraucht: Ruhepuls, Schritte, Schlaf und Herzzonen-Minuten. Ausdauerfitness und Schlafregelmäßigkeit zählen, wenn genug Daten da sind. Ein Wert, der nicht gezählt wird, ergibt 0 Jahre. Das kann dein Ergebnis besser oder schlechter aussehen lassen, als es mit allen Daten wäre. Deshalb sinkt dann die Verlässlichkeit. |
| Group 2 title | Where each number comes from | Woher jede Zahl kommt |
| 2.1 Resting heart rate | The average of your daily resting heart rate from Apple Health, over the days that have one. It needs 4 such days. Above 60 bpm it adds years. | Der Durchschnitt deines täglichen Ruhepulses aus Apple Health, über die Tage, die einen haben. Dafür braucht es 4 solche Tage. Über 60 bpm kommen Jahre dazu. |
| 2.2 Steps | Your average steps a day from Apple Health, without counting iPhone and watch twice. 8,000 is the starting point. More steps take years away, up to 9,000; fewer add years. | Deine durchschnittlichen Schritte pro Tag aus Apple Health, ohne iPhone und Uhr doppelt zu zählen. 8.000 sind der Ausgangspunkt. Mehr Schritte nehmen Jahre weg, bis 9.000; weniger fügen Jahre hinzu. |
| 2.3 Sleep | Your average main night. A measured night comes from Apple Health. On a day without one, your morning check-in counts: that is time in bed, not time asleep. 6 to 9 hours adds nothing; outside that range adds years. | Deine durchschnittliche Hauptnacht. Eine gemessene Nacht stammt aus Apple Health. An einem Tag ohne gemessene Nacht zählt dein Morgen-Check-in: Das ist die Zeit im Bett, nicht die Schlafzeit. 6 bis 9 Stunden fügen nichts hinzu; außerhalb davon kommen Jahre dazu. |
| 2.4 Heart-zone minutes | RYFT counts these from your heart rate. A minute at 40 to 59 percent of your heart-rate reserve counts once; 60 percent or more counts twice. RYFT shows seven times your daily average, as minutes a week. Under 115 adds nothing; more takes years away, up to 500. | RYFT zählt sie aus deiner Herzfrequenz. Eine Minute bei 40 bis 59 Prozent deiner Herzfrequenzreserve zählt einfach, bei 60 Prozent oder mehr doppelt. RYFT zeigt das Siebenfache deines Tagesdurchschnitts, als Minuten pro Woche. Unter 115 kommt nichts dazu; mehr nimmt Jahre weg, bis 500. |
| 2.5 Cardio fitness | Your latest VO₂ max reading from Apple Health in the last 91 days, compared with the value expected for your age, sex and weight. Above it takes years away; below it adds years. It needs your sex and weight. | Deine letzte VO₂max-Messung aus Apple Health in den letzten 91 Tagen, verglichen mit dem Wert, der für dein Alter, Geschlecht und Gewicht zu erwarten ist. Darüber nimmt sie Jahre weg, darunter fügt sie Jahre hinzu. Dafür braucht es dein Geschlecht und dein Gewicht. |
| 2.6 Sleep regularity | How much the midpoint of your sleep moves from night to night, over at least 7 nights. 30 minutes or less adds nothing; more adds years. | Wie stark die Mitte deines Schlafs von Nacht zu Nacht wandert, über mindestens 7 Nächte. 30 Minuten oder weniger fügen nichts hinzu; mehr fügt Jahre hinzu. |
| 2.7 Calendar age (title: Calendar age) | This year minus your birth year. RYFT knows only the year, so it can be up to a year more than your real age. RYFT Age starts in the year you turn 19. | Dieses Jahr minus dein Geburtsjahr. RYFT kennt nur das Jahr, deshalb kann es bis zu ein Jahr über deinem tatsächlichen Alter liegen. RYFT Age gibt es ab dem Jahr, in dem du 19 wirst. |
| Group 3 title | Your numbers | Deine Zahlen |
| 3.1 | RYFT looks at your last 91 days, in 13 weeks. A week counts when it has at least 2 full days, each with steps and a night's sleep. From 2 counted weeks you get a preliminary age; from 5, a full one. | RYFT betrachtet deine letzten 91 Tage in 13 Wochen. Eine Woche zählt, wenn sie mindestens 2 volle Tage hat, jeweils mit Schritten und einer Nacht Schlaf. Ab 2 gezählten Wochen gibt es ein vorläufiges RYFT Age, ab 5 ein vollständiges. |
| Fact | Model version | Modellversion |
| Fact | Days counted | Gezählte Tage |
| Fact | Weeks counted | Gezählte Wochen |
| Fact value | {n} of {m} | {n} von {m} |
| Fact | Window | Zeitraum |
| Fact value | {from} to {to} | {from} bis {to} |
| Fact | Range | Spanne |
| Fact value | {n} percent | {n} Prozent |
| Group 4 title | Where the formula comes from | Woher die Formel kommt |
| 4.1 | The formula comes from a published preprint that has not yet been peer reviewed: Lee, Esmaeilpour et al., arXiv 2611.08568, November 2026. It turns figures from earlier studies into years. RYFT uses its published parameters unchanged. | Die Formel stammt aus einem veröffentlichten Preprint, der noch nicht von Fachleuten begutachtet wurde: Lee, Esmaeilpour et al., arXiv 2611.08568, November 2026. Sie rechnet Zahlen aus früheren Studien in Jahre um. RYFT übernimmt die veröffentlichten Parameter unverändert. |
| 4.2 | The parameters were not fitted to or tested on RYFT users. | Die Parameter wurden nicht an RYFT-Nutzern angepasst oder getestet. |
| Study, resting heart rate | Zhang, Shen and Qi, CMAJ, 2016 | Zhang, Shen und Qi, CMAJ, 2016 |
| Study, steps | Master et al., Nature Medicine, 2022 | Master et al., Nature Medicine, 2022 |
| Study, sleep | Daghlas et al., Journal of the American College of Cardiology, 2019 | Daghlas et al., Journal of the American College of Cardiology, 2019 |
| Study, heart-zone minutes | Kany et al., Circulation, 2024; Wei et al., European Heart Journal, 2026 | Kany et al., Circulation, 2024; Wei et al., European Heart Journal, 2026 |
| Study, cardio fitness | Mandsager et al., JAMA Network Open, 2018 | Mandsager et al., JAMA Network Open, 2018 |
| Study, sleep regularity | Huang, Mariani and Redline, Journal of the American College of Cardiology, 2020 | Huang, Mariani und Redline, Journal of the American College of Cardiology, 2020 |
| Group 5 title | Confidence and range | Verlässlichkeit und Spanne |
| 5.1 | Confidence is high, medium or low. Each of resting heart rate, steps, sleep and heart-zone minutes that is estimated, limited or missing counts one point, and so does a preliminary age. No points is high, one is medium, two or more is low. Cardio fitness and sleep regularity don't change it. | Die Verlässlichkeit ist hoch, mittel oder niedrig. Ruhepuls, Schritte, Schlaf und Herzzonen-Minuten zählen je einen Punkt, wenn sie geschätzt, eingeschränkt oder nicht vorhanden sind; ein vorläufiges RYFT Age zählt ebenfalls einen. Kein Punkt ist hoch, einer mittel, zwei oder mehr niedrig. Ausdauerfitness und Schlafregelmäßigkeit ändern sie nicht. |
| 5.2 | The range comes from your own days. RYFT draws them again 1,000 times, with repeats, computes your age each time, and shows the middle 90 percent. It shows how much your days vary. Confidence shows what the data can't say. Both matter. | Die Spanne stammt aus deinen eigenen Tagen. RYFT zieht sie 1.000-mal neu, mit Wiederholungen, berechnet jedes Mal dein RYFT Age und zeigt die mittleren 90 Prozent. Sie zeigt, wie stark deine Tage schwanken. Die Verlässlichkeit zeigt, was die Daten nicht sagen können. Beides zählt. |
| 5.3 | The 28-day sentence compares the total of your 4 newest weeks with the total of all 13 weeks, using only inputs that both have. | Der Satz zu den letzten 28 Tagen vergleicht die Summe deiner 4 neuesten Wochen mit der Summe aller 13 Wochen, nur mit Werten, die beide haben. |
| 5.4 | The what-if changes one habit and recomputes. It is static: more activity also lowers resting heart rate over time, which it doesn't show. | Das Was-wäre-wenn ändert eine Gewohnheit und rechnet neu. Es ist statisch: Mehr Bewegung senkt mit der Zeit auch den Ruhepuls, was es nicht zeigt. |
| Group 6 title | What RYFT Age is not | Was RYFT Age nicht ist |
| 6.1 | RYFT Age compares your habits with what is typical, in years. It is information, not a measurement of your body and not a medical statement. It is not a forecast. | RYFT Age vergleicht deine Gewohnheiten mit dem Üblichen, in Jahren. Es ist eine Information, keine Messung deines Körpers und keine medizinische Aussage. Es ist keine Vorhersage. |
| 6.2 | The study is observational: its figures describe groups of people, not what one habit does for you. | Die Studie ist eine Beobachtungsstudie: Ihre Zahlen beschreiben Gruppen von Menschen, nicht was eine einzelne Gewohnheit für dich bewirkt. |
| 6.3 | The study used data from one kind of wearable. RYFT reads yours through Apple Health. Resting heart rate and VO₂ max are each device's own estimate, so they can read a few points apart. | Die Studie nutzte Daten einer bestimmten Art von Wearable. RYFT liest deine über Apple Health. Ruhepuls und VO₂max sind jeweils die eigene Schätzung des Geräts und können einige Punkte abweichen. |

## 13. Contract field map

| Contract field | Shown by |
| --- | --- |
| `status` `ok` / `preliminary` | the card and the screen (sections 4, 5); `preliminary` adds the chip, the weeks block and the card's weeks line |
| `status` `locked` | the locked card and screen (sections 4, 7) |
| `status` `unavailable`, unknown | nothing (section 2) |
| `age` | the dot numeral (screen), the Light number (card), `AgeRangeBar` marker, the spoken hero and card |
| `chronological_age` | the calendar numeral beside the age, the sentence's spoken form, `AgeRangeBar`'s tick and its label |
| `delta` | the hero sentence and the card sentence, the "Together" row. Never summed or recomputed |
| `interval.low`, `.high` | `AgeRangeBar` band, the "Range ... to ..." caption (screen and card) |
| `interval.level` | the sheet's "Range" fact ("90 percent") |
| `confidence` | the chip (not for high), `ConfidenceLine`'s word, the card's qualifier part, the history row's part |
| `trend` | block C's sentence; absent when null |
| `window.from`, `window.to` | the sheet's "Window" fact; "up to {to}" in the hero caption |
| `window.days`, `window.weeks` | the sheet's paragraph ("91 days, 13 weeks"), the "{n} of {m}" weeks fact |
| `window.valid_weeks` | the preliminary progress ("2 of 5 weeks", weeks to full), the sheet's "Weeks counted" fact; the locked card's fallback progress |
| `window.counted_days` | the hero caption ("33 days"), the sheet's "Days counted" fact |
| `floor_applied` | the hero's "RYFT Age doesn't go below 18." line, the card's qualifier part; hides the what-if |
| `locked.reason` | which locked card and screen (section 7); unknown: nothing |
| `locked.progress.valid_weeks`, `.weeks_for_preliminary`, `.weeks_for_full` | "1 of 2 weeks", the progress bar fraction, "A full one takes 5" |
| `components[]` order | the order of the six rows; an unknown `input` is skipped |
| `components[].input` | the row's title and value format |
| `components[].value` | the value line; null: no value line at all |
| `components[].unit` | not displayed (the input decides the unit); open |
| `components[].years` | the trailing years phrase, as given |
| `components[].state` | `limited`: the half mark and the limited note; `missing`: the empty mark, "Not counted" |
| `components[].quality` | the mark; `estimated`: the estimated note |
| `components[].source` | the note's source line ("From Apple Health"); null: no source line |
| `components[].needs` | the need lines (section 5.4); unknown: ignored; `sex`/`weight`: the Profile action |
| `components[].expected` | the VO2 max value line ("against 35.8 expected") |
| `options[]` | one `AgeOptionRow` each: `input` the behaviour, `target` its text, `current` "Now ...", `years_gained` "... years younger", `age` the trailing age; `unit` not displayed |
| `history[]` | block F, the 12 newest: `week_end` the title, `age` trailing, `delta` the phrase, `status` "Preliminary", `confidence` its part; the line over `age`. `window_from`, `chronological_age`, `valid_weeks`, `floor_applied`, `interval`, `components`, `computed_at` are not shown (they are in the export) |
| `model_version` | the bottom row's value ("Model 2026.11.3"), the sheet's "Model version" fact |
| `404` (no code), `403` (any), network error | section 2 |

## 14. Previews the builder must produce (dark; the app is dark only, ADR 0016)

Data come from the four fixtures plus hand-built cases in `Preview/MockData.swift`. Each screen preview also at AX3 where marked.

Design components (each with a `.preferredColorScheme(.light)` preview that renders the same, and an AX3 preview):

- `ConfidenceLine`: high; medium; low; zero counts; `.inline`; German.
- `ConfidenceMark`: the three kinds side by side.
- `AgeRangeBar`: inside the range with a far calendar age; at the floor; a wide preliminary range; low equal to age; no reference.

The screen (`RyftAgeView`), the previews named as listed, each in English; the first three also in German and at AX3:

1. "RYFT Age · full" (`age_ok`: 26.0, high, one option, 12 weeks (4 stored))
2. "RYFT Age · preliminary" (`age_preliminary`: 44.4, older than the calendar age, no trend, three options, weeks to full)
3. "RYFT Age · check-in only" (`age_check_in_only`: sleep estimated, resting heart rate and heart-zone minutes missing, low confidence)
4. "RYFT Age · no sex or weight" (`age_no_sex_weight`: `vo2max` missing with `needs` `sex`, `weight`, the profile action)
5. "RYFT Age · limited heart rate" (heart-zone minutes `limited`, medium confidence, VO2 max with `expected`)
6. "RYFT Age · floor" (18.0, `floor_applied`, no options, the floor line)
7. "RYFT Age · stale" (any state with the "Couldn't refresh" part)
8. "RYFT Age · history rebuilding" (`history` empty with an age)
9. "RYFT Age · locked, not enough data" (1 of 2 weeks)
10. "RYFT Age · locked, birth year"
11. "RYFT Age · locked, stored weeks" (locked with a non-empty `history`)
12. "RYFT Age · AX3" (full), "RYFT Age · check-in only · AX3", "RYFT Age · German · AX3" (long compound words)
13. "RYFT Age · How this is calculated" (the sheet, with data; and locked with no model version), plus AX3
14. "AgeInputRow · every state" (a board: measured, both sources, estimated check-in, estimated both, limited, missing for each `needs` value, zero years, younger, older, VO2 max with and without `expected`), default and AX3

The Insights card (`AgeEntryCard`), each state on its own and then in the page:

15. "Insights card · full" (high)
16. "Insights card · low confidence"
17. "Insights card · preliminary" (weeks line)
18. "Insights card · floor"
19. "Insights card · stale"
20. "Insights card · locked, 1 of 2 weeks"
21. "Insights card · locked, birth year"
22. "Insights card · AX3" (low confidence; and locked)
23. "Insights · RYFT Age" (the page with the card between the tile and Habits) and "Insights · RYFT Age hidden" (identical to today's page)

Tests (not previews): the hiding matrix of section 2 (flag off, config not loaded, `404`, `403` with each code, `unavailable`, unknown `status`, unknown `locked.reason`, decode failure, errors with no earlier answer) shows no card and no screen;
the sum of `components[].years` in tenths equals `delta` in tenths for the four fixtures; the years phrase helper (negative, positive, zero, negative zero, 10.0); the banned-word check of section 11 over this feature's strings; the confidence counts for the four fixtures.

## 15. Contract gaps, and open design questions

Gaps for `docs/API_REQUESTS.md` (neither blocks the build):

1. Weeks to a full age for `preliminary`: `locked.progress` is null, so the screen uses the constant 5 against `window.valid_weeks`. Request: return `weeks_for_full` (and `weeks_for_preliminary`) on `preliminary` too, or document 5 as a stable constant.
2. The reason for a lower confidence is re-derived on the phone from the components and the documented rule (section 5.2). If the rule moves, the sentence can drift. Request (optional): a `confidence_reasons` list of input names and `preliminary` in the response.

Not API gaps but dependencies: the sex and weight editors in Profile (PR 1, #170) before the profile action works; the birth year menu already exists in Profile, Body and baselines. The consent step stays out (plan decision), the export of `history` and the 180-day recompute stay open in the plan.

Open design questions for the lead:

1. The dot numeral on a fourth screen. This spec gives the age the one dot numeral on the pushed screen (Insights stays without one). If the dot numeral is reserved for the three metrics, use the Light 52 numeral instead; nothing else changes.
2. Ink only. The age marker could be Volt (a position marker like the ruler needle); this spec says no, because Volt is a closed list and the age sits beside a numeral that already marks it. Say if you want it.
3. The three-mark line counts the four inputs that move confidence and maps `limited` to the estimated mark. Counting all six would show "missing" for a VO2 max that never changes confidence.
4. The profile action for `sex` and `weight` and the birth year link leave the screen; an inline picker for the birth year on the locked card would avoid that, at the cost of coupling to the Profile editor's save logic.
5. The study citations (authors and journals, no affiliation, no wearable brand) in the sheet: for review by privacy and legal.
6. German terms are proposals and were not checked against the catalog's glossary (the catalog could not be searched in this session): Verlässlichkeit (confidence), Herzzonen-Minuten, Was-wäre-wenn, Spanne, Ausdauerfitness, Morgen-Check-in. The localization editor decides.
