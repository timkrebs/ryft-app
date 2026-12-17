# Package R: the app reads K1, K2 and K3 (2026-12-16)

Brief: head architect, Package R of the beta launch (RFT-232), scope rows 1 and 3. Branch `feat/direction-r`, worktree
`.worktrees/direction-r`, from `origin/main` 18dda04b (#249 and #250 are not merged, so they are not in the base).
Contract: platform #407 (K1, D436), #409 (K2, D437), #412 (K3, D438), read from the merged PR diffs.

One PR, uncommitted until the owner's device test. Implementation by Codex (standing block), verification by the lead.

## Tickets

| # | Ticket | Acceptance (each has a test that fails without it) |
|---|---|---|
| R0 | Contract mirror | `User.goalDetail`, `User.focusMetrics`, `servesGoalDetail` (key presence), `UserPatch.goalDetail: String??` (omitted / null / value); `DayDriver`, `DriverUsual`, `DriverPosition`, `DailyScore.drivers`; `ImportCoverage`, `SyncStatus.importCoverage`. Fixture-decoding tests from the API.md examples; an old body without the keys decodes. |
| R1 | Goal step + Profile → Goal | All five choices selectable when the server serves `goal_detail`; the PATCH sends `goal_detail` only then; the choice reads back from the cached user after a relaunch and from `GET /v1/me` after a reinstall; "Decide later" sends nothing (stays `null`); an older server keeps the old mapping and greying. Stale state: two answers in both orders. Account switch: nothing of A shows or is sent for B. |
| R2 | Today · My Focus | First recognised metric of `focus_metrics` with value and change; "Based on your goals" only with a goal and a non-empty list; otherwise HRV without the line; row hidden without a value. |
| R3 | Recovery detail | Rows from `drivers[]` in served order (hrv, rhr, sleep_performance, strain_previous_day); ruler with band and needle; needle inside the band exactly when `position == within`; `usual: null` → value + "Not enough data yet", no ruler; absent driver → row left out; resp-rate "Stable" only from `resp_rate.position == within`; the tile is left out without a value. `drivers` absent → today's baseline rows unchanged. |
| R4 | Connected | `import_coverage` object → three counts; `complete: false` → the counts marked "so far"; `null` → today's receipts view. EN + DE. |
| R5 | Flag-off parity | With `app.design_direction` off, the legacy Today and Recovery detail show the same values for a day with and without `drivers`. |

## Decisions (lead)
- **Focus metric:** the first entry of `focus_metrics` the app recognises (`hrv`, `rhr`, `sleep`, `spo2`, i.e.
  `DirectionFocusMetric`). If that metric has no value today, the row is hidden; the app does not fall through to the
  next metric (it would show a different metric than the goal names). Value and change are the ones the Health tab
  shows for the same metric, so both screens agree.
- **Needle:** its x comes from the value on a scale that holds the band and the value, then is clamped by
  `position` (within → inside the band, below → left of it, above → right of it), so the drawing can never contradict
  the server's classification.
- **Goal write with K1:** the PATCH carries only `goal_detail`; the server sets the paired `goal` (D436). The old path
  (`goal` only) stays for an older server.
- **"So far" copy:** the frame `132:1154` draws only the finished state; the "so far" line is a proposal for the
  owner and the localization review (listed in the report as a frame exception).
- **Architect note:** no Sync/Persistence structure changes; additive optional fields on cached models only. No ADR.

## Risks
- #249 (round 4) edits the same onboarding and Today files; whoever merges second resolves. Merge order R4 → … → R.
- The cached user must carry `goalDetail`/`focusMetrics` and the key-presence flag across a relaunch.
