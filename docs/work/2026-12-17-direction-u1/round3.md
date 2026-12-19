# Round 3 · lead's serial simulator run (2026-12-17)

Combined tree (both round-2 writers): `make lint` green, strict build-for-testing `** TEST BUILD SUCCEEDED **`.
Serial run of the scan, touched and dependent classes: **270 tests, 6 issues**. Full log:
`build/scratch/gate-tests.log` (search for `✘`).

## For U1-1/U1-2 (sync banner, Today no night)
1. `DirectionLiveCatchUpTests.swift:156` `accountChangeClearsThePreviousAccountsTimestamp`: Expectation failed:
   `DirectionLiveInputs(state: state, trackers: [], online: true, sync: sync).content.catchUp == nil`.
2. `DirectionLiveNoDeviceTests.swift:349` `trackerNoNightHidesCheckInWithAnOffOrUnknownFlag(flag: nil)`: Expectation
   failed: `adapter.statusReadID(owner:hasTracker:true,…) == nil` (an absent flag must be off: review class 7).
3. `DirectionLiveSourceTests.swift:74` `liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts`: 
   `Ryft/DirectionLive/DirectionLiveNoDevice.swift` stores account data (the `storedAccountData` pattern). Live views keep
   only presentation state; account data comes from the stores. Fix the code, not the scan.
4. `DirectionStringTableTests.swift:408`: `Text(verbatim:)` outside the Debug controls, the specimen and a preview at
   `DirectionCatchUpBanner.swift:40, :45, :69` and `DirectionToday.swift:256`. Use the pattern the rest of Direction
   uses for runtime strings (read the test for what it accepts).

## For U1-3 (workout)
5. `DirectionLiveHostedTests.swift:61` `startWorkoutInQuickAddOpensTheDirectionStartSheet`: timeout "the Direction start
   sheet replaces Quick Add". Your round-1 change skips the start sheet when there is no plan and no past session (N1,
   correct per spec). Decide: the test's account has neither → the test must now expect the empty workout, and a second
   case with a plan or a past session expects the sheet. Or the account has one and the sheet is wrongly skipped → fix.
6. `DirectionLiveWorkoutTests.swift:444` `failedLibraryRefreshKeepsTheSearchAndSavedRows`: `field(searchID, in:
   window)?.text == "Bench"` failed. Find out whether the field loses its text on a failed refresh (product bug, class 6)
   or the test reads the wrong field.
7. `DirectionStringTableTests.swift:408`: `Text(verbatim:)` at `DirectionWorkoutPicker.swift:170, :191, :198` and
   `DirectionWorkoutSheets.swift:277, :281`. Same fix as item 4.

Rules as before (your brief's Traps and file ownership). No commit, push or stash; `make style`. Return per item: cause
(test or product), the fix, and the tests to rerun.
