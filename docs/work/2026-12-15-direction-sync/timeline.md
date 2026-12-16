# Direction sync: what happens after each trigger (measured on the code, 659f454f)

Scope: package S (owner, 2026-12-15). Read from `RyftApp`, `HomeSyncModel`, `AppState.pullToRefreshRun`,
`SyncCoordinator`, `ScheduledWork`, `HealthKitManager`, `DirectionLiveRoot`/`DirectionLiveInputs`.

The pipeline the triggers share (`SyncCoordinator.pipeline`): anchored HealthKit pages → upload → `days_touched` →
**in the foreground** `awaitScoring` (first ask after the platform's `expected_within_sec`, then `GET /v1/me/sync`
until `pending_days` no longer lists the days, or a silent push says scored; 5 min cap, 3 min for a home run) →
`refreshAfterScoring` (today after a `current` status, the touched days, trends, insights). **In the background** the
scoring wait and the refresh are skipped: "the silent push refreshes".

| Trigger | Upload runs | Day re-read after upload | Re-read after the server scored |
|---|---|---|---|
| Foreground, last sync > 5 min | at once (`HomeSyncModel.enterForeground` → home run) | after scoring only (phase 2 of the pull is not used here) | yes: home wait until `current`, ≤ 3 min, then refresh |
| Foreground, last sync ≤ 5 min | no (anchors say nothing new is likely) | one status read (`refreshHomeStatus`) | **only if that one read already says `current`** — see G2 |
| HealthKit delivery, app in foreground | at once (`run(.healthKit)`) | after scoring | yes: wait ≤ 5 min, refresh incl. today |
| HealthKit delivery, app in background | at once, within iOS's time; completion right after the upload | no | no: relies on the silent push; next foreground → row 1 or 2 |
| HealthKit delivery of **resting HR / respiratory rate** | **never: not observed** (only sleep, workouts, HRV) — see G1 | — | — |
| `BGAppRefreshTask` (~2 h) | at once | no | no: as a background delivery |
| Direction tab appears / switch | no | `state.dayDetail(for:)` by TTL (`.task(id: reads.key)`); Health: trends | no |
| Pull on a Direction tab | **no pull exists** — see G4 (the Try-again button runs `state.pullToRefresh`) | — | — |
| Midnight / wake-up | no | `dayBoundary.followWhileVisible()` moves `reads.key`: the new day is read | follows the next sync |

## Gaps

- **G1 — resting HR and respiratory rate wake nothing.** `HealthKitManager.observedTypes` is sleep, workouts, HRV.
  Garmin writes the daily resting HR on its own schedule; it reached the server only at 08:17 when the app opened
  (owner, 2026-12-15). **Fix:** observe resting HR and respiratory rate too, `.immediate` (night signals).
- **G2 (bug) — a foreground shortly after a background upload reads once, before scoring, and never again.** A
  delivery uploads at 08:15 in the background (no scoring wait), the owner opens RYFT at 08:17: last sync ≤ 5 min, so
  `enterForeground` makes one status read; it lists today as pending, `reloadTodayAfterCurrent` returns without
  reading, and nothing asks again until the next trigger. The catch-up banner and empty tiles stay; the owner had to
  switch screens or relaunch. **Fix:** in that branch, when the status (or this phone's ledger) still holds days, run
  the home sync: the anchored query sends nothing, `stillScoring` waits for those days and the refresh reads them.
- **G3 — a scoring wait that ran out leaves the day unread.** After the 3/5 min cap the days are refreshed with
  their pending scores and nothing asks again; the banner stays until the next trigger. **Fix:** a bounded follow-up
  in the foreground only: status reads at 5 s, 15 s and 45 s after the cut-off, the day re-read on `current`, then
  stop. Cancelled on background and on an account change.
- **G4 — no pull to refresh in Direction.** Only the flag-off screens have `.refreshable`. **Fix:** a pull on Today,
  Recovery, Sleep, Effort, Health, Train and Profile's data pages runs `ScreenModels.pullToRefresh()` (the flag-off
  path: `HomeSyncModel.sync(.homescreenPullToRefresh)`, coalesced), then that screen's reads.
- **G5 — the catch-up banner shows on every sync.** `DirectionLiveCatchUp` counts `SyncService.isSyncing` as catch-up,
  so a routine foreground sync shows "Data catching up" and, with nothing cached, the skeleton. **Fix:** the banner only
  for real catch-up (backlog, first import, or days the server still scores); a routine sync is the status line.
- **G6 — no status line on live Today.** Figma's "Updating · last synced 07:12" (`137:1033`, `144:1322`) exists only
  for the skeleton. **Fix:** one status line from `HomeSyncModel.state`, with the 0.4 s / 0.6 s timing.
- **G7 — no trigger log.** Nothing says in Console which trigger ran. **Fix:** `Logger(category: "sync")`, one
  `privacy: .public` reason code per trigger and outcome, no values.

Not gaps: the coalescing (`HomeSyncModel.active`, coordinator's single rerun), anchored queries (a pass with nothing
new POSTs nothing), background delivery completing right after the upload, the midnight day boundary.
