# Public beta readiness · 19 January 2027

Branch `fix/beta19-reliability`

## Done

- Fixed lost immediate retries in the workout start sheet. Repeated taps retain the original session. Dismissal cancels work.
- Excluded carried pulse from new observations, deltas and recovery drivers. Show the previous-day label and the number of days in partial comparisons. Use the displayed score revision for drivers and diary active energy.
- Added consent-bound offline diary reads in Direction. At most seven complete day snapshots contain meals and nutrient totals. Cached entries show the save time and cannot be edited. A new read follows reconnection. Account, policy, zone, withdrawal, wipe and writes invalidate or isolate saved data.
- Fixed the UI test for the weekly load link by bringing it fully above the tab bar and active workout control. No app navigation change was required.
- Local Debug on iOS 27.3 before syncing profile #289, based on 97420664. On iPhone 18 Pro, 1,400 reported tests in 132 suites including eight skipped optional captures. All seven diary cache tests passed. On iPhone 17e, six repeat decisions and one consecutive retry case each passed five iterations. Four UI paths passed (weekly load and both returns, HRV return, sleep and workout repeat). Weekly load also passed on 18 Pro Max. Inspected simulator captures of the diary, focus in both locales at two text sizes, recovery and load navigation. Lint passed including the 173 exercises.

- After merging main at 72c81376, lint passed again and 202 tests in 15 selected suites passed on iPhone 18 Pro including two skipped optional captures. The generated Direction catalog has 1,728 keys.

## Open

- [Candidate checks and device matrix](../work/2026-12-25-beta19-reliability/README.md). These targeted simulator tests use fixtures. Reopening an environment over the same store is not a signed cold launch. No production flag changes.
- SwiftUI emitted navigation updates within a frame in the wider hosted suite. No repeat-request warning in the isolated retry run. Xcode reported a simctl diagnostic collection issue after test results. The wipe suite deliberately provokes storage errors.

## Blocked on Apple, Supabase or the owner

- Signed TestFlight installation and upgrade, real permissions, data comparison, network loss and reconnection, background behaviour, distribution and invitation approval remain device and owner checks.
