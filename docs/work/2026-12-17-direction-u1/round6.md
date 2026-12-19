# Round 6 · two reproducible failures after round 5 (2026-12-17)

Strict build after round 5: green. Serial run of the scan, touched, dependent and Train classes: 364 tests, 2 issues,
both reproducible alone:

```
✘ measurementsFromAccountADisappearOnAccountSwitch(page:) page → .appleHealth at DirectionLiveHostedTests.swift:2035:6:
  Caught error: .timeout("account B no longer renders account A's value on apple-health (200 polls in 7.1 s)")
✘ quickAddAndSelectActivityBothOpenStartOptionsWithHistory() at DirectionLiveWorkoutTests.swift:356:6:
  Caught error: .timeout("Direction workout cover (200 polls in 5.5 s)")
```

The first **passed** in the round-3 serial run and in the full Unit run (whose build had rounds 1–4), so round 4 or 5
probably broke it — review class 3 (account switch): find the cause. Candidates: the start-sheet reads now running from
`DirectionLiveRoot`'s body (`workoutStart`), the `TrainLibrary.sessionsRevision` observation, or the title mapping. Fix
the product if A's value really stays on screen for B; fix the test only if you can show it's the test.

The second is round 5's own test: the Direction workout cover doesn't appear in time when history exists. Find out
whether the start sheet with history now fails to start a session (product) or the test waits for the wrong thing.

You may touch `DirectionLiveRoot.swift` for this round if the cause is there (no other writer is active now). Rules as
before. No commit, push or stash; `make style`. Return the cause of each, the fix, and the exact tests to rerun.
