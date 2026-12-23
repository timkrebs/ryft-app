## 2026-12-23 · Direction activity recording, Garmin and navigation

Branch `feat/direction-activity-garmin`

### Done

- Train offers activity logging, history by date and links to available activity, workout and session details. Today and Train share the Training Load read. Reconnecting refreshes the detail while it remains open.
- Profile gives Data, help & legal a visible entry and a return path through that page. Devices & sync includes [Garmin connection management](2026-12-22-feat-garmin-direct-profile.md).
- Health links to RYFT Age when available. Sleep and Training Load put additional measurements behind expandable sections. Sync status respects confirmed completion and keeps offline, error and pending-score messages visible.
- Pilates uses an indoor timer without GPS or distance and maps to Pilates in Apple Health. Road cycling searches use the existing outdoor Cycling sport.
- Real recording requires the `activities.recording` flag, the current account and valid consent. Only a finished real recording can save a summary to the account’s local activity store. GPS uses When In Use permission in the foreground. The live trace stays in memory and is discarded when the recording closes.
- In Debug, `-RyftDirection 1 -RyftRecordingPreview 1` uses an isolated temporary store without an uploader. Closing the preview drops its results.
- The owner approved the installed iPhone package and confirmed Garmin Connect worked. The simulator run had 799 passes and 7 optional capture skips. All 87 tests in the focused retest passed.

### Open

- This build has no location background mode. Continuous GPS recording while the phone is locked or another app is active is unsupported.
- The platform has not published `/v1/activities`. Local summary saving does not establish server delivery. The Garmin connection test did not verify ingestion.

### Blocked on Apple, Supabase or the owner

- None for publication of the approved package.

## 2026-12-23 · #275 merged into activity recording, Garmin and navigation

PR #276 · branch `feat/direction-activity-garmin`

### Done

- Merged `feat/direction-motion-a` at `fe6eb564` with a merge commit: #275 after its own merge with `main` at `2f776879` (#271, #272 HIG-A, #273 and the #274 squash). The base was `a4890d8e`. Thirteen files conflicted, all between this branch and HIG-A.
- Train keeps this branch's rows: an activity, a session and a workout each open their own page, and a workout's effort is rated on its page. HIG-A had made each workout row open Direction's effort editor instead and had taken the old pages out of Train (its review, B2). That editor now opens from Today, for the day's latest workout, and from a row only in a list without the live activity section (the sample screens). The row arrow has HIG-A's colour.
- Train's numbers are #275's: the score bridge for the window being refreshed is kept per account and ends when a read is cancelled, and steps come from the shown score only.
- Training Load and Sleep have this branch's expandable sections inside HIG-A's pages: Back instead of the calendar control, no More button, no Stages card for a night without stages.
- Rows that would only say "Coming soon" are hidden, as HIG-A did under D13: Health's trends tile (the Age card leads Health when Age is available), Nutrition score and RYFT Age under How RYFT scores, and Garmin under Devices & sync. Garmin's rows still read once with the rollout off, without a row of their own, so a connection the account holds appears with Refresh and Disconnect.
- The gate's old-look inventory lists the three pages Train's rows open (`docs/work/2026-12-17-direction-u1/old-look.md`, under N12 and N13). The inventory test failed on this branch for them before the merge too; the branch had not run the full Unit plan.
- Both catalogs were compared key by key against the base and both sides: 1,066 keys in the Direction catalog (16 guide keys, no `live_partial_day`), 3,451 in the app catalog.

### Verification

- Simulator only: the dedicated `RYFT PR275-276` on iOS 27.2 with the shared derived data. Nothing was installed on the phone.
- `make lint` and `make style` passed. The strict build for testing had no warnings in our code.
- The Unit plan ran once in full, serially, on the merge before the last fixes: 8,569 tests. It failed in the fourteen hosted layout tests of the old Nocturne path with the seventeen issues recorded for #275 (the same ten suites), and in the inventory test above. `PlusStoreTests` passed.
- After the fixes, 520 tests in 32 suites passed: Train, Today's Training Load, detail navigation, the string table, Garmin's direct connection, the Profile suites and the offline outbox, the live hosted suite, HIG-A, Age, the disclosures, Coming soon, recording and the activity store, the sync line, catch-up and refresh, the source scans and the old-look inventory.
- A read-only code review of the merge found no lost change. Its findings are fixed here: a Garmin row that appeared and vanished with every read while the rollout is off, two rewritten tests that proved less than before, and notes that no longer matched.
- The opt-in Train capture passed in English and German. Its captures show this branch's Today list with History, and HIG-A's Back on Training Load.
- The Effort frame (133-1415) is captured again, from Today's effort entry, in English and German (`testEffortEnglish`, `testEffortGerman`): the editor opens for the day's latest workout with its scale and Save. `testTrainWorkoutOpensItsOwnPage` taps a run's row in Train and in History on an earlier day, checks that the page is that run's by name and start time, and reaches the run's effort rating from it. The three are opt-in like the other captures, skip without the opt-in, and passed on the simulator.
- The two earlier tries at the Effort capture failed in the test, not in the app. The copy of Today that the tab bar's glass draws keeps the effort entry as a button under the same identifier, 62 pt lower and first in the tree, and the test tapped where the copy is.
- The two baseline result bundles could not be opened in the merge session (`xcresulttool` is not permitted there), so its comparison was against the failures listed in #275's status. The root architect compared the bundles afterwards: the same fourteen test identifiers fail on both baselines and in this full run.

### Open

- For the owner to confirm: in the live Train tab a workout row opens the workout's page, not Direction's effort editor. This follows the brief for this merge and the package approved on the phone. It sets aside HIG-A's B2 for these three pages, which are old-look screens inside Direction until N12 and N13 are built. HIG-A's route from a row to the editor is still in the code and has no live rows to serve; it goes or returns with that decision.
- Not seen on the phone since the merge: Train's rows with the muted arrow, Devices & sync without a Garmin row while the rollout is off, Health without the trends tile, Back on Training Load with the expandable sections.
- With the rollout off and no answer yet, a read that fails or can't run offline shows Garmin as "Not available" (with Try again when online), as this branch built it, so a held connection stays reachable. `main` shows no Garmin row there.
- With My Day on, a run that RYFT recorded and a tracker also measured is one activity row in Train. It opens the activity's page, and the effort rating is one step further, on the workout's page behind "Heart rate and zones". Seen in the demo app; a workout only the tracker recorded opens its page directly.
- The copy of a tab's page for the tab bar's glass is in the accessibility tree and keeps some rows as buttons (on Today: the welcome card, its Close, My Focus and Workout effort). Seen in the UI test's element tree, not checked with VoiceOver. On `main` the effort entry is a button whether or not it is drawn for the copy, as here.
- `testTrainWorkoutOpensItsOwnPage` opens today's run only after it has ended in the demo (07:32); before that it checks the earlier day in History alone.
- The Manage row under Garmin draws its arrow in the colour HIG-A now keeps for disabled marks.
- The simulator's data directory disappeared once during the runs, cause unknown. It was erased and used again.

### Blocked on Apple, Supabase or the owner

- None.

## 2026-12-23 · Direction details for Train and History

PR #276 · branch `feat/direction-activity-garmin`

### Done

- Replaced all three legacy destinations from Train and History. The activity opens its merged workout, the workout opens its linked session when enabled, and a session opens exercise history in Direction. This supersedes the earlier N12/N13 visual exception. The original detail models still own their reads and writes.
- Added layout and data checks and marked the old constructors as forbidden in the Direction route inventory. The workout scale commits a drag on release. The hosted test updated two separate ratings and verified each persisted against the selected workout.
- On the iPhone 18 Pro simulator (iOS 27.3), 106 tests in 13 suites passed. The opt-in UI test followed a run from Train and an earlier one from History to the rating and back. Compared light captures of all three pages with Direction typography, cards and spacing, including larger text. The local frame index omits the detail frames. Compared the simulator captures with I10–I18 on the live RYFT · Direction · UX Studio 23.12 page (325:4614). Updated the metric grid, heart-rate curve and zones, source row, records, set layout and loading and error states. The app keeps additional recorded values such as TRIMP and only shows linked effort when available. Run and walk pace uses elapsed time and distance. Project lint passed and the separate platform snapshot check matched 173 exercises.

- The linked session reads the rating editor's current value, including clears and disabled ratings. Records show their kind so estimated lifts are explicit. Restored swipe-back on pushed details and hid the decorative chart fill from VoiceOver. The follow-up on iPhone 17e passed 107 tests across 13 suites, including rating changes and clears. The German detail layout rerun also passed.

### Open

- Simulator verification used mock data. The detail pages retain the existing actions. The repeat-workout shortcut in the studio is outside this change. VoiceOver gestures and a physical device pass remain unverified. The Xcode canvas could not be inspected directly.

### Blocked on Apple, Supabase or the owner

- The owner handles the squash merge. No rollout or capability changed.
