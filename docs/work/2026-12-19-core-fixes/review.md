# Core fixes (review of 19 Dec): closing review, 2026-12-20

Branch `fix/direction-core-review-1219`, diff `origin/main...HEAD` (three finding commits). Reviewers: code-reviewer,
security-privacy-reviewer and the Codex adversarial review (`--base origin/main`). No blocker came back.

## Fixed (in the commit of its finding)

| # | Finding | Source | Class | Commit | Test: red on the unchanged code (iOS 27.2 sim) |
|---|---|---|---|---|---|
| A | While the Repeat prompt for workout A shows, newer history (B) rebuilds the closure; Try again started B | Codex high | 2, 6 | 3 | `DirectionLiveWorkoutTests.repeatPromptKeepsTheTappedWorkout(_:)`: :732 `live?.session.title == tapped.title`, :734; removed cases :729 `live == nil`, :730. 5 of 6 cases red; `.startWithout` is a guard |
| B | Entered night across a clock change: dial showed 8 h while 9 h were sent | Codex medium | 10 | 2 | `DirectionLiveNoDeviceTests.enteredNightDialMatchesSavedDurationAcrossClockChanges()`: :707 `summary == duration(minutes:)` (Oct and Mar) |
| C | "Not synced yet" showed and was announced before the launch's first status read | Codex medium, code-reviewer nit | 10, 2 | 1 | `DirectionSyncLineTests.noLocalTimestampWaitsForStatusBeforeAnnouncingNeverSynced()` :315; `launchStaysQuietUntilTheFirstStatusRead()` :303 |
| D | No test for the `hasFailedSyncStatusRead` reset on account switch | security should-fix | 3 | 1 | `ReadSchedulerTests.failedStatusReadDoesNotFollowAnAccountSwitch()`: :1559, :1560 red with the reset removed |

All green after the fix, in the full Unit plan on the final commit.

## Residuals (not fixed here)

- Opening the start sheet reads `plans/today` through `TrainLibrary.refreshToday`, outside the read scheduler, so
  Retry-After doesn't hold it back, and an older 204 could land after a newer answer. This was already on `main`
  (`DirectionLiveWorkout.swift` line 499 there). `automaticOpenHonoursRetryAfterUntilTryAgain` checks only `sessions`.
- The "Repeat last workout" App Intent (`TrainCoordinator.quickStart(.repeatLast)`) still leaves out exercises that
  can't be resolved, without asking. This is legacy behaviour, now better: archived exercises are kept.
- Offline with no cached plan or history, the start sheet says "Couldn't load your workout options." and offers Try
  again before Start empty session. Before, an empty workout started on its own. This is by design: only a confirmed
  empty history starts an empty workout automatically. The copy is true; it doesn't say "offline".
- A missing exercise whose local row holds the placeholder name shows "Exercise".
- The `.doubleTap` case tests the closure's flag, not a double tap on the view. The view's guard is the sheet's
  `request` state and `.disabled`.
- These are guards and also pass on the old code: `accountSwitchDropsThePreviousPendingState`,
  `enteredNightOfAnotherAccountIsNotUsed`, and `lateRepeatAnswer…(.switchAccount)`.
- If the user deletes the Add sleep night while the check-in is open, Save still sends the times shown. Those times
  are on screen, and the caption names where they came from.
