# Coach A4, steps 3–5: design spec (T0, RFT-171)

For the ios-developer (T3, T6, T7) and the localization-editor (T4, T8). Extends `docs/work/2026-12-03-coach-a4-brief-card/design-spec.md`
("steps 1–2 §n" below); nothing there is contradicted except where §0 says so. Contract: `build/contract/pr281.diff`
(status), `pr316.diff` (brief, setup, push strings), `pr324.diff` (guardrail push). The canvas "RYFT · Coach" is not
reachable: each section names its artboard so the owner can compare. Dark only (ADR 0016): previews are dark, AX3 and German.

Rules of steps 1–2 §1 hold everywhere: existing tokens only, no new colour, no `GlowTile`, no `DotNumeral`, `signal` only on
a needle, sentence ink `textSecondary`, never `textTertiary` on `surfaceRaised`, no spinner, 250 ms and a cut under Reduce
Motion, wellness language, nothing asks for Plus, descriptive only.

## 0. Decisions, and where this differs from steps 1–2

| # | What | Why |
|---|---|---|
| D10 | **Status words are the user's own plain words:** `No status`, `Sick`, `Injured`, `Travelling`, `On a break`. An unknown wire value reads `On a break`. Details in §1. | The word is the user's statement shown back, never RYFT's reading of them. Softer euphemisms read as a judgement and translate badly. |
| D11 | **`coach.line.paused` changes:** "Rest up. Your training range is paused until you change your status." becomes "Your training range is paused until you change your status." | "Rest up" is advice. It is wrong for a traveller or someone on a break and borders on a medical instruction for the other two (invariant 10, plan 13.10 item 2). One key, EN + DE. |
| D12 | **The status word never appears on the Today card, the Why sheet, a coach row, a push, analytics or a log.** It appears in the status sheet, in a trend's bracket (and its legend and VoiceOver sentence) and in the data export. | A screenshot of Today must not say "Sick". The trend is the user's own history, two taps in. |
| D13 | **The status sheet offers a "From" date** (today back to 30 days, the contract's bound) next to "Until". Plan 13.8 asked only for the end date. | The contract allows it and people notice they were unwell two days ago. It is one chip row; the owner can cut it. Default Today. |
| D14 | **Status days are also left out of Min and Max, the "vs 7 d" change and the usual range**, not only the average. | A sick night is the minimum by definition. Leaving it out of Avg but not Min would contradict the outline. One legend sentence says which. |
| D15 | **Coach rows show their noun as the first caption** (`Strain range`, `Fuel plan`, `Sleep window`, the existing `coach.row.*` keys, until now VoiceOver only). Fitness keeps no needle (Strain's hero ruler is right above) and says "so far" in words. | A bare `11.2–15.2` next to the Strain hero or `2,900` beside "Intake summary" is ambiguous. Steps 1–2 §10 said no captions. |
| D16 | **Setup is one sheet with up to three steps**, shown only for the missing codes; `consent` is never a step: it opens the existing consent screen. | The contract says so: "the app offers the consent screen, not the Nutrition setup" (`pr316.diff` line 974). The brief's "nutrition access" for consent is the code `nutrition_access`, a different thing (§7.3). |
| D17 | **The Sleep row sits in Day mode only**, not in Bedtime. | Bedtime shows the planner's three bedtimes for a chosen wake time. The brief's window next to it would be two bedtimes on one screen. Owner question Q3. |

## 1. Status words (medical-device line, plan 13.10 item 2)

| Wire | Sheet row | Trend bracket and legend | German |
|---|---|---|---|
| `normal` | `No status` | (none) | Kein Status |
| `sick` | `Sick` | `Sick` | Krank |
| `injured` | `Injured` | `Injured` | Verletzt |
| `travelling` | `Travelling` | `Travelling` | Unterwegs |
| `on_break` | `On a break` | `On a break` | Auszeit |
| any other string | `On a break` (selects that row) | `On a break` | Auszeit |

Why the plain words pass. The App Store checklist forbids words RYFT would use to **assess** (diagnose, detect, illness,
treatment, disease, risk). These four are labels the user chose for themselves, and "Feeling sick" and "You noted
travelling." already ship in the Journal. RYFT adds no cause, no body part, no duration, no advice, no return-to-training
guidance, and never compares a status with a number. Three guards: (1) D12; (2) the sheet footnote says "RYFT doesn't assess
your health" and carries the app's existing disclaimer line, "RYFT is a wellness tool, not a medical device. Talk to a
doctor about health concerns." (reused string); (3) saving a non-normal status already needs a consent that names it
(`403 consent_required`, §2.4). Rejected: `Unwell` (softer but reads as RYFT's judgement, and has no clean German word) and
`Hurt` (ambiguous).

## 2. Status sheet (artboard `coach/status-sheet`; PR A)

**Purpose.** Tell RYFT how today is, in one tap and one save, and end it just as easily. Opened only from the card's status
control, only while `today.recommendation` is on (a `404` on a non-normal `PUT` hides the control, so the sheet never opens
for it).

### 2.1 Frame
`SheetFrame(Text("Status"), closeLabel: Text("Close")) { PillButton("Save", size: .compact, systemImage: PillButton.Icon.confirm, busy:) } pinned: { notice } content: { … }`
(the check-in sheet's pattern). Grabber visible (frame default), close circle visible, detents `.large` only: five rows and
the date group do not fit a half sheet without a scroll inside a scroll. `presentedRoot()`. Presented by one modifier
(`statusSheet(_:)`) as `coachWhySheet` is, closed by the same owner/flag changes (a flag turning off closes it, nothing local
is dropped).

### 2.2 Anatomy (top to bottom; 24 between groups, `Theme.Metrics.sectionSpacing`)

| Block | Content | Type / ink |
|---|---|---|
| Pinned notice (under the header, §2.4) | `InlineMessage`, only when there is one | as `InlineMessage` |
| Now | Only when a non-normal status is current: label `Now` then `Travelling · until Sat 14 Dec` or `Travelling · until you change it` | label `ryft(.label)` `textSecondary`; value `callout` `textPrimary`; 4 between |
| Status | `GroupedCard`, five `GroupedRow.select` rows in this order: No status, Sick, Injured, Travelling, On a break. Title only; the "No status" row has a detail line (below) when a status is current | row title `callout` `textPrimary`; selected = the row's checkmark and `isSelected` |
| When (only while a status other than `No status` is selected; appears with 250 ms opacity) | `GroupedCard` titled `When`: row 1 `From` with a date chip (`ValueChipRow`, `Today` by default, range today − 30 … today); row 2 `Until I change it` (select, default); row 3 `Until a date` (select), and when chosen a row `Last day` with a date chip (range From … today + 180, default From + 6 days) | as the Journal reminder's chips |
| Footnote | the footer sentence, then the disclaimer line | `caption` `textSecondary` |

"No status" detail, shown only while a status is current: `Ends your status from today. Earlier days keep it.` (contract:
`PUT normal` ends the period that covers today and removes later ones; past days keep theirs).

Rules. Opening preselects the current status (or `No status`) and, for a current period with an end, `Until a date` with its
end; **From always starts at Today** (a `PUT` of the same status from today joins the running period, so the sheet never
needs to re-send an old start, which could exceed 30 days). If From moves after Last day, Last day moves to From. Save is
disabled while nothing differs from what is stored. Selecting a row does not save; Save does. Nothing in the sheet is
persisted locally before the write succeeds.

### 2.3 Write and after
Save sends `PUT /v1/me/status` (`status`; `from` only when moved off Today; `until` only for `Until a date`); `No status`
sends `status: normal`. Success: the sheet closes, VoiceOver announces `Status saved. Your training range is paused.` or
`Status removed.`, and the brief reads again (design note). The card keeps its old content until the read answers (no
spinner, no pending flash), then cross-fades 250 ms (a cut under Reduce Motion). If the re-read fails the card keeps what it
had; the next foreground read corrects it (note for the architect: the control's words follow the brief's stance, so they can
lag a successful write by one read).

### 2.4 States

| State | Trigger | Shows |
|---|---|---|
| Current known | `GET /v1/me/status` answered, `current != null` | `Now` line |
| Current unknown | read pending or failed | no `Now` line, nothing greyed, no spinner; the sheet works (the write is the truth) |
| Saving | write in flight | Save `busy`, rows and chips at 35 % (`GroupedListSpec.disabledOpacity`), close circle disabled, interactive dismiss off |
| Consent | `403 consent_required` | pinned neutral notice, glyph `hand.raised` (as the check-in's), no error colour: `Saving a status needs your consent to a privacy policy that names it.` and the text button `Review consent`, which opens the existing consent screen (`onboarding.show(.consent)`, as Profile → Review consent). Nothing stored; the selection stays; Save stays enabled and the notice goes when consent is current |
| Offline | no connection (`model.online` false) | pinned notice, glyph `wifi.exclamationmark`: `You're offline. RYFT can't change your status until you're back online.` Save disabled. Nothing is queued: a status changes the plan, so it is not applied later behind the user's back |
| Failed | `5xx`, `429`/`503` (honour `Retry-After`), transport | pinned notice, glyph `exclamationmark.circle`: `RYFT couldn't save your status. Nothing was changed.` with Details (status, request ID) and `Try again` |
| `404` for non-normal | flag off | the control was hidden; if it happens while open the sheet closes |
| Removing | `No status` selected, Save | as Saving; success announces `Status removed.` |

### 2.5 Interactions, motion, access
44 pt minimum on every row and chip; chips stack under their label from AX1 (`ValueChipRow` does). The `When` group's
appearance is the only motion (250 ms opacity, a cut under Reduce Motion). AX3: single column, row titles wrap, Save stays
in the header, the pinned notice may take several lines and the body scrolls under it. Keyboard: none (date chips are
wheels/compact pickers).
VoiceOver order: header (Close, title, Save) → notice → `Now` → the five rows (`Travelling, selected`, hint none) →
`When` (heading) → `From, Today` (button) → `Until I change it, selected` → `Until a date` → `Last day, Sat 14 Dec` →
footnote. The card behind is hidden while the sheet is up (sheet root `.contain`).

## 3. Paused brief on Today (artboard `coach/today-brief-paused`; PR A)

Confirms steps 1–2 §3.3 "Paused" and wires the control. Changes: the control's action is now live (`onStatus` non-nil, six
elements), and the line text changes (D11).

| Part | Paused card |
|---|---|
| Header | kicker `Today's brief`, stance `Paused`, line `Your training range is paused until you change your status.` |
| Train | value `–`, ticks only, caption `No range while your status is set` (no link, no needle) |
| Fuel | as served: the plan, and the tag `Deficit paused today` when the contract says so (`sick` makes the plan protective; the other three change nothing in the plan, so no tag). Never a status word |
| Recover | the window as served (a status pauses the range only) |
| Confidence | as served |
| Status control | `Your status is set. Change it`, opens the status sheet |
| Guardrail | not shown while paused (the contract serves none without the fuel pillar's signals; if one is served it still shows, under Fuel, as §6) |

VoiceOver (six): `Paused. {line}` → Train `No range while your status is set` → Fuel → Recover → Confidence →
`Your status is set. Change it.` (button). Status ends by date: the next morning's brief is simply normal; no welcome-back
line, no count of days, no streak.

## 4. Status days in trends (artboard `coach/trend-with-status`; PR A)

**Purpose.** A day the user marked is shown, not hidden, and never counted. Read it as three signals that are not colour:
the mark is outlined or dotted, a labelled bracket spans the days, and the legend and VoiceOver say the days are left out.

### 4.1 Input and vocabulary
`Trend.status_periods` (unclipped, newest first, never overlapping, `until: null` = open). A **span** is a period clipped to
the window. A **marked day** is a day inside a span. Names from §1; unknown reads `On a break`.

### 4.2 Line charts (`TrendChart`, `TrendLine`)

| Part | `TrendChart` (expanded card, Today's trends tile) | `TrendLine` (collapsed card, 48 pt, no axes) |
|---|---|---|
| Series | A segment is solid only when both of its days are unmarked; otherwise it is **dotted**: `ChartStyle.statusLine`, the line's width (1.5), round caps, dash `[0.1, 3.5]`, the series colour | the same rule at 1.4, dash `[0.1, 3]` |
| Markers | no marker on a marked day; today's marker, if today is marked, is the hollow one (ring in the series colour, `surface` fill, as the min/max marker); min/max markers use unmarked days only | none (as now) |
| Scale | spans all values, marked ones included (they are drawn); baseline, band and thresholds unchanged | as now |
| Bracket | strip under the chart (§4.4) | 8 pt strip under the line (line and 3 pt end ticks, no label) |
| Scrub | on a marked day the readout shows value, date and the status name where the delta goes; no delta | not interactive |

### 4.3 Bar charts
No `TrendChart` card draws bars today (every metric is a line). The rule exists so a bar variant and Sleep's nightly bars
(Week and Month, which can read `DailyScore.athlete_status` per day) follow it: **a marked day's bar has no fill and a 1 pt
outline in its own colour** (a stacked night keeps each stage's colour as the stroke), the bar's footprint and corner radius
unchanged (the stroke is inset by half its width), the bracket strip below the axis labels. The bar's Average rule line is
computed from unmarked nights. Sleep's bars are in scope for PR A only if the developer finds it cheap; the line charts are
the requirement.

### 4.4 The bracket strip (new primitive `StatusBracketStrip`, `Design/`)

| Part | Spec |
|---|---|
| Position | directly under the chart's x-axis labels, 4 pt gap, spanning the plot's x positions (read from `ChartProxy`; never re-derived) |
| Mark | a 1 pt line in `textSecondary` with 5 pt end ticks pointing up toward the data; the tick is omitted on a side where the period continues past the window (an open `until` or an earlier start) |
| Width | at least 6 pt (a one-day span at 90 d); adjacent spans keep 2 pt between their marks (1 pt inset each side) |
| Label | the status name, `ryft(.axis)` `textSecondary`, 4 pt under the line, starting at the bracket's leading edge. Shown only if it fits before the next bracket (minus 6 pt) or the plot's trailing edge; otherwise the bracket has no label and the legend carries the name |
| Overlap | the contract never overlaps; if it ever does, the later `from` owns the shared days and the second bracket takes a second row 14 pt lower |
| Height | `@ScaledMetric(relativeTo: .caption2)` 22 pt at default |
| AX | label stays one line; at AX3 the strip keeps its brackets and moves every label to the legend |

### 4.5 Legend, stats, note
Legend (caption, `textSecondary`, wraps), under the strip, only when a span overlaps the window:
`Outlined days have a status and are left out of Avg, Min and Max.` then, only for brackets whose label did not fit, one line
`Travelling · 10–14 Nov  ·  On a break · since 2 Dec` (locale interval format). The `Avg · Min · Max` row is computed from
unmarked days. Collapsed card: the usual range, the "vs 7 d" change and the note's `Avg …` use unmarked days; when the newest
value is on a marked day the change is replaced by `Status day` (caption, `textSecondary`; generic on purpose, D12). When
every day in the window is marked the note reads `No average: every day has a status` and the stats read `–`.

### 4.6 VoiceOver
The chart element keeps its label and gains, after the existing "Latest …, average … over N days" sentence: `{N} days with a
status are left out of the average.` then one sentence per span `Travelling from Tue 10 Nov to Sat 14 Nov.` /
`On a break since Wed 2 Dec, no end date.` The collapsed card's spoken value gains the first sentence only. The audio-graph
descriptor lists unmarked points only.

### 4.7 Motion
Spans arrive with the chart's own 250 ms `chartAppear`; nothing else. Reduce Motion: instant.

## 5. Coach rows (artboards `coach/row-fitness`, `coach/row-nutrition`, `coach/row-sleep`; PR B)

`CoachRow` (steps 1–2 §10) stays one button. Gate for all three: `app.structure_v2` and `today.recommendation` and the brief is
shown, from the same `CoachBriefModel` as Today (no second read). Kicker `Today's brief · {Stance}`; stale `From yesterday ·
Sun 17 Jan` (nothing greyed). Each opens the Why sheet at its section (`.training`, `.fuel`, `.recovery`). Appears and goes
with 250 ms opacity (a cut under Reduce Motion); the content below moves with it, no placeholder is kept.

| | Fitness (Strain tab) | Nutrition tab | Sleep, Day mode |
|---|---|---|---|
| Where | after `StrainTiles`, before `FitnessLoadSection`; 12 above (`tilesGap`), 24 below (`sectionGap`) | first block under the day header and any error, above `Intake summary`; group spacing | after the tile grid and the Health hint, before `SleepNightCards`; 12 (`cardGap`) |
| Only when | the shown day is today | the shown day is today | the shown night is the latest (wake day today); not in Week, Month, Bedtime |
| Value | `11.2–15.2` `of 21` | `2,900` `kcal` | `22:00–22:30` |
| Graphic | compact ruler, strain band, **no needle** | none; one wrapping line of the three `MacroMark` values | compact ruler 21:00–00:00 with the sleep band |
| Captions (each caption line, `caption` `textSecondary`) | `Strain range`, then `12.4 so far · in the range` (below / above / `Not scored yet today` as steps 1–2 §4.1) | `Fuel plan`, then the tag (`Deficit halved today`, `Deficit paused today`), then the served-delta line | `Sleep window`, then `Need 8:15 · wake 06:30` |

**Nutrition's delta line** is the Why sheet's own sentence, one source: `+250 kcal vs yesterday's plan` or, on a rest day with
served macro deltas, `−288 kcal vs yesterday's plan: less carbohydrate on a rest day, protein unchanged.` (protein "unchanged" only when
a served `0`; an omitted delta says nothing). An increase on a rest day gets the plain line, never "eat more because you
rest". Dated on a stale brief. When fuel is not counted yet (`confidence.fuel missing`) the row adds `Fuel counts once 2 of
your last 3 days are logged.` (it is the screen where food is logged).

| State | Fitness | Nutrition | Sleep |
|---|---|---|---|
| Stale | dated kicker, band only, no "so far" line | dated kicker, plan, dated delta | dated kicker, window |
| Paused (status) | value `–`, pending ruler, caption `No range while your status is set` | plan as served | window as served |
| No range (calibrating / no recovery / other) | the §4.1 no-range caption, no link | n/a | n/a |
| No plan | n/a | value `–`, captions `No fuel plan yet` and the setup line; **the whole row opens setup** (`Set up`; consent missing: opens the consent screen) and its hint says so | n/a |
| No window | n/a | n/a | value `–`, pending ruler, `No sleep window yet`, `It appears once RYFT knows your usual wake time.` |
| Hidden | flag off, `404`, `structure_v2` off, another day, brief gone | same | same, and any mode but Day |

AX3: kicker, value, graphic, then each caption on its own line; macros one per line; the row grows.
VoiceOver, one element, `isButton`, hint `Opens how today was decided` (`Opens setup` / `Opens your consent` for the no-plan row),
in tab reading order where it sits: `Today's brief, Ease. Strain range 6.7 to 10.7 of 21. 2.4 so far, below the range.`
Nutrition adds the macros and tag; Sleep `Sleep window 21:15 to 21:45. Need 8 hours 15 minutes, wake at 06:30.`

## 6. Guardrail state on Today (artboard `coach/guardrail-fuel-first`; PR C)

Confirms steps 1–2 §8; no visual change. `GuardrailPanel` ("Fuel first") sits inside the card directly under the Fuel row on
`surfaceRaised`, radius 14, padding 12, no icon, no tint, no warning colour, only `textPrimary` and `textSecondary`. The
stance is `Recover`; Train's range is the lighter one as served. AX3 and German as steps 1–2 §8. VoiceOver: seven elements.

**Why sheet.** The Fuel section opens with the same `GuardrailPanel` (one component, one set of strings), above the deficit
sentence, so the sheet names it: `Fuel first`, `Since Sat 16 Jan`, what changed, what brings it back. A lever whose sentence
equals the panel's "what brings it back" is left out of `What could change this` (the line would be said twice); if that
empties the section it is omitted.

**Arrival.** The `COACH_GUARDRAIL` push opens the day's page (`ryft.url`), which lands on Today. Nothing auto-scrolls and no
sheet auto-opens; the card is the first block, so the panel is one scroll away at most. An opened push is not announced again
in the app (no badge, no banner).

## 7. "Set up your coach" (artboards `coach/setup-1-goal`, `-2-body`, `-3-done`; PR C)

### 7.1 Entry points
All three go to the same sheet; the link wording follows `setup.missing`.

| Where | Control | Condition |
|---|---|---|
| Today card, Fuel row (no plan) | link `Set up` under the setup line (the existing `actionTitle` mechanism: a 44 pt link and a VoiceOver custom action) | `fuel == nil` and `missing` holds `goal`, `height`, `weight` or `birth_year` |
| Same, consent missing | link `Review consent` (replaces `Set up`) | `missing` holds `consent` (it wins over every other code) |
| Nutrition tab coach row, no plan | the whole row | as above |
| Why sheet, Fuel section, no plan | the no-plan line then the same link (`ryftLink`, 44 pt) | as above |

No link when only `nutrition_access` or unknown codes are missing: the line says what is missing and nothing in the app can
fix it (§7.3). Not an entry in Profile in this scope.

### 7.2 The sheet
`SheetFrame(Text("Set up your coach"), closeLabel: Text("Close"))`, `.large`, grabber, `presentedRoot()`, a `StepRule`
("Step 1 of 3") at the top of the body, then a step heading (`ryft(.title)`), a lead (`callout`, `textSecondary`), the
controls, and a `PinnedActionBar`. Steps are only the ones with something missing, so the count is dynamic ("1 of 2" when
only the goal is missing, then Done). Step change is a 250 ms cross-fade (a cut under Reduce Motion); VoiceOver focus moves
to the new heading. Close at any point discards what was typed and keeps what was saved. Nothing in the flow mentions Plus.

| Screen | Covers `missing` | Content | Pinned bar |
|---|---|---|---|
| **1 Goal** `coach/setup-1-goal` | `goal` | Heading `What are you training for?`; lead `Your fuel plan follows your goal. You can change it later.`; `GroupedCard` of four `GroupedRow.select` rows with the Nutrition editor's own words and values (`Hypertrophy`, `Marathon`, `Cycling race`, `Fat loss or recomposition`); none preselected unless a goal profile exists | `Next` (disabled until a choice) and the text link `Not now` (closes; nothing stored) |
| **2 Body** `coach/setup-2-body` | `height`, `weight`, `birth_year`: one row each, only the missing ones | Heading `A few numbers`; lead `These let RYFT size your fuel plan.`; `Height (cm)` (`NutritionInputRow`, 120–230, decimal pad), `Weight (kg)` (`BodyWeight.parse`, 25–350, one decimal; prefilled `From Apple Health` when Health holds one, as `BodyDetailsFields`), `Birth year` (About you's wheel, a menu row from AX1). Invalid values show the existing range message under the field | `Save` (disabled until every shown field is valid) and the text link `Back` |
| **3 Done** `coach/setup-3-done` | none; reflects what is still missing after the re-read | below | `Done` |

**Writes.** Existing endpoints only: the goal profile (goal and height go together; the write merges onto an existing
profile, never replaces its other fields), `PATCH /v1/me` for birth year and weight. Which stored field clears `weight` is
a contract question (G10). A `403 consent_required` on any write shows the calm notice `Saving your weight needs your
consent to a privacy policy that names it.` with `Review consent`, nothing stored, values kept. Offline: `You're offline. Setup
needs a connection.` and Save disabled. Other failures: `RYFT couldn't save this. Try again.` with Details (request ID).

### 7.3 Done screen states

| State | Trigger (the brief read after the writes) | Heading, body, content |
|---|---|---|
| Ready | `fuel != nil` | `Your fuel plan is ready`; one `Card` holding the Fuel `BriefRow` (kcal, macros, as on Today) |
| Pending | read not answered yet | `Setting up your plan`; `It appears on Today in a moment.`; the Fuel row in its pending form (`–`); `Done` is enabled. No spinner |
| Partial | read answered, `missing` still has known codes | `Almost there`; the existing sentence `Add {codes} to get fuel targets.` for what is left (so `nutrition access` appears here only); `Done` |

`consent` is **not** a step: it opens the consent screen that already exists (Profile → Review consent), and the Today card's
line stays `Allow nutrition data to get fuel targets.` until the next brief shows it resolved. `nutrition_access` has no
in-app fix in the contract (the brief's code comment calls it access to nutrition data in Apple Health; API.md does not
define it): it is named and left alone (Q5).

VoiceOver: step rule (one element), heading, lead, controls, pinned bar. Done: the heading, then the plan as one element
(`Fuel. 2,395 kilocalories. Protein 130 grams, …`), then `Done`. AX3: single column, the pinned bar may wrap its link under the pill.

## 8. Notifications (artboard `coach/notifications`; PR C)

### 8.1 Lock screen (system presentation; the app supplies strings only)
| Notification | Title | Body |
|---|---|---|
| Morning, while the brief is served | `Recovery 72%` (existing `MORNING_SCORE_TITLE`) | `Your brief for today is ready.` |
| Guardrail | `Today's plan has changed` | `Open RYFT to see what changed and why.` |

No stance word, range, status, energy figure, guardrail name or argument in either body (the contract's reason: a lock screen
can be read by others and the title already shows the recovery). The app never builds these texts itself; it ships the three
keys in the catalog and the OS localizes the alert. Both open Today. The build that carries the strings is named in PR C.

### 8.2 Settings (Profile → Notifications, "Notify me about")
Same card and row component as the four existing categories (`GroupedRow.toggle`, 44 pt, switch `RyftToggleStyle`).

| Part | Spec |
|---|---|
| Visibility | only when the last `GET /v1/me` served the key `COACH_GUARDRAIL` (`NotificationCategory.coachGuardrail`); the toggle list is built from served keys, never from a fixed list. While `push.enabled` is rolling out it is a row to read in "You'll get", under the same rule |
| Title | `Plan changes` |
| Detail | `When your plan for today changes because fuel is running under it.` |
| Default | on (an absent key reads on, as the other categories) |
| Card footer (shown only while this row is present) | `Quiet hours apply to all of these.` It says nothing about what happens to a change that arrives during them (owner decision: quiet hours win; whether it is sent later is not in the contract) |
| States, error, saving | as the other rows: switch disabled while any change is in flight, a refused change rolls back with the inline notice |
| VoiceOver | `Plan changes. When your plan for today changes because fuel is running under it. On.` (title and detail as the label, then the value, like the others) |
| Morning row | unchanged (`Morning score`); its detail stays true |

## 9. Strings

Existing keys reused (no new key): `Close`, `Save`, `Back`, `Next`, `Done`, `Not now`, `Today`, `Try again`, `Height (cm)`,
`Weight (kg)`, `Birth year`, `Hypertrophy`, `Marathon`, `Cycling race`, `Fat loss or recomposition`, `From Apple Health`, the
medical disclaimer line, `coach.fuel.setup`, `coach.fuel.noPlan.add`, `coach.row.fitness/nutrition/sleep`, `coach.train.*`,
the Why sheet's delta lines. German is informal "du".

### 9.1 PR A (status, trends, German stance words)
| Key | English | German |
|---|---|---|
| `status.sheet.title` | Status | Status |
| `status.now.label` | Now | Jetzt |
| `status.now.open` | %@ · until you change it | %@ · bis du es änderst |
| `status.now.until` | %1$@ · until %2$@ | %1$@ · bis %2$@ |
| `status.name.normal` | No status | Kein Status |
| `status.name.normal.detail` | Ends your status from today. Earlier days keep it. | Beendet deinen Status ab heute. Frühere Tage behalten ihn. |
| `status.name.sick` | Sick | Krank |
| `status.name.injured` | Injured | Verletzt |
| `status.name.travelling` | Travelling | Unterwegs |
| `status.name.onBreak` | On a break | Auszeit |
| `status.when.title` | When | Zeitraum |
| `status.from.label` | From | Von |
| `status.until.open` | Until I change it | Bis ich es ändere |
| `status.until.date` | Until a date | Bis zu einem Datum |
| `status.until.label` | Last day | Letzter Tag |
| `status.footer` | A status pauses today's training range and keeps these days out of your trend averages. RYFT doesn't assess your health. | Ein Status pausiert den heutigen Trainingsbereich und lässt diese Tage aus den Durchschnitten deiner Trends heraus. RYFT beurteilt deine Gesundheit nicht. |
| `status.consent.notice` | Saving a status needs your consent to a privacy policy that names it. | Zum Speichern eines Status brauchst du deine Zustimmung zu einer Datenschutzerklärung, die ihn nennt. |
| `coach.consent.review` | Review consent | Zustimmung ansehen |
| `status.offline` | You're offline. RYFT can't change your status until you're back online. | Du bist offline. RYFT kann deinen Status erst ändern, wenn du wieder online bist. |
| `status.error` | RYFT couldn't save your status. Nothing was changed. | RYFT konnte deinen Status nicht speichern. Es wurde nichts geändert. |
| `status.announce.set` | Status saved. Your training range is paused. | Status gespeichert. Dein Trainingsbereich ist pausiert. |
| `status.announce.removed` | Status removed. | Status entfernt. |
| `trend.status.legend` | Outlined days have a status and are left out of Avg, Min and Max. | Umrandete Tage haben einen Status und zählen nicht zu Durchschnitt, Min und Max. |
| `trend.status.span` | %1$@ · %2$@ | %1$@ · %2$@ |
| `trend.status.span.open` | %1$@ · since %2$@ | %1$@ · seit %2$@ |
| `trend.status.dayNote` | Status day | Statustag |
| `trend.status.allMarked` | No average: every day has a status | Kein Durchschnitt: Jeder Tag hat einen Status |
| `trend.status.a11y.days` (plural) | %d day with a status is left out of the average. / %d days with a status are left out of the average. | %d Tag mit Status zählt nicht zum Durchschnitt. / %d Tage mit Status zählen nicht zum Durchschnitt. |
| `trend.status.a11y.span` | %1$@ from %2$@ to %3$@. | %1$@ von %2$@ bis %3$@. |
| `trend.status.a11y.span.open` | %1$@ since %2$@, no end date. | %1$@ seit %2$@, ohne Enddatum. |

**Changed keys in PR A (the PR lists them):**
| Key | Now (DE) | New |
|---|---|---|
| `coach.stance.ease` | Ruhiger | **Leichter** (owner, 2026-12-04) |
| `coach.stance.recover` | Erholen | **Regenerieren** (owner; the Recovery tile and `coach.recover.label` stay „Erholung“) |
| `coach.line.paused` | EN: Rest up. Your training range is paused until you change your status. / DE: its translation | EN: Your training range is paused until you change your status. / DE: Dein Trainingsbereich ist pausiert, bis du deinen Status änderst. (D11) |

PR A new keys: **30** (31 variations counting the plural pair); changed: **3**.

### 9.2 PR B
| Key | English | German |
|---|---|---|
| `coach.row.setup.hint` | Opens setup | Öffnet die Einrichtung |
| `coach.row.consent.hint` | Opens your consent | Öffnet deine Zustimmung |

PR B new keys: **2**.

### 9.3 PR C
| Key | English | German |
|---|---|---|
| `coach.setup.title` | Set up your coach | Richte deinen Coach ein |
| `coach.setup.goal.title` | What are you training for? | Wofür trainierst du? |
| `coach.setup.goal.lead` | Your fuel plan follows your goal. You can change it later. | Dein Energieplan folgt deinem Ziel. Du kannst es später ändern. |
| `coach.setup.body.title` | A few numbers | Ein paar Zahlen |
| `coach.setup.body.lead` | These let RYFT size your fuel plan. | Damit kann RYFT deinen Energieplan berechnen. |
| `coach.setup.done.ready` | Your fuel plan is ready | Dein Energieplan ist fertig |
| `coach.setup.done.pending` | Setting up your plan | Dein Plan wird erstellt |
| `coach.setup.done.pending.body` | It appears on Today in a moment. | Er erscheint gleich unter Heute. |
| `coach.setup.done.partial` | Almost there | Fast geschafft |
| `coach.setup.error` | RYFT couldn't save this. Try again. | RYFT konnte das nicht speichern. Versuche es erneut. |
| `coach.setup.offline` | You're offline. Setup needs a connection. | Du bist offline. Für die Einrichtung brauchst du eine Verbindung. |
| `coach.setup.consent.notice` | Saving your weight needs your consent to a privacy policy that names it. | Zum Speichern deines Gewichts brauchst du deine Zustimmung zu einer Datenschutzerklärung, die es nennt. |
| `Plan changes` (notification row) | Plan changes | Planänderungen |
| `When your plan for today changes because fuel is running under it.` | (as key) | Wenn sich dein Plan für heute ändert, weil deine Energiezufuhr unter dem Plan liegt. |
| `Quiet hours apply to all of these.` | (as key) | Ruhezeiten gelten für alle diese Mitteilungen. |
| `MORNING_SCORE_BODY_BRIEF` | Your brief for today is ready. | Dein Briefing für heute ist da. |
| `COACH_GUARDRAIL_TITLE` | Today's plan has changed | Dein Plan für heute hat sich geändert |
| `COACH_GUARDRAIL_BODY` | Open RYFT to see what changed and why. | Öffne RYFT, um zu sehen, was sich geändert hat und warum. |

PR C new keys: **18** (the last three exactly as API.md).
**Total new: 50; changed: 3.**

## 10. Components and previews

| PR | New or changed | States to preview (dark; each also AX3; German where marked G) |
|---|---|---|
| A | `StatusSheet` (Features/Coach) | No status current; sick, open; travelling, until a date (G); saving; consent notice (G); offline; failed with Details; unknown status |
| A | `BriefCard` `onStatus` live | Paused (G), Build with the control |
| A | `StatusBracketStrip` (Design, new), `ChartStyle.statusLine`, `TrendChart` and `TrendLine` span input | one span; two adjacent; open end; one-day span at 90 d; label too long (legend); all days marked; today marked; collapsed card with `Status day` |
| B | `CoachRow` captions, setup mode | Fitness (in, below, above, not scored, stale, paused), Nutrition (plan, halved, rest-day delta, not counted, no plan), Sleep (window, no window), each AX3 |
| B | the three placements | one preview per tab with the row in place (`structure_v2` on) |
| C | `CoachSetupSheet` (three steps) | goal; body with all three fields and with one; invalid value; consent notice; offline; done ready, pending, partial; AX3; G |
| C | Why sheet Fuel section with the panel | guardrail brief (G) |
| C | Notification row | with and without the served key; AX3 |

## 11. Contract gaps (to file in `docs/API_REQUESTS.md`)

| # | Gap | Effect now | Ask |
|---|---|---|---|
| G10 | `setup.missing` names `goal`, `height`, `weight`, `birth_year` but not which stored field clears each. The Nutrition editor says coaching uses the birth year in Profile and the body mass in the Recovery profile; `goal` and `height` are the goal profile's | Setup writes the goal profile (goal, height) and `PATCH /v1/me` (birth year, weight); `weight` may instead belong to the Recovery profile | One line per code in API.md: the endpoint and field |
| G11 | `nutrition_access` is not defined in API.md | No in-app fix; named on the Done screen only | Define it, and say what grants it |
| G12 | Does `Trend.avg`, `min`, `max` already leave out status days? | The app derives Avg, Min, Max, the change and the usual range from the served points, unmarked days only, and shows no server figure for a series with a span | Either serve them excluding status days or say they include them |
| G13 | Whether a `COACH_GUARDRAIL` push that falls in quiet hours is dropped or sent when they end | The settings footer promises neither | Say which |
| G14 | A status needs a `GET /v1/me/status` read when the sheet opens to show `Now` | A short read on open; the sheet works without it | None (an existing route) |

## 12. Open owner questions
1. **Q1** Plain status words `Sick` / `Injured` (D10, §1)? The alternative is a softer pair, at the cost of sounding like RYFT's judgement.
2. **Q2** Drop "Rest up." from the paused line (D11)?
3. **Q3** Sleep row in Day only (D17), or also in Bedtime above the planner?
4. **Q4** Keep the "From" back-dating row (D13), and leaving Min and Max out of the stats (D14)?
5. **Q5** What should `nutrition_access` do for the user (G11)? Today it is named and nothing more.
6. **Q6** Should a stored status be removable from Profile when the flag is off? The contract allows it; no control exists then, and the periods count nowhere meanwhile.
