## fix/direction-core-review-1219: stale scores, the check-in's night, Repeat Last (review of 19 Dec)

PR: `direction: stale scores, the check-in's night, Repeat Last` (branch `fix/direction-core-review-1219`, draft;
merge is the owner's). One commit per finding, each with tests that were red on the unchanged code.

**Done**
- Finding 1, sync line: `DirectionLiveSyncLine.derive` only calls `.upToDate` synced. Pending scores, old data, a
  missing reload and a never-synced account each get their own line, and all of them stay quiet until this launch's
  first status read has finished. Devices no longer says "All synced" without a current line
  (`DirectionSyncLineTests`, `DirectionLiveCatchUpTests`, `SyncCoordinatorTests`).
- Finding 2, check-in: a new draft takes the signed-in account's night entered with Add sleep (account zone, exact
  instants across DST). A queued or stored answer still wins. The dial is always shown, with its source named, and its
  duration is the elapsed time that is sent (`DirectionLiveNoDeviceTests` `enteredNight*`).
- Finding 3, Repeat Last: exercises are resolved by id, including archived ones, before anything is inserted. A
  missing one is named, and the user chooses Try again or Start without them, for the workout they tapped. Start reads
  that fail are told apart from a confirmed empty history (`DirectionLiveWorkoutTests`,
  `DirectionWorkoutOnlineAddTests`, `SessionFactoryRepeatTests`).
- Closing review: code-reviewer, security-privacy-reviewer and the Codex adversarial review. Fixes are in the commit
  of their finding; residuals are listed in the PR.

**Open**
- Residuals from the review (PR body). The pre-existing one to schedule: opening the start sheet reads
  `plans/today` outside the read scheduler, so Retry-After doesn't hold it back.
- The M-sync brief (after 22 Dec) works on `DirectionSyncLine` and `DirectionLiveSyncLine` too.

**Simulator only; needs the owner's iPhone (TestFlight after merge)**
- The sync line on a real sync: pending scores past 3 minutes, then the score arriving; a launch with no network.
- Add sleep, then the morning check-in on the same morning, saved and visible on the server.
- Repeat Last on a workout with an archived exercise, online and offline.
