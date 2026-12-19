# U1 owner round 2 (device test 2026-12-18 07:50): earlier exercises reachable, running-workout pill

Worktree `app/.worktrees/direction-u1`, branch `feat/direction-u1`, **uncommitted**. Build on top of the uncommitted
state. Do not commit, stash, reset or clean.

## V24: cause of "all previous exercises disappear" (found before the fix)

**Display, not data loss.**
- `Ryft/DirectionLive/DirectionLiveWorkout.swift:348`: `result.add` calls `select(first.id)`. After "Add 2" to a 5-exercise
  workout, the screen jumps to the first added exercise ("Exercise 6 of 7").
- `Ryft/Direction/Screens/Workout/DirectionWorkout.swift:143–164`: only `data.current`'s card is drawn, plus a single "Next"
  row. Earlier exercises have no visible entry. The horizontal swipe on the card (`:145`) is the only way back, and nothing
  shows it.
- `DirectionWorkoutSheets.swift:228–258`: the Reorder rows have no tap action (agent finding: "Reorder rows aren't
  tappable").
- Data is kept:
  - `SessionController.add` (`Ryft/Features/Train/Session/SessionController.swift:473`) → `SessionFactory.add`
    (`Ryft/Train/SessionFactory.swift:58–66`) appends at max position + 1;
  - the PUT sends `s.wire` built from every local row at send time (`Ryft/Train/TrainSyncService.swift:1668`);
  - a 409 merge keeps every local exercise and set (`Ryft/Train/SessionMerge.swift:21–33`).

## What to build

### A. Stay on the current exercise after "Add exercises" (lead decision D9, reversible)
1. `DirectionWorkoutAdapter.actions(select:)` `result.add`:
   - with a current exercise, keep it: `select(<current id>)` *before* adding, so a page change inside the controller
     can't move the screen;
   - with none (an empty workout), show the first added one, as today;
   - make `add` report how many exercises were actually added (archived ones are dropped). Change the closure to return
     `Int` (0 = failed), and update every caller and test.
2. Confirmation, **frame exception 1** (no frame; made only of existing components):
   - after a successful add, show "1 exercise added" / "N exercises added" (de: "1 Übung hinzugefügt" /
     "N Übungen hinzugefügt"), one plural string in `Direction.xcstrings` with en + de;
   - draw it with the existing **`DirectionBannerRow`** (dumbbell or check icon, the tint and tile the Today banners
     use, no chevron, no action), in the slot where the undo card sits under the set card;
   - motion: the sync banner's (`DirectionSurfaceMetrics.syncBannerDuration`, move from top + opacity); under Reduce
     Motion, opacity only (`reduceMotion ? … : …`);
   - it goes after about 3 s through an injectable delay (no wall clock in tests);
   - post a VoiceOver announcement with the same text;
   - identifier `direction.workout.addedConfirmation`.

### B. Every exercise reachable both ways (frame `176:1897`)
1. Keep the horizontal swipe on the set card (`DirectionWorkout.swift:145`). Make it discoverable: the card slides in from
   the side it came from (push transition keyed on the exercise id), opacity under Reduce Motion.
2. **Frame exception 2:** "Exercise n of N" in the set card's subtitle (`DirectionWorkoutControls.swift:72`) becomes a
   button (≥ 44 pt hit area, no new visual) that opens the existing `.reorder` sheet (`DirectionWorkoutReorder`).
   - identifier `direction.workout.exerciseList`;
   - VoiceOver hint "Shows all exercises." (de "Zeigt alle Übungen.").
3. In `DirectionWorkoutReorder`, a tap on a row's title area calls `actions.show(id)` and closes the sheet. Keep the
   remove button, drag and drop, and the adjustable action.
   - identifier `direction.workout.exerciseList.row.<index>`;
   - VoiceOver hint "Opens this exercise." (de "Öffnet diese Übung.").
   - The More → Reorder entry gets the same rows.
4. A finished exercise stays reachable and shows its done sets (the card already draws checked sets: keep it so).

### C. The running-workout pill (frame `176:2404`, saved read `docs/work/2026-12-12-direction-ui/figma/frames/176-2404.*`)
1. A Direction component (plain inputs, no app types), e.g. `Ryft/Direction/Components/Surfaces/DirectionWorkoutPill.swift`,
   with a `#Preview`. Layout per the frame:
   - 14 pt side margins (365 wide on 393), height 52 as a **minimum** that grows with Dynamic Type, capsule (radius 26);
   - an 8 pt dot at x 17 (the frame's Strain dot), then the title at x 35, 14 pt semibold (the Direction text style with
     that size and weight), one line, truncating;
   - the running time right-aligned, 14 pt semibold, monospaced digits, the same clock format as the workout's elapsed
     time; then the 20 pt `up` icon, 19 pt from the trailing edge;
   - it sits **8 pt above the tab bar**.
   - **Owner's wish, overriding the frame's glass:** fill `DirectionColor.volt`, text and icon `DirectionColor.carbon`,
     no blur or material. Keep the frame's shadow only if a Direction token exists for it. Say so in a code comment
     ("Volt fill: the owner's explicit wish, 2026-12-18; the frame 176:2404 draws glass").
2. Ticking: the pill's own `TimelineView(.periodic(by: 1))`; the time is computed from an input `startedAt` and an
   input `now`/elapsed closure, so the tests can freeze it.
3. Tap → `train.resume()`, guarded by the owner check.
4. VoiceOver: one element, label "Workout running, <title>, <time>." and hint "Opens the workout.". German: "Training
   läuft, <title>, <time>." and "Öffnet das Training.". First check the German noun the Direction catalog already uses
   for "workout" and use that. Button trait; identifier `direction.workout.runningPill`.
5. Where: in `DirectionTabShell` (`DirectionAppShell.swift`), a new optional input (default nil, so the fixture
   initialisers don't change).
   - Over every tab (Today, Train, Fuel, Health) and over the Profile overlay and Profile pushes;
   - where the tab bar is hidden (a profile page), it sits at the tab bar's bottom padding instead;
   - under the entry overlays and sheets;
   - while it shows, the tab scroll content's bottom margin grows by the pill's height + 8, so the last card stays
     reachable.
6. When (computed in `DirectionLive`, never in `Direction/`):
   - `train.active` is a session in progress;
   - `train.live == nil` (cover closed) and `train.summary == nil`;
   - not while a start is on its way to the cover: `TrainCoordinator.opening` is `@ObservationIgnored`, so add an
     observable flag, or the pill flashes for the 450 ms between the start sheet and the cover;
   - the account: `AccountBinding.isCurrent(in: env)`, `!env.auth.isLeaving`, `!env.auth.isDeletingAccount`,
     `TrainCoordinator.mayShow(active, in: train.sync)` and `train.sync.store.readScope().admits(active)` (class 3: never
     A's session for B);
   - not gated on a flag: a running session stays reachable.
   - It goes when the session finishes or is discarded.
7. Minimise (`DirectionLiveWorkout.swift:124–129`): drop `state.selectedTab = .today`. Screens §5.5: "Minimise returns
   to where the user was and shows the pill."
8. Make `directionWorkoutTitle` (`DirectionLiveWorkout.swift:494`) internal and reuse it for the pill title.

### D. V14: Start workout sheet height
`DirectionWorkoutSheets.swift:273`: U1 made it 312/232/152. Restore the pre-U1 `min(312, proxy.size.height)` for every
case.

### Not in scope (package L)
Start workout not scrolling at AX5, the Add-exercise list, the Finish sheet, rest timer word breaks.

## Acceptance steps (from the brief; do not weaken)

| Step | Mark | Test to write |
|---|---|---|
| T1 | T | Unit/hosted. Running session with 5 exercises, sets logged on 1 and 2; add 2 through the adapter's `actions.add`. Assert that the model has 7 exercises and exercises 1–2 keep their completed sets; that the queued PUT body (mock remote) holds 7 exercises with those sets; that after a relaunch (a new store on the same container) you read the same back; and that the current exercise did **not** change (this part fails without the fix). Extend `RyftTests/Direction/DirectionWorkoutOnlineAddTests.swift` or add a class. |
| T2 | T | Same session: jump to exercise 1 via the list (the reorder row's tap), then the swipe action. Current index 0, then 1; exercise 1's sets are checked in `data`. |
| T3 | T | Pill visibility. A session is open and the cover closed: shown on each tab for account A. Never for B (another binding). Gone after finish and after discard, and while the cover is open. Not during the opening delay. A hosted test asserts the identifier on Today, Train, Fuel and Health. |
| UI | the owner's path | `RyftUITests/DirectionWorkoutAddExercisesUITests.swift`: start with the first choice; log a set on exercise 1; Next; Add exercise → 2 → confirm. Then: still "Exercise 2 of n+2"; the confirmation is shown; a swipe right shows exercise 1 with its checked set; a tap on the counter → the list → the first row shows exercise 1. Minimise: the pill shows on Today, Train and Health, and a tap opens the workout. Finish: the pill is gone. Update the existing tests there that expected the jump to the added exercise. |

## Gate (Codex runs it; the lead re-checks)
Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go in `build/scratch/`.
1. `make lint`
2. `make style`
3. build for testing with `RYFT_STRICT_WARNINGS=YES`
4. `PresentedRootTests`, `ReduceMotionScanTests`
5. every test class the diff touches, plus the new ones
6. every test class that uses a changed type (`git grep -l -E 'DirectionWorkoutActions|DirectionAppShell|DirectionWorkoutReorder|DirectionWorkoutAdapter|TrainCoordinator|DirectionWorkoutSetCard' -- RyftTests RyftUITests`)
7. `DirectionWorkoutAddExercisesUITests` on the simulator

## Review (Codex adversarial, uncommitted tree) and outcome
- No blocker. Fixed: pill tap compares the full sync binding (2/3); Undo before the add confirmation (2/10).
- Fixed from the UI test: the counter was a Button that a swipe starting on it left dead; now a tap gesture with the button trait.
- Open (lead, cost cap): pill can cover Profile → Apple Health's fixed Open Health button (10); replace-then-jump selection race in the pre-existing replace path (2); confirmation can sit below the fold on a long exercise (10); slide transition dropped (swipe and list both work); flag test nit (7); confirmation appears without fade under Reduce Motion, as the sync banner does.
- Residual R1: the first launch after an install offers no plan, so Start workout begins an empty one (U1 round 1, package L).
