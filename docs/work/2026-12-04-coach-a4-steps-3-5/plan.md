# Coach A4, steps 3–5: status sheet, coach rows, guardrail, "Set up your coach", the two notifications (RFT-171)

Lead: ios-lead. Source: the architect's brief of 2026-12-04 (plan 13.4–13.11, build brief 4.1 and the A4 rows, inlined
there). Steps 1–2: #183, #184 (`docs/work/2026-12-03-coach-a4-brief-card/`). Contract: platform `main` after #324
(merged 2026-12-04): the coach brief (#316, #321, #324), the status switch (#281 contract, #287 served). The platform
checkout isn't readable from this session; the diffs are in `build/contract/` (git-ignored): `pr281.diff`,
`pr287.diff` (status), `pr316.diff` (brief, push strings), `pr324.diff` (A3: guardrail push, `NotificationCategory`).
The canvas "RYFT · Coach" can't be opened here: each PR lists its artboards for the owner.

## PRs (stacked, one push each)

| PR | Branch | Base | Step |
|---|---|---|---|
| A | `feat/coach-status` | `feat/coach-brief-card` (#184) | 3: status sheet, paused brief, status days in trends; German stance words; dated Fuel delta |
| B | `feat/coach-rows` | `feat/coach-status` | 4: coach rows in Fitness, Nutrition, Sleep |
| C | `feat/coach-guardrail-setup` | `feat/coach-rows` | 5: guardrail state, "Set up your coach", the two notifications |

## Owner decisions (2026-12-04)

- German stance words: `ease` → „Leichter“, `recover` → „Regenerieren“. The Recovery tile stays „Erholung“. Applied in
  PR A across the catalog, including the keys #183/#184 added; every changed key is listed in PR A.
- Quiet hours win over the guardrail push (server rule; the app's copy never promises otherwise).
- Rest-day copy: lower carbohydrate, protein unchanged, never "eat more because you rest"; only from served deltas (an
  omitted delta is unknown). #183 implements it; PR A/B/C keep it (Nutrition row included).

## Lead decisions on the open questions (2026-12-04; spec and note in this folder)

| Question | Decision | Why |
|---|---|---|
| K1–K4 on the status mirror (note §0) | All four done before T3, by sync-engineer (one writer for Networking/Environment/Persistence in PR A) | K1: a status `403` must never close the upload gates; K2: Insights paints from the cache |
| Back-dating in the sheet (`from` up to 30 days back) | Not in A4: the sheet sets from today, with an optional end | Smaller surface; the contract allows it later without a shape change |
| Status days out of Avg **and** Min/Max, the usual range and "vs 7 d" | Yes, one rule; served values verbatim when no status day is in the window; CB11 filed | Plan 13.8 "left out of averages"; one rule is easier to explain than three |
| Removing a status while the flag is off | Follow-up (Profile → Data row); A4 shows the periods in the export | Contract: "can always be seen and removed"; the export covers "seen" now |
| Plain status words (Sick, Injured, Travelling, On a break) | Yes, in the sheet and the trend bracket only (the user's own label); never on the card, push, analytics or logs | They are the contract's values the user picks; owner can still veto (listed in the PR) |
| Drop "Rest up." from the paused line | Yes | Invariant 10 (descriptive only); wrong for a traveller |
| Sleep row in Bedtime mode | Day mode only | Bedtime mode is its own task; less noise |
| Analytics event for a status write | None | Privacy: no status value or its existence in analytics |
| Tests | The implementer writes the note's §8.2 cases with the code (one worktree, one build at a time); test-engineer is not run in parallel | Two concurrent `xcodebuild`s in one worktree collide |

## Tickets

| # | Ticket | Owner | Depends on | PR |
|---|---|---|---|---|
| T0 | Design spec, steps 3–5: status sheet, paused card, trend status marks, three coach rows and where they sit, guardrail on Today, setup flow (3 screens), notification settings row, copy keys (EN + DE proposal) | ui-designer | — | A–C |
| T1 | Design note, steps 3–5: status store/owner, PUT/DELETE flows and error mapping, brief reload after a write, trends data flow and averages, coach rows' gate and sheet, setup writes, the guardrail category and toggle | ios-architect | — | A–C |
| T2 | Mirror the status switch: `StatusState`, `StatusPeriod`, `StatusPut`, `DailyScore.athleteStatus`, `Trend.statusPeriods`; `GET/PUT/DELETE /v1/me/status` on `PlatformAPI` + mock + fault routes; fixtures and decode tests | api-contract-keeper | — | A |
| T3 | Status sheet + control wired on the card; paused brief; status days in trends (outlined, bracket, out of averages); Fuel delta dated on a stale brief; status in the data export | ios-developer | T0, T1, T2 | A |
| T4 | Strings PR A: status sheet, trends, German stance words across the catalog | localization-editor | T3 | A |
| T5 | Tests PR A from the AC (model, mapper, UI test in Demo) | test-engineer | T3 interfaces | A |
| T6 | Coach rows in Fitness, Nutrition, Sleep; open the Why sheet at the section | ios-developer | PR A | B |
| T7 | Guardrail state on Today; "Set up your coach"; `NotificationCategory.coachGuardrail`, its toggle from `GET /v1/me` keys, the category's registration; push strings | ios-developer (+ sync-engineer if seams) | PR B | C |
| T8 | Strings PR B, C (push keys exactly as API.md) | localization-editor | T6, T7 | B, C |

## Acceptance criteria

PR A
1. Status sheet (grabber, Close): normal, sick, injured, travelling, on a break, optional end date. Opens from the
   card's status control; offered only while `today.recommendation` is on. `PUT` non-normal `404` → the control goes,
   nothing local dropped; `403 consent_required` → the consent path, nothing stored. After a write the brief reads again.
2. Paused brief: stance Paused, no range, "Your status is set. Change it". The status word is never on the card.
3. Trends: days in `Trend.status_periods` are outlined bars with a labelled bracket and are left out of averages.
   Not colour alone; VoiceOver says it.
4. A stale brief's Fuel delta line (and its two VoiceOver strings) is dated like the Why sheet (`datedDays`).
5. German stance words per the owner; every changed key listed.
6. No status value or date in analytics or logs. Data export includes `GET /v1/me/status` periods.
7. `make lint` (EN + DE), zero warnings, AX3, VoiceOver order 13.8 (six elements with the status control).

PR B
1. One `CoachRow` each in Fitness, Nutrition, Sleep, only while `app.structure_v2` **and** `today.recommendation` and a
   brief is shown; kicker "Today's brief · {Stance}". A tap opens the Why sheet at Training / Fuel / Recovery.
2. Nutrition row: rest-day rule; no "eat more because you rest"; tag when the deficit is halved or paused.
3. Same brief owner as Today (`CoachBriefModel`), no second read.

PR C
1. Guardrail: `GuardrailPanel` ("Fuel first") under Fuel on Today; calm, no warning colour or icon; Why sheet names it.
2. "Set up your coach": three screens (goal, body, done) from `setup.missing`, existing endpoints only; gaps go to
   `docs/API_REQUESTS.md`. Nothing asks for Plus.
3. `MORNING_SCORE_BODY_BRIEF`, `COACH_GUARDRAIL_TITLE`, `COACH_GUARDRAIL_BODY` in the catalog, EN + DE exactly as
   API.md, no argument, no stance word or range. `NotificationCategory.coachGuardrail`; the toggle comes from the keys
   of the last `GET /v1/me`. The PR names the build that carries the strings.

## Risks

- Shared catalog: targeted edits only, `--stat` in the tens of lines per commit (memory: strings-catalog-edits).
- `Models.swift` shared: status types in their own file if large.
- One writer per worktree at a time; reviewers read-only.
- A remote flag flip can't be tested here; Demo serves fixtures.
