# D2d · Follow-up review on D2c (do first, then D4)

1. **Regression, should-fix · `Repository.swift` ~989–991.** `noteNotificationsSaved()` calls `noteUserChange()`, which
   also bumps `userChanges`, so a confirmed notifications save drops any other in-flight user write's reply (a body
   edit, recognition memory: `store(user:asOf:)` ~1021 / `storePatchedUser` ~998 return false; `patchUser` reports no
   answer although the save went through). This reaches the flag-off Profile too. Fix: for a notifications save, only
   supersede the in-flight read (and set what `lastUserChange` needs for the stale-GET case) without bumping
   `userChanges`. Test: save max HR, then confirm a notification toggle inside the max-HR round trip → the max-HR save
   still returns true and its value is stored; and the existing `getStartedBeforeThePatchCannotRevertItsConfirmedSwitch`
   stays green.
2. **Dial cancel has no test (`DirectionSleepDial.swift` ~223–224).** Add one that fails if the
   `onChange(of: initialTime)` finalisation is removed (drive the gesture state reset, or extract the finalisation into
   a small testable function used by both paths).
3. **VoiceOver steps commit every step (`DirectionSleepDial.swift` ~236).** Each adjustable step calls
   `planner.commit` (analytics event + plan recompute). Coalesce: commit once after the last step (e.g. a short
   debounce on the injected clock, cancelled by the next step), with a test using `TestClock`.
