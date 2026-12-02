# Morning check-in ready for the beta (BETA-F, recovery without a watch)

Brief: head-architect, 2026-12-02. One PR, `feat/checkin-beta`:
`recovery: the check-in fills the Today ring, with history and delete`. Contract: platform `docs/API.md` →
"Recovery without a watch — check-ins and session RPE (D291–D295, D298, D299)" (platform #255 contract, #260 served
2026-11-27): The wearable night, Tiers, **The Today ring** (D291), `{date}` = wake day, `readiness_display` (D294).
No contract change. Codex drafts (`.codex-prompt.md`, deleted before commit); ios-lead reviews behaviour and owns it.
Builds on `docs/work/2026-11-27-recovery-checkin-ui/` (the store, outbox and its four review rounds stay intact).

## Decisions (ios-lead)
- **D1 · Ring rule, one pure function.** `RecoveryRing.resolve(todayScore:status:accountDay:flag:)` →
  `.wearable(Int)` / `.estimated(Int, RecoveryConfidence)` / `.none`. Today's `DailyScore.recovery` present → wearable,
  whatever a cached status says (a later wearable night supersedes at once, no stale estimate). Else, flag on, status
  for the account's day, `source == .checkin`, `recovery_score` present, check-in not `superseded` → estimated with
  the status's `confidence`. Else none. The label comes from `source`/`confidence`, never from the number.
- **D2 · Where it shows.** The Recovery arc of the orbit and the Recovery tile. Readiness (centre) stays the
  platform's `DailyScore.readiness` (null on such a day: the hollow centre), per the contract. Rows that already draw
  today's scores (A, D, N1/N2, S2, path L with a readiness) take the estimate in place of the empty recovery. Row C on
  a check-in day (the platform has said there is no wearable night) shows today with the estimate instead of the dimmed
  previous day. The S1 / L baselines counter keeps F3 (no percentage beside a counter): no estimate there. Row E
  unchanged. The widget never shows an estimate (it reads the snapshot; follow-up if wanted).
- **D3 · Marking.** Arc drawn dashed (same colour, no fill animation change), tile caption "Estimated", the detail
  line "From your check-in" (low) / "From your check-in and daytime heart rate" (medium). VoiceOver: "Recovery 77
  percent, estimated from your check-in". No band word ("in range" etc.) next to an estimate.
- **D4 · History.** A small "Past check-ins" list (grouped list, newest first, `GET /v1/recovery/checkins`, the
  default 30 days): date, the estimate, "Estimated" + source line; superseded ones "Your watch's night was used" and
  read-only. Tap within the 14-day window → the check-in sheet on that day (edit). Delete per row (swipe +
  confirmation) and in the edit sheet. Entry: the Today check-in card (done, skipped and due states) and Profile →
  Privacy and data, shown while the flag is on or the account is known to have check-ins on this iPhone. Reads and
  `DELETE` work with the flag off and without consent (contract); nothing else is sent with the flag off.
- **D5 · Account day.** #178 (not merged) brings `SleepSchedule.calendar(accountTimeZone:phone:)`; we must not touch
  its files, so the same rule (`User.tz`, phone as fallback) lives once in `Features/Recovery/AccountClock.swift`, to be
  folded into #178's helper after it lands. The store's day and the sheet's dial use it: a new check-in composes on the
  account's clock, `tz_offset_sec` is the account zone's offset at the wake, `{date}` the account's wake day. The
  refusal (`otherDayNotice`) goes; the sheet says "Times in <zone>" when the phone's zone differs.
- **D6 · Flag off mid-save.** Once Save is tapped the answer is staged on disk before anything can stop it; a flag
  that turns off afterwards never cancels a PUT already dispatched and never discards the staged answer. The save
  returns `.waiting` (kept), the sheet closes with that result, and the outbox sends it when the flag is on again.

## Acceptance criteria (each with a unit test)
1. Ring: estimated medium / low; wearable (`DailyScore.recovery`) beats a cached `checkin` status; `none` empty;
   flag off → never estimated; status for another day → not estimated; superseded → not estimated. Presentation
   table rows A, C, N1, S1 with an estimate as in D2.
2. Marking: tile caption/detail and spoken value per D3, from `confidence`; no band word on an estimate.
3. Briefing: `NutritionBriefing` decodes `readiness_display` (optional) and `recovery` (optional) from API.md's
   example; copy keys on `readiness_display ?? readiness`; `LOW_RECOVERY_UNEXPLAINED` and the new reasons have
   wording; check-in-path copy states what the user reported, no cause, no medical claim.
4. History: list decodes and sorts; edit within 14 days opens the sheet seeded from that check-in and saves for that
   date; older and superseded rows are read-only; delete calls `DELETE` once, removes a queued answer for that day
   first, refreshes today's status when today was deleted; delete works with the flag off; offline delete shows an
   error and changes nothing.
5. Account day: Berlin account on a Tokyo / New York phone: a new check-in composes on Berlin's clock, `{date}` = the
   account's day, `pathDate(wake, offset) == {date}`; phone date ≠ account date saves (no refusal); account zone
   unknown → phone (today's behaviour). DST nights keep the existing tests green.
6. Flag off mid-save: flag flips during the gate revalidation, during reconcile, and after dispatch → the answer is on
   disk (or saved), never only in the draft; replayed when the flag is on again.
7. Demo UI test (flag on) extended: save a check-in → the ring's Recovery tile says "Estimated"; open Past check-ins
   → the day is listed; delete it → gone.
8. EN + DE for every new string; `make lint` complete; zero warnings; `#Preview`s for the estimated ring states and
   the history list.

## Out of scope
F-56 (second 02:30 of a fall-back night), morning HRV, the widget, a reminder, `N2RScore.bedtime_source`.

## Risks
- #178 also edits `CheckinSheetModel.swift` (one line), `TodayTiles.swift`, `TodayViewModel.swift`, `OrbitGauge.swift`,
  `Models.swift`: keep our edits in those files small; whichever lands second rebases.
- The string catalog: targeted edits only; check `--stat` and a semantic diff.
- CI: one self-hosted Mac, ~40 min, queued behind #178 and #174/#175: push once, when everything is in.
