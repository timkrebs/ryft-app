# U1-3 round 2 · lead's simulator results (2026-12-17)

Build for testing (Full plan, `RYFT_STRICT_WARNINGS=YES`): `** TEST BUILD SUCCEEDED **`. `make lint` green, `make style`
clean in this diff. Your five strings are in `Direction.xcstrings` and `scripts/direction-strings-extra.json` (German
"Übungen konnten nicht hinzugefügt werden. Versuche es erneut.", the catalog's phrasing); the key count is 898.

## Unit failures (serial run, `DirectionLiveWorkoutTests`)
```
✘ switchingAccountsClosesWorkoutSheets(sheet:) sheet → "picker" at DirectionLiveWorkoutTests.swift:320:6: Caught error: .timeout("the previous account's workout sheet is open (200 polls in 5.8 s)")
✘ anUnmatchedSearchPrefillsTheCustomExercise() at DirectionLiveWorkoutTests.swift:376:6: Caught error: .timeout("the custom name is prefilled (200 polls in 5.5 s)")
✘ aFailedAddKeepsTheWholeSelection() at DirectionLiveWorkoutTests.swift:403:13: Expectation failed: node("direction.workout.searchExercises", in: window)?.value == "press"
✘ failedLibraryRefreshKeepsTheSearchAndSavedRows() at :419:13: Expectation failed: node(searchID, in: window)?.value == "Bench"
✘ failedLibraryRefreshKeepsTheSearchAndSavedRows() at :408:6: Caught error: .timeout("the failed read keeps the search and selected exercise (200 polls in 5.5 s)")
✘ checkingTheLastSetShowsActualCountsAndKeepsAddReachable() at :483:6: Caught error: .timeout("the workout is visible (200 polls in 6.4 s)")
```
Decide for each: test bug (e.g. the search field's accessibility value isn't its text; a hosted keyboard/first-responder
trap, see trap 13 in CLAUDE-era docs: a hosted test that raises the keyboard owns it) or product bug (the picker doesn't
close on account switch; the custom name isn't prefilled). Fix the cause, not the timeout.

## UI capture failures (`DirectionLiveTrainCaptureUITests`, serial)
```
DirectionLiveTrainCaptureUITests.swift:243: error: testWorkoutEnglish : Failed to get matching snapshot: No matches found … '"direction.workout.keepGoing" IN identifiers'
DirectionLiveTrainCaptureUITests.swift:209: error: testWorkoutGerman : XCTAssertTrue failed - 226-2127
```
No PNG was written to `build/scratch/u1-shots/`. Make both tests reach every workout frame of the capture plan and
write the PNGs there.

## Spec point
`compare-workout.md` says the empty workout labels the missing heart rate. Spec §5.5: "Heart rate: not in the beta …
The metric is left out and the row closes up (decided)." Make the live workout leave it out (no label), in both the
empty and the running state, unless C already does and the note is about the fixture only — say which.

## Then
Re-read your diff against review classes 3, 5, 6, 10. Return: what you changed, which failures were test bugs and which
product bugs, and the exact commands for me to rerun.
