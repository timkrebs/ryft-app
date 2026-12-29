## 2026-12-29 · B3 treadmill distance and timer details

Branch `feat/treadmill-distance`

### Done

- Merged #334 as `a8eec192`, then integrated main into #340 and verified the original B2 patch was unchanged. All 343 focused tests and GitHub checks passed on the updated PR. Merged #340 as `40046305`.
- For a new indoor run, allow an optional treadmill reading during finish review and keep it through save retries. Calculate pace from active time. Show active, paused and total time in detail and editing. Keep GPS, adopted, merged and legacy measurements read-only.
- Persist an optional marker on the local timer to distinguish typed and measured distance. A correction uses the original revision, can remove distance, and preserves exact metres on an unchanged edit. Export includes local provenance. Keep the whole workout with a treadmill reading off the upload path pending the contract. No changes to wire types, permissions or flags.
- Passed 419 tests in 44 iOS simulator suites and project lint. Covered 30 minutes active, 3 paused and 5 km giving 6:00/km, time only, kilometres and miles, invalid input, retry, relaunch, editing, export, schema upgrade and queue isolation. Reviewed English and German hosted SwiftUI captures at 393 × 852 against Direction tokens and components. No treadmill frame was indexed.

### Open

- The [activity contract request](../API_REQUESTS.md#activity-summaries-open-2026-12-28) is open. Verify provenance and edit semantics before enabling sync. The live client still does not publish activities.
- [Device and platform acceptance](../work/2026-12-28-training-delivery/Abnahme.md) remains open. Used synthetic data in the simulator. No real treadmill, HealthKit, GPS field test, TestFlight, staging or second device in this PR. No rollout change.

### Blocked on Apple, Supabase or the owner

- None for the local implementation. Platform P1 and device acceptance are prerequisites for rollout.
