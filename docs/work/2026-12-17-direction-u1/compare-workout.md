# U1-3 workout comparison

Positions use the 393 × 852 design canvas inside the Figma PNG’s 8 pt bezel. `Matches` means the SwiftUI uses the same component, dimensions and copy treatment. `Fixed` means the source was changed to match. `Exception` records an intentional or data-driven difference. Round 4 supplied the full EN/DE capture set in `build/scratch/u1-shots/`, including hosted captures for Loading, Offline and Replace with an editable plan. The lead confirmed the Empty metric/card/action at y204/290/714, the Add sheet/search/Custom/button at y172/256/688/762, and the All sets done card/strip/Finish at y290/630/714. These captures predate the German session-title fix.

| Frame | Language | Source result | Reference geometry, copy and visual treatment |
| --- | --- | --- | --- |
| [226:2127 Start](../2026-12-12-direction-ui/figma/frames/226-2127.png) | EN | Fixed | Sheet y506, header 76 pt plus 8 pt, rows y590/670/750 at 361 × 68. The partial live capture has rows at y590/670/750 with Pure fill, and the plan row includes the demo’s `about 55 min` estimate. |
| 226:2127 Start | DE | Fixed | Same y506 and y590/670/750 targets. The capture says `Workout starten`, `Letztes Workout wiederholen` and `Leeres Workout`, and uses the named `Upper A` in both plan and repeat details. A repeat with a default session title now uses `Workout`. With only one plan or history choice, the two-row sheet is 80 pt shorter. |
| [226:2298 Empty](../2026-12-12-direction-ui/figma/frames/226-2298.png) | EN | Exception | The partial live capture has metrics y204, first-exercise card y290, Volt action y444–500 and footer y714. Spec §5.5 takes precedence for heart rate. Volume starts at 0 kg and fills the metric row in the updated build. |
| 226:2298 Empty | DE | Exception | Same geometry and §5.5 exception. German text can wrap within the first-exercise card. |
| [226:2415 Empty Finish](../2026-12-12-direction-ui/figma/frames/226-2415.png) | EN | Matches | The partial live capture has a sheet top around y593 and Strain-tinted Discard at y706–762. Keep going has a 44 pt target starting at y774. The dimmed screen omits the first-exercise card, as drawn. |
| 226:2415 Empty Finish | DE | Matches | Same y593/677/706/774 targets. German retains the explanatory copy, Discard and Keep going. |
| [231:2196 Add exercise](../2026-12-12-direction-ui/figma/frames/231-2196.png) | EN | Fixed | Sheet y172, glass search y256 at 361 × 52, Recent card y348 at 173 pt, All exercises y561 at 115 pt, Custom y688 at 62 pt and Volt action y762 at 56 pt. Picker rows now 57 pt with 1 pt separators and 28 pt marks. The live library can scroll beyond the sample rows. |
| 231:2196 Add exercise | DE | Fixed | Same layout targets. `2 Übungen hinzufügen` follows the selection count. Built-in exercise names use served German fields, including offline. |
| [231:2397 Replace](../2026-12-12-direction-ui/figma/frames/231-2397.png) | EN | Fixed | Sheet y240, search y324, Similar y416 at 173 pt, All exercises y629 at 115 pt, plan row y756 at 62 pt. Rows omit selection marks as drawn. Hosted capture supplies an editable plan. |
| 231:2397 Replace | DE | Fixed | Same geometry targets. The live capture says `Bankdrücken ersetzen` and shows `Training` behind the sheet, now mapped to `Workout`. The hosted editable-plan capture shows `Plan ebenfalls ändern` and a named session, `Strength · Upper Body`. |
| [231:2577 Loading](../2026-12-12-direction-ui/figma/frames/231-2577.png) | EN | Fixed | Sheet y305, search y389, Hairline stub y453 at 64 × 12, Pure skeleton card y477 at 361 × 341 with six 56 pt rows and five dividers. |
| 231:2577 Loading | DE | Fixed | Same y305/389/453/477 targets and German search copy. The pending read controls when rows appear. |
| [231:2735 No results](../2026-12-12-direction-ui/figma/frames/231-2735.png) | EN | Fixed | Sheet y455, search y539, empty area y603 at 146 pt, 48 pt Pure icon at y631, custom row y761 at 361 × 57 with the typed name in Muted. |
| 231:2735 No results | DE | Fixed | Same y455/539/603/631/761 targets. German uses localized guidance and carries the entered name verbatim. |
| [231:2875 Offline](../2026-12-12-direction-ui/figma/frames/231-2875.png) | EN | Fixed | Sheet y144, search y228, Muted notice y292 with 16 pt info glyph and 8 pt gap. Recent, All, Custom and Add target y348/561/688/762. A queued workout can also show its sync line behind the sheet. |
| 231:2875 Offline | DE | Fixed | Same y144/228/292/348/561/688/762 targets. Uses the existing German offline-library copy. |
| [226:2535 More](../2026-12-12-direction-ui/figma/frames/226-2535.png) | EN | Matches | Sheet y227, content y311, Pure cards y339/567 at 361 × 188/251, 62 pt rows and 1 pt separators. The Rest row shows the exercise’s duration and destructive icons use Strain tint. |
| 226:2535 More | DE | Fixed | Same frame and actions. More already uses `Workout` for the section and `Workout verwerfen` for the action. Its dimmed session header said `Training`, now mapped to `Workout`. Duration uses m:ss in both languages. |
| [226:2726 Keypad](../2026-12-12-direction-ui/figma/frames/226-2726.png) | EN | Exception | Exercise y290 at 365 × 330, 48 pt set pitch, 84 × 36 fields with 1.5 pt outlines and active Volt at 30%. Owner’s keypad stays. Panel target y524, visible caps 76/76/104 × 40, grid y588–812 with 50 pt keys. EN uses a period where the frame draws a comma. The app adds 44 pt hit targets and uses System typography. |
| 226:2726 Keypad | DE | Exception | Same frame and owner keypad. Decimal and step labels use the German comma. The frame’s step labels show periods. |
| [226:2863 All sets done](../2026-12-12-direction-ui/figma/frames/226-2863.png) | EN | Fixed | Exercise y290, Pure completion strip y630 at 365 × 60 now uses R24, Add outline 132 × 36 with a 44 pt target, Volt Finish y714 at 361 × 56. The live counts come from the session’s exercises and completed sets. |
| 226:2863 All sets done | DE | Fixed | Same y290/630/714 targets. The live capture uses `Workout beenden` and the session’s `1 Übung · 4 Sätze`. The title read `Training`, now mapped to `Workout`. Both singular and plural are checked for the German count treatment. |

## Capture plan

Run in the existing **RYFT U1** iPhone 16 simulator (`B2BD91FE-119A-4E7D-B55F-71C4C94E9553`). The flag-on demo app uses the existing package C capture mechanism through `XCUIScreen`. Set the status bar to 9:41 for the live screenshots. The hosted captures use the same 393 × 852 layout with a 59 pt top and 34 pt bottom safe area and expose states the normal demo cannot hold reliably.

Each live workout test launches with `-RyftDirection 1 -demoMode YES -RyftTab strain -RyftResetTrain YES -coachMarks.today.done YES -RyftFlags train.enabled,today.my_day,activities.manual,recovery.checkin`. The existing test reset clears the private simulator’s local Train state for each language. The English test adds `-AppleLanguages (en) -AppleLocale en_US`, and the German test adds `-AppleLanguages (de) -AppleLocale de_DE`. The hosted test sets those locales on the fixture and writes `-hosted` files alongside the live PNGs.

| Frames | EN | DE | Setup |
| --- | --- | --- | --- |
| 226-2127, 226-2298, 226-2415 | `testWorkoutEnglish` | `testWorkoutGerman` | Quick Add → Start, Empty session, Finish. |
| 226-2535, 226-2726, 226-2863 | `testWorkoutEnglish` | `testWorkoutGerman` | Add Bench press, add a fourth set, check the first, open More, focus the second weight, then complete every set. |
| 231-2196, 231-2397, 231-2735 | `testWorkoutEnglish` and hosted `en` | `testWorkoutGerman` and hosted `de` | Select two existing exercises, open Replace from More, and search for an unmatched name with an empty selection. The hosted Replace fixture shows three Similar rows and the plan switch. |
| 231-2577, 231-2875 | Hosted `en` | Hosted `de` | `capturePickerStates` holds the cold library load or the saved library with two selections. The offline upload regression checks the live write separately. |

```sh
mkdir -p build/scratch/u1-shots
touch build/scratch/u1-shots/enabled
u1_sim=B2BD91FE-119A-4E7D-B55F-71C4C94E9553
u1_destination="platform=iOS Simulator,id=$u1_sim"
xcrun simctl status_bar "$u1_sim" override --time '9:41'
xcodebuild -project Ryft.xcodeproj -scheme Ryft -testPlan Full -destination "$u1_destination" \
  -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES build-for-testing
xcodebuild -project Ryft.xcodeproj -scheme Ryft -testPlan Full -destination "$u1_destination" \
  -derivedDataPath build/DerivedData -parallel-testing-enabled NO \
  -only-testing:RyftTests/PresentedRootTests \
  -only-testing:RyftTests/ReduceMotionScanTests \
  -only-testing:RyftTests/DirectionPresentedRootTests \
  -only-testing:RyftTests/DirectionPackageCCaptureTests \
  -only-testing:RyftTests/DirectionLiveSourceTests \
  -only-testing:RyftTests/DirectionLiveHostedTests \
  -only-testing:RyftTests/DirectionLiveWorkoutTests \
  -only-testing:RyftTests/DirectionOldLookSweepTests \
  -only-testing:RyftTests/DirectionStringTableTests \
  test-without-building
xcodebuild -project Ryft.xcodeproj -scheme Ryft -testPlan Full -destination "$u1_destination" \
  -derivedDataPath build/DerivedData -parallel-testing-enabled NO \
  -only-testing:RyftUITests/DirectionLiveTrainCaptureUITests/testWorkoutEnglish \
  -only-testing:RyftUITests/DirectionLiveTrainCaptureUITests/testWorkoutGerman \
  test-without-building
```

Compare each PNG to the Figma link for its row. Measure full-width sheets by their top boundary and center fill, then compare the blocks listed above and sample Cloud, Pure, Hairline, Muted, Carbon and Volt. Check the German render independently for wraps and served names. Where the application diverges, fix and re-run the matching language pair.

## Regression checks

| Class | Coverage |
| --- | --- |
| 3 · Account switch | `switchingAccountsClosesWorkoutSheets` checks Add, More and Start. Its Add check now looks for the actual UIKit search field before switching accounts. `startOptionsSkipThePreviousAccountsLocalHistory` checks that the next account cannot repeat a stored workout owned by the previous account. `accountChangeRejectsOldCallbacksAndNeverReplaysTheOldSet` covers the old callbacks and writes. |
| 5 · Offline queue | `addingFromTheSavedLibraryQueuesTheEditAndARefusalLetsTheNextSessionUpload` and `consentAndRefusalLeaveTheNewestEditQueued` cover continued replay and newer local edits. |
| 6 · Failure paths | `aFailedAddKeepsTheWholeSelection` and `failedLibraryRefreshKeepsTheSearchAndSavedRows` read the UIKit field’s text while checking the marks, notice and retained rows. Round 3 reached the post-refresh check. Its earlier assertion had polled for the row alone and then received `nil` from UIKit. The initial wait now requires both the rendered query and the cached row. |
| 7 · Flags | The existing Train gate still controls the Start and workout routes. The patch adds no flag handling. |
| 10 · What the user reads | `anUnmatchedSearchPrefillsTheCustomExercise` inspects the UIKit Name field. `checkingTheLastSetShowsActualCountsAndKeepsAddReachable` verifies counts, Add and the volume-only metric row. `germanEmptyWorkoutDisplaysTheDirectionTitle` checks the German heading and the stored wire title for a legacy default, an empty title and a named session. The source scan now accepts the five formatted strings in the picker and start sheet. |

## Tap audit

The tap outcomes below come from the stored interaction tables, the action wiring and the specified behavior. The capture tests exercise the main live sequence when run.

| Frame | Tap and outcome |
| --- | --- |
| 226:2127 Start | Dim and header close → activity picker. Plan → planned session. Repeat → a fresh session copied from the displayed previous session. Empty → empty workout. Background Close, Most frequent, Strength training and Outdoor run are inherited Figma links behind the modal. Dim dismisses it before the underlying picker can receive a new tap. Outdoor run uses Select activity’s existing logging policy. |
| 226:2298 Empty | Minimise → Today with the session still running. More → workout-only actions while there is no exercise. Rest timer → running rest with the default length. Finish → empty Finish. Add exercise → picker. |
| 226:2415 Empty Finish | Dim, header close and Keep going → empty workout. Discard → Train. The dimmed Minimise, Rest and Finish links are inherited and blocked by the modal. There is no action to save an empty workout. |
| 231:2196 Add exercise | Dim and header close → current workout. Search filters exercises, a row toggles its mark, Custom opens the form, and successful Add returns to the workout. A rejected local selection stays selected with a failure message. Background Minimise, More, Rest and Finish are blocked while the picker is open. |
| 231:2397 Replace | Dim and header close → current workout. Incline bench press, Dumbbell bench press, Push-up, Back squat and Barbell row route through the same replacement action. The switch is off on entry. With it off only the session changes. Background Minimise, More, Rest and Finish are blocked. |
| 231:2577 Loading | Dim and header close → current workout. Search stays editable. The skeleton resolves on a read, with no prototype-only 1.2 s delay. Background Minimise, More, Rest and Finish are blocked. |
| 231:2735 No results | Dim and header close → current workout. Search submission closes the keyboard with the query preserved. Custom opens the form with that query in Name. Clearing the search restores the results. Background Minimise, More, Rest and Finish are blocked. |
| 231:2875 Offline | Dim and header close → current workout. Cached rows select and deselect. Custom opens the form. Add writes locally and the existing session outbox sends it when possible. Background Minimise, More, Rest and Finish are blocked. |
| 226:2535 More | Dim and header close → current workout. Add → picker. Reorder → reorder sheet. Discard → Train. Replace → picker for the current exercise. Notes → notes. Rest → exercise rest length. Remove → current session without that exercise. Background Minimise, Rest and Finish are blocked. |
| 226:2726 Keypad | Minimise → Today. The active field carries a Volt tint and selection trait. Weight steps are −2.5 and +2.5. Next goes from weight to reps, then checks the open set and hands off to the existing rest/advance behavior. Digits, decimal and Backspace use the existing pad. |
| 226:2863 All sets done | Minimise → Today. Add exercise → picker, and adding a row gives the session open sets again. Finish workout → populated Finish confirmation. |

## Decisions and lead integration

- The modal consumes the dimmed backdrop taps inherited in Figma. From the visible sheet, Close or the shade dismisses first. This also keeps covered controls out of the accessibility tree.
- The empty Finish keeps the drawn Keep going dismissal. Discard is the only action that ends the workout. There is no save action while no sets are checked.
- The current `DirectionWorkoutStart` skips its sheet content and invokes the guarded empty action when the existing plan and history reads return no options. Quick Add still traverses `DirectionAppShell`’s activity cover while that decision resolves. If the native `train.showsStart` entry needs to skip even its presentation, the live-root owner must resolve the same choices before opening the native sheet, and clear `showsStart` before invoking the account-bound `startEmpty` branch. The shell can make the same decision before opening its activity cover. Account changes already recreate the live shell by `AccountBinding` and close `train.showsStart` through `TrainCoordinator.accountChanged()`.
- The library’s refresh reports a combined exercise/plan refresh failure. The picker uses an honest workout-data refresh message in the same slot as the offline notice, retains cached rows and preserves search input. The supplied offline frame retains its original offline copy.
- The live session uses stored counts, timestamps and available exercise names. Spec §5.5 omits heart rate from the live beta workout, both empty and underway. The strength volume tile fills the row. The design fixtures can still supply a reading and an editable plan for comparison.
- `SessionFactory.empty` persists the shared localized `Workout` title. `SessionFactory.repeating` uses the same default when the old title is empty, and the sync service sends `LocalSession.wire`. Direction maps an empty title or either shipped default title when it prepares the workout header, repeat detail and summary. More and Replace share that header. The existing Direction key `workout_title` is `Workout` in both languages. Named plan rows continue to use their plan day name.
- Round 3’s Quick Add timeout came from an old test expecting all three choices. `quickAddWorkoutUsesHistoryWhenThereIsNoPlan` covers the blank account starting immediately and the history-only account getting a repeat choice. Rerun it with `DirectionLiveWorkoutTests`, `DirectionStringTableTests` and the capture gates above after a fresh strict build.
