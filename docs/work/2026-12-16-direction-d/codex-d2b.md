# D2b · Failures from the lead's simulator run of D2

First read `codex-common.md` (incl. the Update: no simulator for you). D1, D1b, D2 are in the tree uncommitted: keep
them. The strict build passes. These tests failed (serial run, `-parallel-testing-enabled NO`). Fix the right side
(code or test) and say which, for each:

1. `DirectionStringTableTests` "Every localized use in Ryft/Direction/ names table Direction…" — 2 problems:
   `DirectionProfileDataPages.swift:112: Text(verbatim:) outside the Debug controls, the specimen and a #Preview` and
   `DirectionProfileLivePages.swift:288: Text(verbatim:) …`. Use `Text(String(…))` as the rest of these files do, or a
   table key.
2. `DirectionLiveSourceTests.liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts()` line 76:
   `Ryft/DirectionLive/DirectionLiveProfileBody.swift stores ["working", "failed", "policy"]`, allowed `[]`. Direction
   live views may not keep their own state for these: move them to the existing model (e.g. `BodySettingsEditor` /
   `OnboardingCoordinator` already track busy/failure/policy) or derive them; don't widen the allow-list unless the
   test's rule clearly permits presentation-only state, and say why.
3. `DirectionLiveProfileTests.profileUsesServedBodyAndNotificationValues()` line 276: `rows["birthYear"]?.value` is
   "Not set" while `flagOffBody.birthYear.map(String.init)` is `nil`. The test compares different representations of
   "unset": seed a birth year in the rig so the value comparison is real, and compare the unset case against the
   flag-off app's displayed text, not `nil`.
4. `DirectionLiveProfileResourceTests.moreRowsExposeTheirControlsAndLiveValues()` line 273 expects
   `AppInfo.marketingVersion` ("1.0.0"); the row now shows the display version ("1.0"). Update the test to the display
   helper.
5. `DirectionLiveProfileHostedTests.privacyWithdrawalStopsQueuedUploadsAndSurvivesSignOutAndBackIn()` line 124:
   timeout "Direction withdrawal is recorded and the gate is checked (200 polls in 5.7 s)". Withdrawal now sits in the
   consent dialog (D2). Check the test drives the new path (row → dialog → Withdraw consent → the existing confirm)
   and that the code path still calls `OnboardingCoordinator.withdrawConsent`. If the dialog's button can't be reached
   from a hosted test, expose the same action through an accessibility custom action on the row (VoiceOver needs it
   anyway) and drive that.
6. `DirectionLiveProfileHostedTests.failedDeletionKeepsTheAccountAndShowsTheExistingFailure()` line 190: timeout "The
   failure is visible on the privacy page". Make sure the account error still renders on the live Privacy page after
   D2's rework (D2 may have dropped `profileError(live.accountError…)` there).

Also keep this: a failed notification PATCH now shows the server value plus the error and Retry (D2's choice). Confirm
Retry re-sends the user's failed answer (class 6: the answer isn't lost), and name that test.

Gate: `make lint` (as far as your sandbox allows), `make style`, your typecheck. Finish within 12 minutes; report per
item what was wrong.
