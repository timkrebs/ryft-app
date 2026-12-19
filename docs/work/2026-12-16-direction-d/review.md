# Package D · lead review log

Each Codex task's diff is verified by the lead: gate lines, captures against frames, and the review classes.

## D1 · Profile root, More, resources
code-reviewer (read-only, on the near-final diff) found nothing blocking. These go back to Codex as D1b:
1. Legal: the live page still shows Figma's "Placeholder" paragraph, which falsely says the page loads the full legal
   text. Draw it only in the Debug prototype. Paragraphs 1–3 are Figma's summaries; the owner decides whether they ship.
2. Apple Health "Connected" uses `canWriteWorkouts`, which is the write permission. Use: asked + a HealthKit source with
   data; otherwise `healthStatusText`.
3. "Share sync log" copies silently. Show "Copied" (the existing `copied` state). The label is the frame's; keep it.
4. A refused workout-write permission flips the switch back silently. Show the existing `HealthWriteAccessHint`
   (exception 2).
5. The Profile root shows only the loading page while `/v1/me` fails, so Log out, withdraw and delete can't be reached
   (class 7). After the first failure, show the root with "—".
6. ReportProblemView: base the title on `model.category`, not on `initialCategory`.
7. Request ID: add a Copy context menu with the full ID.

security-privacy-reviewer found nothing blocking. Rescore now goes through `withBoundAccount`, the `UserDefaults`
subclass is replaced by a seam, and the device ID shows with "…". All of these went into D1b.

**Lead verification.** `make lint` passes. The strict build passes: `** TEST BUILD SUCCEEDED **`. The tests run serially
because the parallel runner hides the messages; 188 tests in 10 suites:
- First run: two failures from `MisuseRecorder` ("Repository.seed while read-model writes are pending"), both in the
  test harness. The lead fixed them by seeding through the read path in one test and with `await settled()` in
  `switchToB`.
- Rerun: green.

Captures (EN) are in `shots/`. Against the frames, 134:1268 and 134:1384 match except for three items:
- the sync caption's colour (D2);
- "1.0.0" against "1.0" (D2);
- Plus's "Coming soon" (the owner's rule).

Separate ticket (flag-off, pre-existing): a workout-write permission answer for account A that arrives after a switch
to B is saved under B (`WorkoutHealthExport.shared` reads `AccountScope.current` at write time). The fix is a
`canWrite` parameter. Reported, not fixed here.

## D2 · live pages 1:1
Codex applied the lead's decisions page by page; the exceptions and the removed controls are listed in the Codex report
quoted in the final report. Class 2 (shared models, so it fixes the flag-off app too): a late PATCH reply no longer
overwrites a newer GET, for both body and notifications (`userFetchRevision`), tested in both orders.

The lead's serial run found 6 failures, which went back to Codex as D2b:
- the string-table rule (`Text(verbatim:)`);
- a live view storing state;
- two test expectations;
- the withdrawal test, after withdrawal moved into the consent dialog;
- the deletion error missing on Privacy.

D2 changed one flag-off behaviour: a failed notification PATCH shows the server value with the error and Retry, where
it used to show the failed answer.

## D3 · RYFT Age
- Codex's runner was cut at 20 min. The job kept editing for a few more minutes, and its report was lost.
- The lead's build passed. The Age suites passed: 105 tests.
- The broader run found 16 Profile hosted tests timing out. The cause was D3's `DirectionLiveAge`, which set
  `directionProfileEntry = .top` on every render and so overrode the entry from outside. The lead fixed it with
  `.transformEnvironment`, and only for the birth-year jump.
- What remains (`Text(verbatim:)`, live-view state, and the German VoiceOver action name) went to Codex as D3b.
- code-reviewer found a **blocker**: `namesRyftAge` is an exact match on `2026-12-01`, so the next policy would silently
  hide Age for everyone. It also found should-fixes on the bare-404 row test, a coded 404 in the export, and the
  `Retry-After` reload, plus nits. All of these went to Codex as D3c.

### D3c and the reviews after it
- D3c fixed the blocker: Age now accepts every policy version from `2026-12-01` on. It also:
  - added the bare-404 row test;
  - keeps the request ID on a coded 404, and the export reports `not_served` for any 404;
  - logs Age errors with the route redacted again;
  - reloads after `Retry-After`;
  - shows the collecting card for a top-level `not_enough_data`;
  - stops recording an account-wide refusal for an Age 403;
  - pins the demo API before the call.
- security-privacy-reviewer: no Art. 9 leak, nothing of Age in logs, analytics or Sentry, and demo never reaches the
  platform.
- The lead's run then found two failures, which went to Codex as D3d:
  - the config re-read after an Age 403 was dropped;
  - four `Text(verbatim:)` and one table-less `Text`.

### D2c and D2d
code-reviewer checked the D2c fixes:
- the reply-order fix (1) is correct;
- the rollout readouts, the alarm opt-out row and the dial cancel are fixed.

It also found a regression: `noteNotificationsSaved` bumped `userChanges` and so dropped other in-flight user writes.
D2d fixed it, added the missing dial-cancel test, and coalesces the VoiceOver dial saves (300 ms on the injected clock).

## D4 · What's new
- The sheet's input and the Profile page share `DirectionReleaseNotes`.
- `Settings` stores the last seen build, at install scope.
- Continue, Close and the backdrop dismiss the sheet, with Reduce Motion handled.
- The sheet is **not mounted**: `showsWhatsNew` stays `false`. The two lines for the head architect are in the report.

## D5 · Fuel and Plus
- **Fuel `116:1024`/`148:1864`:**
  - every value is "—", which VoiceOver reads as "Not available";
  - meal rows and tiles are disabled;
  - "Coming soon" sits below the tiles and in the tab bar;
  - no nutrition call (tested with the flag off and unknown).
- **Plus `134:1505`:**
  - the banner opens the cover;
  - Continue is disabled with the tag below it, and Restore is disabled;
  - Yearly/Monthly toggles locally;
  - Terms and Privacy Policy open the legal destinations;
  - no StoreKit, `PlusStore` or `/v1/me/plus`.
- **Lead fix:** the prototype-only Nutrition detail views didn't compile once Fuel's values became optional (Codex's
  swiftc check skipped them). They now show "—".
- **The gate run** (29 classes, serial): 372 Swift tests and the XCTest classes. There was one failure: Fuel in the
  busy scenario showed the app-wide request ID.
- **code-reviewer:** nothing blocking. The should-fix is that a deep link to the already-selected tab can leave the user
  on Fuel. Nits: Daily balance stays tappable, and the Plus test asserts too early.
- Both the failure and the review findings went to Codex as D5b. Capture tests for Age, Fuel, Plus and the sheet went to
  Codex as D6.

## Merge of `main` with packages R and T (2026-12-17)
The head architect decided two product questions: Help keeps D's form, and Goal keeps R's "Skip for now". The 13
conflicted files:

| File | Resolution |
|---|---|
| `DirectionProfileResourcePages` | Decided: D's Help page. Problem and feature open the form, support opens a mail, the sync log is copied. |
| `DirectionLiveProfile` | D's input. T's mail action and share-sheet closure are gone with the rows that used them. |
| `DirectionProfileLivePages` | D's page switch, which already routes Help. T's two unused closures are removed. |
| `DirectionLiveProfileSettings` | Decided: R's goal details, body-composition fallback and "Skip for now", in D's Goal page. |
| `DirectionLiveRoot` | Both: D's Fuel, Coming soon and What's new, T's welcome card. T's sync-log share sheet is removed. |
| `DirectionAppShell` | Both: D's Fuel page, and R and T's metric selection and visibility for the other tabs. |
| `DirectionDetailFormat` | D's `text(_:locale:)`, which looks the key up in the given language. T's comparison key is now a `String`. |
| `AppState`, `Repository` | Both: a goal-detail answer is merged field by field (R); any other answer that overlaps a newer GET is read back (D). |
| `DirectionLiveHostedTests` | Both rig parameters, `nutritionDiary` and `welcomeOpen`. |
| `DirectionLiveProfileHostedTests` | T's mail test now checks the decided behaviour: the form opens, and only Contact support opens a mail. |
| `DirectionLiveSourceTests` | The union of the allowed view state, without `showsSyncLog`. |
| `DirectionStringTableTests` | 736 keys in the merged catalog. |

**Codex review of the merge (`--base 65c7a1dd`).** One blocker, three should-fixes and two nits.
- Fixed, the blocker: a PATCH answer from a server without the body fields didn't clear that capability when the account
  had changed or the read after it failed.
- Fixed, a safeguard of `main` the merge had dropped: a GET stored between the tap on the learning switch and its PATCH
  put the old setting back while the save said it worked.
- Open, should-fix: a goal save clears the "ask again" mark that an earlier, unconfirmed body save left, so the next
  refresh can be skipped for up to an hour.
- Open, should-fix: on Fuel with Nutrition hidden, the selected tab stays Today, so the coach's brief can load there.
- Open, nits: the Help test runs in English only, and no test shows What's new and the welcome card together.

**Found by the gate, from D itself:** when a body save got no answer within 25 s, its late answer was dropped until the
next refresh, because the read after it ran in the cancelled request. It now runs in a task of its own. The test's mock
platform now holds the change it confirms.

## Merge of `main` with package C (2026-12-18)
`origin/main` `d8620e79` (C, #252) into `635c4600`; merge commit `3ee8dad0`. The two decided pages stay as decided:
Help keeps D's form and the copied sync log, and Goal keeps "Skip for now". The 12 conflicted files:

| File | Resolution |
|---|---|
| `DirectionAppShell` | Both: C's entry overlay and hit-testing, and D's read-status environment and animated Profile close. |
| `DirectionDetailFormat` | D's `text(_:locale:)`. C's muscle rows now carry their catalog keys as `String`. |
| `DirectionProfileDataPages` | C's source row, with last seen, samples and icon. |
| `DirectionLiveDevices` | C's `icon(for:)`. `streamTitle` is gone, as D had removed its only use. |
| `DirectionLiveProfileSettings` | C's `training(_:openHealth:export:)`. `numerals` is gone, as D removed it. |
| `DirectionLiveProfile` | D's input with C's training, developer flags and journal settings. |
| `DirectionProfileLivePages` | D's page switch with C's Training page; Journal and App icon stay unwired notices. |
| `DirectionLiveRoot` | Both: C's train reads, loading, entry pages and check-in history; D's workout export, Coming soon set (RYFT Age by availability) and What's new. |
| `TrainCoordinator` (`WorkoutHealthExport`) | Both: C's `ifCurrent` and choice-revision checks, and D's `canWriteChoice` binding with `guard set`. |
| `DirectionLiveHostedTests` | D's What's new test, C's start-sheet test, and the `nutritionDiary` and `isolatedTrain` rig parameters. |
| `DirectionLiveSourceTests` | The union of the allowed view state, with `workoutExport` and `fuelNavigationRevision`. |
| `DirectionStringTableTests` | 917 keys in the merged catalog. |

**The two should-fixes left open by the first review, now fixed (uncommitted, device first):**
- A goal answer merged into the cached user no longer clears the "ask again" mark. A pending refresh still asks at once.
  Test: `aGoalSaveDoesNotDelayAPendingProfileRefresh`, red on `635c4600`.
- Fuel without its own app tab keeps `selectedTab == .today` underneath. The coach brief, What's new and the push
  prompt now follow what is shown. Test: `theCoachBriefDoesNotLoadWhileFuelIsOpen`, red on `635c4600`: 2 brief reads
  against 1.

**Gate:** strict build, `make lint`, `make style`, and 1,404 tests in 110 suites, in seven chunks.

**Codex, second review (`--base 635c4600`): changes requested.** One should-fix, which this merge introduced: C's
Training switch (on `WorkoutHealthExport.shared`) and D's Apple Health switch wrote the same preference through two
exporters, and neither's revision saw the other's edit. Fixed: Training now goes through the root's
`DirectionLiveWorkoutExport`, and keeps C's hint for access removed in iOS. Test:
`aLateWorkoutPermissionOnOneSwitchKeepsANewerOffOnTheOther`, red with Training on its own exporter. Codex found that
both earlier fixes address their findings and that no conflict resolution lost behaviour. Residuals: `.shared` across an
account switch (package H), the English-only Help test, and What's new with the welcome card untested together.

## PR #255 · the first adversarial review and its fix (2026-12-19)
First review (on `8955e859`): two blockers, five should-fixes. Fixed by sync-engineer (1–3) and ios-developer (4–7), each
with a test that is red on `8955e859`:
1. A body save whose read-back shows another value says it wasn't saved and shows RYFT's value
   (`aBodySaveWhoseReadBackShowsAnotherValueSaysItWasNotSaved`, `aWeightTheReadBackDoesNotHoldIsNotSaved`).
2. A dropped notification read-back keeps the confirmed switch and asks again (`aDroppedNotificationReadBackKeepsTheConfirmedSwitch`).
3. RYFT Age with nothing cached retries on the outbox schedule (30 s, 2 min, 10 min, never before Retry-After), then waits
   for Try again (`anEmptyFailedCardRetriesOnTheBackoffThenWaitsForTryAgain`).
4. With `sleepPlanner` off, saved reminders can be turned off, nothing on; the planner runs when the flag flips
   (`plannerOffStillTurnsOffASavedReminderAndAlarmButNothingOn`).
5. The body consent sheet waits for the policy version, shows a failed load with Try again
   (`bodyConsentWaitsForThePolicyVersionAndTryAgainLoadsIt`).
6. Profile's bedtime is the planner's (`bedtimeIsThePlannersGoalBedtimeAndEditsKeepItsInterval`); the live RYFT Age row
   opens its explanation (`ryftAgeScoreRowOpensItsExplanationOnlyWhenLive`).
7. V10: Report a problem and Request a feature open a light Direction form on the existing report model
   (`reportAProblemIsTheLightDirectionFormAndSends`); `ReportProblemView` is back to main's.
8. V11 (pull to refresh on More shifts content, de): not reproducible in hosted frames; residual, re-check on the iPhone.

Second review (fix only, `--base 8955e859`): 1, 2, 4, 5 and 7 fixed; 3 and 6 still open (an uncached 503 retried at once;
the bedtime wrong across clock changes); two defects from the fix (Try again lost in the last hold; deferred syncs reset
the retry budget). All four fixed under the stop rule (`tryAgainDuringTheLastHoldAsksOnceWhenItEnds`,
`syncsDuringTheHoldsDoNotStartTheRetriesOver`, `bedtimeFollowsThePlannerAcrossClockChanges`). No further review.
Residual: the RYFT Age explanation sheet still has the old look.

## Device test 1 (bundle 20, 19 Dec): the weight doesn't survive a relaunch

Cause: `ConsentState.profileBodyVersions` listed only 2026-11-28 and 2026-12-01. The policy in force is 2026-12-17 (API.md
D440), and it names sex and weight (D433; the platform's `profileBodyPolicyVersions` also lists 2026-12-08). The app
treated the owner's consent as one that can't cover them (`consentCurrentWithoutBodyDetails`), so it kept the weight in
memory (`BodySettingsEditor.holdBodyDetails` → `keepBodyDetails`) and returned "saved". Direction's editor closed without
a note. `origin/main` has the same list and path. Fix 1 (read-back) was not involved.
Fix: the list mirrors the contract. The sex and weight editors stay open with the editor's message while their value
waits on the phone (`aChangedWeightSurvivesARelaunchUnderTheCurrentPolicy`, red on 4c39ca49;
`sexAndWeightStayOnDeviceWithoutNamedConsent`).
Review (fix only, `--base 4c39ca49`): no consent bypass. Fixed: the same held weight saved again closed silently; a hold on
one field made the other field's save say "kept". Residual: Cancel after a `403 consent_required` hold leaves the value
pending, and it is sent after a later agreement, as #170 promised and the editor's message says.
