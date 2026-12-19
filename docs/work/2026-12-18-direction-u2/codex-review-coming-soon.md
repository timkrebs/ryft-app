# U2 follow-up: adversarial review of the "Coming soon" Add activity change (read-only)

You review; you don't edit any file and you don't build. Worktree `build/wt-direction-u2`, branch `feat/direction-u2`.
The change under review is **only the uncommitted diff** (`git diff HEAD`, 6 files); HEAD `650d7a3d` is U2 as the owner
approved it on the device. Read `CLAUDE.md` for the rules.

## Intent (head architect's decision)
`activities.manual` is **off in the beta**. With it off, Quick Add → "Add activity" opened the activity picker in
"log" mode, whose catalog is empty without `canLog` (`Ryft/DirectionLive/DirectionLiveRoot.swift` `trainPages`), so the
page only said "Activity logging is unavailable." The change: while the live app can't log an activity
(`screens.myDay.isEnabled && screens.myDay.addsManually` is false), the live root adds a new Coming-soon area
`.activities`, and `DirectionQuickAdd` renders the Add activity tile in the existing Coming-soon tile style (no button,
same as Log meal / Scan barcode under `.fuel`). With the flag on, the tile opens U2's picker and sheet as before.
"Start workout" stays as it is, gated by `train.enabled`.

## Try hard to break it
For each finding: severity (blocker / should-fix / nit), file:line, the concrete failure scenario (inputs/state → wrong
result), and the review class (consent, stale state, account switch, once only, offline queue, failure paths,
flags/rollouts/config, secrets/logs, numbers, what the user reads).

1. **Every other route into the activity picker** (`DirectionRoute.selectActivity`, `logsActivity`, `input.catalog`,
   `input.choose`) — Quick Add "Start workout" (incl. its fallback `open(.selectActivity)` when `quickStart` is nil),
   the empty Train tab's "Start workout" (`DirectionEmptyTab.swift`), anything on Today or Train, the Effort page, the
   prototype root. With `activities.manual` off, can any of them still land on the empty "unavailable" picker? List each
   route with the flags under which it dead-ends.
2. **The beta's flags.** Read the platform's beta flag script without touching the platform checkout's working tree:
   `git -C ../plattform show origin/main:scripts/beta_flags.py` (or read the file if that is refused). Report the values
   of `activities.manual`, `train.enabled` and `today.my_day` in the beta, and say whether any route in (1) dead-ends
   with those values.
3. **Flags, rollouts.** `newest` vs `isOn` (`MyDayViewModel.addsManually` uses `newest`; `canAdd` also checks a 14-day
   window): can the tile be live while the picker still has no sports (e.g. Train's day more than 14 days back), or be
   "Coming soon" while logging works? Does the flag flipping while Quick Add is open leave a stale tile that opens the
   dead end?
4. **What the user reads.** VoiceOver label of the Coming-soon tile; it isn't announced as a button; the tile keeps its
   44 pt; German string present (`coming_soon` in `Direction.xcstrings`); no layout change for the other tiles.
5. **Tests.** `RyftTests/Direction/DirectionLiveHostedTests.swift` `quickAddActivityIsComingSoonUntilManualLoggingIsOn`:
   does it walk the owner's path, can it pass for the wrong reason, any wall clock / time zone / keyboard dependency
   (traps 10, 13, 14)? Any existing test that pins the Coming-soon set or the Quick Add tiles and now breaks
   (`git grep` in `RyftTests` and `RyftUITests` for `direction.quick.activity`, `DirectionComingSoonArea`, `comingSoon:`).
6. **Scan tests**: `PresentedRootTests`, `ReduceMotionScanTests`, `NocturneGateTests`, `DirectionLiveSourceTests` —
   does the diff trip any of their rules (read the tests' rules, don't run them)?
7. Anything else that would make the owner's TestFlight check fail.

Answer as a ranked list, most severe first, then "no finding" for any area above you checked and found clean. Write
nothing to disk except, if you need scratch space, under `build/scratch/` in the worktree.
