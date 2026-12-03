# #180 fix round 1: Codex review of `ddbba71`

Source: the architect's Codex review (`docs/work/2026-11-29-codex-reviews/app180-ddbba71-r1.md`, root workspace) and the
brief of 2026-12-02. Each finding gets a test that fails on `ddbba71`, then the fix. Commits on top, one push.

## Owner decisions (2026-12-02)
- The check-in is **not measured**. No privacy version names a check-in event, so every `recovery_checkin` tracking
  call goes (opened, saved, skipped, and the history editor's opened). The catalogue is #179's to change; the
  `AnalyticsEvent` case stays until then.
- Planner and alarms go back to the phone's clock (#178's revert). The check-in's wake follows the same idea.

## Tickets

| # | Finding | Owner | Files |
|---|---------|-------|-------|
| T1 | [high] analytics calls removed | sync-engineer (store) + ios-developer (sheet) | store, `CheckinSheetModel`, `CheckinSheet` |
| T2 | [high] a lost DELETE response recreates the check-in | sync-engineer | `RecoveryCheckinStore` |
| T3 | [high] health answers stored before consent; flag off → on resends | sync-engineer | `RecoveryCheckinStore` |
| T4 | [high] travel wake date | ios-developer (sheet); ios-lead (store glue `isEditableDay`) | `CheckinSheetModel`, `SleepDialMath`, strings |
| T5 | [medium] the estimate wins over a cached wearable score | ios-developer | `TodayViewModel`, `RecoveryRing` |
| T6 | [medium] a status read overlapping a DELETE writes the check-in back | sync-engineer | `RecoveryCheckinStore` |
| T7 | [medium] Past check-ins hidden on a fresh install with the flag off | sync-engineer | `RecoveryCheckinStore` |

The two implementers work in parallel on disjoint files; only ios-developer edits `Localizable.xcstrings`.

## Acceptance criteria
- T1: a spy `AnalyticsSink` records no event while the sheet opens, saves, skips, and while the history editor opens.
- T2: DELETE whose response is lost (transient error after the server deleted): the delete intent is on disk; no PUT for
  that date goes out on any later replay; the DELETE is retried (also with the flag off) until a `204`/`404`; after
  that the date's PUTs work again.
- T3: no draft reaches disk without confirmed consent and the flag on. A queued draft that never reached the server
  can be discarded locally offline and with the flag off. A draft queued before the flag went off is not sent after
  it comes back on unless the user saves again.
- T4: Berlin account, phone in Los Angeles at 20:00 on 30 Nov, wake 07:00 PST → `PUT …/checkins/2026-11-30`,
  `tz_offset_sec` −28800. A derived date outside the account's editable window is refused in the sheet.
- T5: a newer detail without recovery wins over a cached range row with recovery, and the other way round, for both
  the choice (wearable vs estimate) and the value.
- T6: a status read started before a successful DELETE never caches the deleted check-in.
- T7: a signed-in account on a fresh install, flag off, no cache → Profile → Privacy and data lists Past check-ins.

## Decisions
- D7 (T4): new check-ins compose bed and wake in the phone's current zone, on the phone's day; `{date}` is the wake's
  calendar date at that offset (API.md). An edit of a stored or queued answer keeps that answer's own offset, which
  is the clock the user saw at that wake. `AccountClock` stays only for the editable window and the history range.
  This replaces D5's account-zone composition.
- D8 (T3): replaces D6. With the flag off nothing new is kept: a save that sees the flag off stores nothing, and
  drafts queued before it went off are discarded locally. The same holds for a consent refusal (a hold, a `403`, a
  withdrawal) and the invite gate. A policy this phone hasn't re-read yet (`.policyUnknown`) may still stage: consent
  to the last-known policy is confirmed, and any refusal outranks it.
- D9 (T2): open erasures are kept per account in defaults (`recovery.deletes.<account>`, dates only), so they survive
  sign-out and session expiry and go on that account's next sign-in. They are cleared with the account. A
  `CachedDocument` is wiped on sign-out, and a SwiftData column would need a schema change.
- Accepted for this round: after travel, the Today card and ring stay on the account's day.
