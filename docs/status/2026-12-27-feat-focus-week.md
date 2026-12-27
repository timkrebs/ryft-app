# Weekly focus and companion collection
Branch feat/focus-week

## Done
- Based on the Today timeline (#306, 295b172a). Both offline prototypes opened via START.html. Tried the task, rest, unlock, selection and character controls.
- A and B use isolated fixtures. Debug launch arguments `-demoMode YES -WeekStudio -WeekScene 1` through 8 cover the walkthrough. Use scene 0 with `-WeekManual` for direct access and `-WeekNeutral` for no figure. Same date strip as Today. The store can simulate a delayed reply, no connection or a conflict and resume with the same in-memory fixture.
- C, E and F use separate examples. Scenes 9–13 show the collection. All 25 PNGs match the source images. Progress uses both interval bounds. The task cannot grant account XP. No new data collection or platform changes.
- iPhone 17e simulator, iOS 27.3, Xcode 27.2. Full plan subset passed with 80 Swift tests across 11 suites and 2 UI cases (German reflection and English manual choice). See [acceptance matrix](../work/2026-12-27-weekly-focus/Abnahme.csv). Compared the simulator against the reference layouts, Direction Today 116:494 and shared components. Corrected selected date, daily states and profile text placement.

## Open
- Debug walkthrough only. Does not replace the live review or write to the account. No scheduled tasks in TestFlight. The example uses its own clock and task details, without a live training history. Recheck simultaneous activity details, active session priority, restoration after process death and score-independent access at integration.
- Check every combination of card, character and type size, VoiceOver, Reduce Motion, offline transition, account replacement and HealthKit on the signed build. No new analytics. Proposed opt-in milestones are confirmed selection, first action, reflection and next decision, without dimensions.
- Beta baseline 5f6a1d55 passed GitHub iOS and security. Local full plan: 9128 Swift tests with one failing legacy keyboard test (30 pt after dismissal in both variants), 12 XCTest cases passed. Of 225 UI cases, 182 passed initially, 34 skipped and 9 failed. All failing Direction cases passed on repeat. Four legacy Debug cases still failed on iPhone 17 (manual activity time validation, habit deletion, morning check-in, deleting a set). Retain as regression work. The baseline predates the timeline.

## Blocked on Apple, Supabase or the owner
- Platform W1–W3, C1–C3, rollout, rules approval and account fixtures. See docs/API_REQUESTS.md. No signed release or device acceptance claimed.

## Integrated checks
- After #306, the tested tree was identical to the pre-integration tree. Release simulator build and lint passed. 9,147 Swift tests in 932 suites passed with eight known issues, plus 12 XCTest cases. Full UI on iPhone 17e had 190 passes, 34 skips and three failed legacy Debug tests (habit deletion, morning check-in, deleting a set). These three failed on 5f6a1d55 before the timeline as well. Both new UI paths passed.
- A later CI repeat hit a race between the timeline's initial empty day read and the manual test insertion of a measured night. In 20 repetitions three timed out. A local probe showed the measured score was replaced by the empty fixture. The test now joins the initial read and verifies the day before simulating a later sync. The original 87% assertion and timeout are unchanged. Twenty consecutive local repetitions passed. No change to production persistence or ordering.
