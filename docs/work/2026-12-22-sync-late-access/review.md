# HS6a: review findings and what became of each

Reviewed at `603bc6f6`: Codex adversarial review (branch diff), code-reviewer, security-privacy-reviewer. All read-only.

| # | From | Finding | Decision |
|---|---|---|---|
| 1 | Codex, high | A stream that is not in `health.streams` when the one-time migration runs (body mass while sharing is off) keeps a blind anchor for good | Fixed: the check is per stream (`blindAnchorsChecked`), a stream is checked the first run it is active. Test `aStreamEnabledLaterIsCheckedThen` |
| 2 | Codex, high | "Sync last 3 days again" raises `recentRecords`, so a blind anchor then looked trustworthy | Fixed: anchor decisions rest on anchored evidence only (`hasAnchoredRecords`). Tests `recentUploadsDontProtectABlindAnchor`, `aRecentWindowAloneDoesNotCommitAnEmptyRead`. This is stricter than the brief's `records == 0 && recentRecords == 0` |
| 3 | Codex, high | A page accepted after sign-out can write `sync.deleted.<old account>` again (`PendingDeletions.add` has no wipe fence) | Not in this PR: the line is as on `main` (`:1019` there) and the brief keeps the deletions as they are. Reported as a residual |
| 4 | Codex, high | A late import stopped in the background lost its `BGProcessingTask` retry once `hasBacklog` was cleared | Fixed: `backlogBytes` is eligible while the persisted estimate is above 0. Test `stoppingDuringLateHistoryLeavesABacklog` (relaunch, then completion) |
| 5 | Codex, medium; code-reviewer | The estimate for a late import was 1 byte: blind streams (0 bytes) set the average | Fixed: only drained streams that measured something set the average. Test `onlyMeasuredStreamsSetTheAverage`. `unmeasuredStreamBytes` stays 10 MB |
| 6 | code-reviewer, should-fix | The first score's window is spent by the blind first pass; a late grant with a large history (Apple Watch heart rate) is scored only after the whole history went up | Not in this PR: the brief keeps the first score's window. Residual for HS6b |
| 7 | code-reviewer, should-fix | An account that never grants would sync on every foreground entry more than 30 s after its last pass, for ever | Fixed: the floor doubles per retry (30, 60, 120, 240 s) and then the normal 5 minutes apply; counted in memory per launch and account. Tests `retriesBackOffToFiveMinutes`, `aHeldRetryUsesItsStartTime`, `anotherAccountStartsAtThirtySeconds` |
| 8 | lead | Device case 1 turns off only Sleep; "sleep and every vitals stream" would not retry there | Fixed: the retry applies while sleep has never returned a record, or no quantity stream has. Test `missingSleepAloneRetriesAfterOneMinute`. The conjunction stays as the HS6b hook (`firstHealthDataMissing`) |
| 9 | code-reviewer, nit | The migration clears `backfilled` on an established account's empty streams; a first run stopped mid-way overstates the backlog until the next complete pass | Accepted as is (the brief asks for it; one pass corrects it) |
| 10 | code-reviewer, nit | `lastRunFoundNoHealthData` has no reader | Kept: it is the hook the brief asks for, with its test |
| 11 | security-privacy, note | A type refused in iOS and granted later now brings up to 90 days of history | Intended. For the owner: check that the privacy text says so |
| 12 | security-privacy, note | The scope check and the write in `setAnchor` are not atomic | Accepted: at worst a stale anchor under the old account's own key |

## Second read (Codex, `603bc6f6..7f6e3459`, the fix only)

| # | Finding | Decision |
|---|---|---|
| 13 | high: a stream that becomes active between the check at the start of a run and the drain is read from an unchecked anchor | Fixed in `1d8d0669`: the engine takes `health.streams` once per run. Test `aStreamEnabledDuringARunWaitsForItsCheck` |
| 14 | high: the first foreground sync after a sign-in counted as a retry, so the next one came after 60 s, not 30 s | Fixed: the retry needs a previous attempt. Test `theFirstForegroundSyncLeavesTheThirtySeconds` |
| 15 | medium: a late import cancelled when background time ran out persisted no estimate and was not eligible for a processing task | Fixed: `backlogBytes` follows the checkpointed progress. Tests `aCancelledLateImportStaysEligible`, `aCompletedPassLeavesNothingToSchedule` |

These three fixes were not read a third time by a reviewer. Each has a test that fails on the sources of `7f6e3459`
(lines 111, 256–261, 469–470 of `SyncLateAccessTests.swift`).

## Tests that fail without the change

On `main`'s behaviour (commit `89e846bd`, seams only): `lateAccessBringsTheHistory` (46, 47),
`anEmptyStreamKeepsNoAnchor` (57), `ownWorkoutsAloneCommitNoAnchor` (101),
`caughtInstallsLoseOnlyTheBlindAnchorsOnce` (147–158), `aStarvedAccountSyncsAgainOnTheNextForegroundEntry` (232),
`stoppingDuringLateHistoryLeavesABacklog` (88–90). Line numbers are those of the file at that commit.
Without the scope guard: `anotherAccountsCommitAndDropChangeNothing`.
With each review fix undone: `aStreamEnabledLaterIsCheckedThen`, `recentUploadsDontProtectABlindAnchor`,
`aRecentWindowAloneDoesNotCommitAnEmptyRead`, `onlyMeasuredStreamsSetTheAverage`,
`stoppingDuringLateHistoryLeavesABacklog`, `missingSleepAloneRetriesAfterOneMinute`, `retriesBackOffToFiveMinutes`,
`aHeldRetryUsesItsStartTime`.
