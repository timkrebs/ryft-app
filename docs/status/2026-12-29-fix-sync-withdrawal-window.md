# HealthKit sync across a withdrawal

Branch `fix/sync-withdrawal-window` from `5cfd5cf0`

## Done

- Reproduced a run carrying on across withdrawal and a new agreement during the policy read. Also reproduced a new anchored HealthKit query starting after withdrawal during the recent upload. The two regression tests failed seven assertions before the fix.
- Capture the account and withdrawal revision before policy revalidation. A superseded run stops before anchor migration or resync reset. Recheck the grant and withdrawal state before the next HealthKit query, including read-ahead, and retain the existing transport checks. An accepted page still advances its anchor. A new run can send the remaining records after consent returns.
- Xcode 27.2, iOS 27.3 Simulator. 652 tests across 69 suites and three UI tests passed. The three-page fixture verified ordered, single delivery across the pause and resume. Checked the first import, offline pause, return through Today, large text in German and English and the review invitation. Lint passed with 173 exercises. No UI, API or platform changes.

## Open

- Validate the next authorized signed build with actual Apple Health permissions, background delivery, offline relaunch and a withdrawal during import. The simulator used synthetic records. An already dispatched request or a query already under way cannot be recalled here. The internal TestFlight upload from 9bafb218 predates this fix.

## Blocked on Apple, Supabase or the owner

- Device and test-account acceptance remains with the owner. No production changes.
