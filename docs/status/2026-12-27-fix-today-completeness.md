# Today without a daily score

PR #308

## Done
- Review follow-up keeps the weight editor mounted during a save and gates hydration by the diary calendar day. Regression run passed 96 tests and the simulator journey.
- Checked TestFlight 1.1.0 (20261227.064547) against main 1726a72a. The installed build includes the panorama and week but previously hid them on the connected empty path. A separate manual activity switch also hid the entire week.
- Kept the sync, check-in and error states. The week reuses the Train browser and the existing rules for manual entries. Quick actions use the existing journal, Fuel and Profile routes.
- Added links to Train, Health and Fuel. Steps use the Train reference. Body readings exclude a carried resting pulse. The diary supplies complete saved subtotals with their timestamp, subject to account, policy and day checks. Hydration uses its own store.

- iPhone 17e simulator, iOS 27.3. Compared the German demo, weekly sheet, readings and isolated no-score view with the Today timeline reference. The UI test selected Monday and opened Health. Focused runs passed 42 and 217 tests respectively (overlapping suites), plus one UI test. Lint and style completed with existing style warnings. The sibling platform exercise check was skipped in this worktree. Xcode could not collect additional simctl diagnostics after the successful UI run.

## Open
- Compare a real account after sync and on an offline cold launch. Confirm HealthKit and weight permissions on hardware. No production settings or platform files changed.

## Blocked on Apple, Supabase or the owner
- The installed TestFlight app needs an unlocked iPhone for direct visual verification. A new archive is required to test the changes in TestFlight.
- Dated plan occurrences, a weekly target and companion progression remain covered by docs/API_REQUESTS.md. No example rewards, nutrition targets or coach suggestions in live accounts.
