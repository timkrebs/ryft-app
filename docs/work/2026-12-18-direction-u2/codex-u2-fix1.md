# U2 fix 1: three failing tests from the lead's simulator run

Read `docs/work/2026-12-18-direction-u2/codex-common.md`. U2-D, U2-C and U2-E are in the tree, uncommitted. The lead
ran the strict build (green, no warnings) and the tests on the simulator. You can't run the simulator; reason from the
code and the values below, fix the **code** (not the expectation) unless the expectation itself is wrong, and say which.

1. `DirectionActivityLayoutTests.formShowsGermanLabelsAndTheWholeSpeedWarning(tooFast:)` (both arguments), AX5 German,
   width 393: the sheet title is truncated:
   `A label was truncated in 253-3094: Layout(lines: [… "Aktivität erfassen" …], isTruncated: true, numberOfLines: 1)`.
   The title must show in full at AX5 German (wrap, as other Direction sheet headers do at large sizes; don't shrink
   the type below the token). Check `DirectionSheetHeader` (U2-D changed it) and the activity sheet header together, and
   the picker title "Sportart" with them.
2. `DirectionSplashTests.delayedCaptionKeepsOneCentredTile` (all four cases): the `splash.mark` accessibility node's frame
   is `(0.0, -140.0, 420.0, 992.0)`, not a 112 × 112 tile centred in 393 × 852, and the caption is 370 pt below its
   maxY. The identifier/label sit on the view before `.frame(maxWidth: .infinity, maxHeight: .infinity)` and the
   `.ignoresSafeArea()`, so the element takes the whole page (larger than the window). Make the accessibility element the
   tile itself, keep the tile centred on the screen, the caption 24 pt under it, the page background full-bleed. Check
   `DirectionMisconfiguredBuild` for the same mistake.
3. `DirectionLiveProfileHostedTests.signInMethodsPresentsOnlyTheMatchingLogOutPrompt(queued:)` (both): times out at
   line 252, `Log out from Sign-in methods (200 polls in 5.3 s)`: after tapping "Methods" no presented node has
   `SignInMethodsID.logOut`. Find out whether the sign-in-methods sheet opens at all in this host (the scope opens it on
   `pushedRoute` change; the rig may need `.signInMethodsBeforeLogOut` handled, the methods load, or a longer wait), and
   whether `directionLogOutConfirmation` on both the page and the sheet breaks the presentation (two `.sheet` modifiers
   on the same binding / a sheet on a presenter that is already presenting). Fix the code if the product path is broken;
   only the test if the test is wrong, and say which.

Not yours: `DirectionLiveSourceTests.liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts` fails on U1's
`DirectionLiveWorkout.swift` (`navigation`); leave it.

Then: `make style`, the string checks, a strict type-check of what you changed. Answer: the cause of each, what you
changed, and the files.
