# Codex brief U1-0 · the old-look sweep test

You work in the git worktree `/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-u1` (branch
`feat/direction-u1`, stacked on `origin/feat/direction-c`). Read `CLAUDE.md` and `.claude/skills/ryft-app-conventions`
(if present) first. **Don't commit, don't push, don't stash, don't touch git state.** Leave everything uncommitted.

## Traps (each has made CI red before)
1. Every presentation ends its content with `presentedRoot()` (`RyftTests/PresentedRootTests.swift`).
2. Every animation goes through the Reduce Motion helpers (`ReduceMotionScanTests`).
3. SwiftLint and SwiftFormat apply to tests: no `as!`, no force unwraps the linter rejects, no extra blank lines.
4. A warning is an error on CI (`RYFT_STRICT_WARNINGS=YES`).
5. A test that pins a count changes with the feature; search tests for old numbers.
6. Run the test you wrote on the simulator.
7. No wall clock in a test; no dependence on the host's time zone or locale.
8. Every `xcodebuild` passes `-derivedDataPath build/DerivedData` (inside this worktree, nowhere else). Scratch files go to
   `build/scratch/`, never `/tmp`.
9. Never `pkill` xcodebuild/xctest/Simulator broadly; kill only your own PIDs.

## Goal
Gate G2 of the beta needs a list of every place where, with `app.design_direction` **on**, the app shows a view of the
**old look** (any SwiftUI screen that isn't from `Ryft/Direction/` — Nocturne / Ryft light / system screens built in
`Ryft/Features`, `Ryft/App`, `Ryft/Design`, …). Write a test that produces that list and keeps it honest.

### 1. The inventory (in the test file, as data)
`RyftTests/DirectionOldLookSweepTests.swift` (Swift Testing, like the other scan tests; read `PresentedRootTests.swift`,
`ReduceMotionScanTests.swift` and `DirectionLiveSourceTests.swift` for how they read sources via `#filePath`).

One entry per **route** that can put something on screen with the flag on. Kinds: `tab`, `push`, `sheet`, `cover`,
`deepLink`, `quickAction`, `notificationTap`, `gate` (onboarding/consent/account gates after the tabs), `system`
(root-level: splash, misconfigured build, import, hydration scan). Fields: kind, route name (e.g. `DirectionRoute.trainLoad`,
`AppRoute.trainSession`, `TrainCoordinator quick action start-workout`), the view type it resolves to, `look`
(`.direction` or `.old`), the `missing-screens` N-number if it has one, and the tier.

Trace it from the code, don't guess:
- Root: `DirectionLiveRoot`, `DirectionLiveShell` (`Ryft/DirectionLive/DirectionLiveRoot.swift`), `AppRootContent` and
  `liveSessionCover` with `direction: true` (`Ryft/App/RyftApp.swift`), `DirectionAppShell` and its `DirectionShellSheet`
  cases and covers (`Ryft/Direction/Screens/DirectionAppShell.swift`), `DirectionRoute`, `DirectionProfileRoute`,
  `DirectionTab`, the workout's own sheets (`Ryft/Direction/Screens/Workout`, `DirectionLiveWorkout`).
- Gates: `DirectionLiveGate` (`Ryft/DirectionLive/DirectionLiveGates.swift`) for every `AppRootGate` case; note where it
  falls back to an old view (e.g. `SignInMethodsView`).
- Deep links and notification taps: `AppRoute` and `DeepLinkRouter` (`Ryft/Navigation/`), `Ryft/Push/AppDelegate.swift`.
  For each `AppRoute` case say what the **Direction** shell shows: e.g. `.trainSession(id)` sets `strain.requestedRoute`,
  which the Direction shell does not read, so it lands on the Train tab root: that is `look: .direction` but note
  "detail not built: N12" in the entry. `.journal(day)`: check whether the Direction shell reads `requestedJournalDay`.
- Quick actions / App Intents / Live Activity: `TrainCoordinator.handle(url)`, `WorkoutLauncher`, `LaunchSequenceModel`.
- Profile rows that open old screens through closures (report a problem, licenses, data export, sign-in methods,
  notifications, Plus, devices …) in `DirectionLiveProfile*.swift`.
- Anything presented by `importPresentations`, `hydrationScanSurface`, `afterFirstRunSheet`, `AddActivitySheet`,
  `FeatureFlagsDebugView` (DEBUG only: list it with kind `system` and tier `debug`).

N-numbers and tiers known so far (from `missing-screens.md`, group A):
N1 Workout · Start (1), N2 Workout · Empty (1), N3 Workout · Add exercise (1), N4 Workout · Custom exercise (2),
N5 Workout · More (1), N6 Workout · Reorder (2), N7 Workout · Notes (2), N8 Workout · Rest length (2),
N9 Workout · Keypad (1), N10 Workout · All sets done (1), N11 Workout · Not synced (2), N12 Workout detail · Strength (2),
N13 Workout detail · Activity (2), N14 Train · History (2), N15 Sync banner (1), N16 Today · No night (1),
N17 Today · No data yet (2). Group A has 33 frames; group B (e.g. Superset with next, Plate calculator) has more.
For anything else, read the Figma section `Missing screens` (`226:2126`, file `MAChpyOXAIV6loMbRtzZx4`) with the Figma
tools (`get_metadata` on `226:2126`; only list its direct child frames, id + name, don't dump the tree) and write them to
`docs/work/2026-12-17-direction-u1/missing-frames.md`. In the inventory, an old-look entry whose screen has a frame in
that section names the frame (`frame: "Workout · Custom exercise" 231:3082`); one with no frame says `frame: none`.
Tier for entries without a known N-number: `?` (the lead assigns it).

### 2. What the test checks
a. **Exhaustive over the route enums.** For every `CaseIterable` route type (`DirectionRoute`, `DirectionProfileRoute`,
   `DirectionTab`, `DirectionShellSheet` if it is one, `AppRootGate` kinds, …) every case has an inventory entry; for
   `AppRoute` (not CaseIterable) use a list of one sample per case and a source scan of `case ` lines in its enum so a new
   case fails. A new case fails with a message that says to add it to the inventory.
b. **Source scan.** Collect the old-look screen types: every `struct X: View` declared outside `Ryft/Direction/` and
   `Ryft/DirectionLive/` whose name ends in `View`, `Sheet`, `Screen`, `Page` or `Flow`. Scan `Ryft/Direction/`,
   `Ryft/DirectionLive/` and the `direction` branches you identified in `RyftApp.swift` for constructions `X(`. Every hit
   must be an inventory entry with `look: .old` (or on a short, commented allow-list for previews and `#if DEBUG`).
   An unlisted hit fails.
c. **The rule of the gate.** A counterpart table `old type → Direction type` for screens that exist in both looks
   (e.g. `SessionView → DirectionLiveWorkout`, `StartWorkoutSheet → DirectionWorkoutStart`, `ProfileView →
   DirectionProfile`, `TodayView/StrainView/SleepView/InsightsView` → the Direction tab views, `CheckinSheet →
   DirectionMorningCheckIn`, `AddSleepSheet → DirectionAddSleep`, `JournalSheet → the Direction journal`,
   `SessionSummarySheet → the Direction summary`, `AddExerciseSheet → the Direction add exercise`, `NumberPad` stays per
   brief: check what the Direction workout uses). Check that each Direction type in the table exists in the sources.
   The test **fails when an inventory entry with `look: .old` names an old type that has a Direction counterpart**, or
   when the source scan finds such an old type constructed on a flag-on path.
d. **Resolution where it is cheap.** For every `DirectionRoute` case, build `route.page(content)` with the mock content
   the Direction previews use and check `String(describing: type(of:))` contains the inventory's view type and none of
   the old-look types. Skip what needs a live environment, with a comment.
e. **The list.** The test renders the old-look entries as markdown lines
   `| kind | route | view type | N / frame | tier |`, sorted, and compares them with the table in
   `docs/work/2026-12-17-direction-u1/old-look.md` (read via `#filePath`). A mismatch fails and prints the expected
   table, so updating the doc is copy-paste. Write that doc with a two-line header (what it is, how it is produced) and
   the table.

## Run
1. `make lint` and `make style` (fix what they say in your files).
2. Build for testing:
   `xcodebuild build-for-testing -project Ryft.xcodeproj -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator,id=B2BD91FE-119A-4E7D-B55F-71C4C94E9553' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
   (that is the private simulator "RYFT U1", an iPhone 16 at 393 × 852 on iOS 27.2; use only this one).
3. `xcodebuild test-without-building` with the same scheme, test plan, destination and derived data, and `-only-testing:RyftTests/DirectionOldLookSweepTests` plus
   `PresentedRootTests` and `ReduceMotionScanTests`. Pipe output into `grep`/`tail`, never into `/tmp`.
4. Re-read your diff against these review classes and say for each whether it applies: 7 (flags: an unknown or absent
   flag is off), 10 (wording). Nothing else should apply to a test-only change.

## Return
- Files changed.
- The old-look table, exactly as in `old-look.md`.
- Anything you could not trace and why.
- The last line of `make lint`, `make style`, the build, and each test run.
