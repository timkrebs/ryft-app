# First Apple Health import in Direction

Branch `feat/first-import` on `feat/sync-wave` (PR #298, 1f7f1def).

## Done

- Added a light SwiftUI studio and isolated replay. The 20-second timeline, example level and example counters are Debug fixtures. The live view never starts a job, writes an anchor or drives progress from elapsed time.
- Bound the optional figure to the new account handoff. A scoped Boolean remembers an unfinished presentation across launches. No choice, health values or XP are stored by the view. A resumed session shows a neutral landscape without a verified companion profile.
- The calendar covers local today through day −89, deduplicated by date. Missing days stay open until backfill completes. Nights use distinct sleep days. Workout and pulse totals show the existing per-stream sent counts, not a sum of recent and historical rows. They are transmission counts, not unique server records in the exact date window.
- Today retains its data and navigation. The detail fades over it. The summary stays available until leaving Today or starting a subsequent regular sync. Existing HealthKit delivery, retries, anchors and upload ordering are unchanged.
- See [all 35 acceptance cases](../work/2026-12-25-first-import/Abnahme.csv). Run the Full plan with TrailImportUITests on iPhone 17e, iOS 27.3. For local PNG export create build/Trail before running. The replay uses the same views and synthetic data, including the interruption.
- Compared the HTML reference at 9 seconds and the native simulator, including the Today round trip. Checked the reference script at normal and reduced motion. TrailImportTests checks 401 times, all six companion selections and three time zones. The SwiftUI studio exposes every phase, with and without a companion.

- Local verification passed with 344 tests across 23 suites, two UI tests, make lint and SwiftFormat. SwiftLint reports five unchanged lines in OnboardingCoordinator. The acceptance matrix records 19 local passes, 15 partial checks and one device-only case.

- The first CI run caught the location of the palette. Moved the identical tokens into Direction/Design and verified 31 tests including DirectionLiteralScanTests locally.

## Open

- Validate the stack against main again after #298. The upstream CI previously reported TestGraphReleaseTests despite local passes.
- Verify all six figures visually. For recovery across launches the profile contract must supply the confirmed companion and stage (docs/API_REQUESTS.md). No fallback account name or level is displayed.
- Validate actual VoiceOver focus, reduced motion and power use on hardware. The simulator replay covers navigation and layout. See the matrix for remaining partial cases.

## Blocked on owner

- On iPhone, exercise fresh setup, skipped source, locked protected data, background delivery, offline retry, relaunch, account change and the next day’s sync. Check anchor continuity with real HealthKit data.

## Review follow-up

- Preserve retry, lock and offline states during the final refresh. Resolve scoring across all 90 local days with newer ledger entries taking priority. 106 tests in six suites passed.
