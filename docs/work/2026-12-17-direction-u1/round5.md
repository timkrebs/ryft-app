# Round 5 · U1-3 only · review findings (2026-12-17)

Two read-only reviews of the workout diff found no blocker. Fix these, each with a test that fails without the fix.

1. **Ownerless local session in the start sheet** (security, class 3). `DirectionLiveWorkout.swift:477`
   `admitsPreviousSession` admits a local session with no owner (`sync.owner(of:) == nil`). A's never-owned session can
   show on B's start sheet and "Repeat last" copies A's exercises into B's upload. Return `false` for a session that is
   stored locally without an owner; keep `true` only for one that isn't stored locally (from the platform's list).
2. **Blank start sheet while it waits.** `DirectionWorkoutSheets.swift:268-293`, `DirectionLiveWorkout.swift:458-468`:
   with no cached plan or session, the sheet is `Color.clear` (hidden from VoiceOver) while `refreshToday()` then
   `sessionsRead()` run one after the other; Quick Add shows an empty system sheet with no close. Spec: never a blank
   screen. Show the "Empty session" row (N1's third row, always valid) right away and add the plan/repeat rows when the
   reads answer; if both answer with nothing, start empty as now. Run the two reads concurrently (`async let`).
3. **A failed Add can't succeed on retry.** `DirectionWorkout.swift:303`, `DirectionLiveWorkout.swift:350-356`: a selected
   id that no longer resolves (archived during a refresh) keeps failing and can't be deselected. Drop selected ids that are
   no longer listed when the rows change, and on add, add the ones that resolve and keep the user's other input. Fix
   `aFailedAddKeepsTheWholeSelection` so its catalog behaves like the real one.
4. **"Next" on reps.** `DirectionLiveWorkout.swift:327-338` now checks the set (haptic, rest timer, maybe All sets done).
   The frame's prototype doesn't define it and the owner tested C's behaviour on 2026-12-16. **Restore C's behaviour**
   (`git show origin/feat/direction-c:Ryft/DirectionLive/DirectionLiveWorkout.swift`); keep weight → reps.
5. **Title mapping too wide.** `directionWorkoutTitle` shows any stored "Training" as "Workout", including a plan day
   really named "Training". Map only an empty title or the localized default on a session that has no plan.

Rules as before: only the workout files, `DirectionLiveWorkout.swift`, `TrainLibrary.swift` and their tests; not the
banner/Today/live-root files or the catalog (name any new key with EN and DE). No commit, push or stash; `make style`.
Return per item: the fix and the test.
