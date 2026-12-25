# Direction nutrition · 24 December 2026

PR #287 · `feat/direction-nutrition` on `feat/direction-today-details` (#285)

## Done

Reused diary writes, retry and draft reconciliation, scanner consent gates, catalogue lookups and hydration store. WebKit comparison of the two scan paths and simulator previews of the orchard, calendar, balance, camera controls and review. Local lint passed. 482 tests in 37 suites passed, then 65 tests in seven overlapping suites including the motion scan and German review.

PR #287 CI follow-up. Both live Fuel presentations now restore the app’s presentation environment while retaining Direction styling. Account-switch coverage checks the live diary error and retry when the test client lacks a diary transport, and the disabled state when access is off. Both paths check for stale request IDs, unexpected calls and sample data. On iPhone 17e, 27 targeted tests passed across four suites. Both make lint and make style passed, with the exercise check skipped by the worktree and existing style warnings.

PR #287 review follow-up. The live meal review, metadata, errors and quantity editor use Direction controls and System text. Both designs share quantity validation, retained snapshot IDs and the existing diary writes. Fuel now routes pull-to-refresh and the title’s VoiceOver action through the visible account’s diary and water reads. Covered, busy and stale pages cannot claim a read. The unavailable page has no refresh target.

On iPhone 17e, the final run passed 70 tests across ten suites. Compared the hosted meal review and quantity editor against Direction tokens, including accessible type at 320 pt. Added an explicit meal type label after the first capture. Local lint and style passed with the existing warnings and the exercise check skipped as above.

## Open

The simulator uses preview inputs. No region overlays without an API contract. The companion is shown for an illustrated preview only. Review permission changes, account transitions and camera interruption on a device. See [acceptance matrix](../work/2026-12-24-direction-nutrition/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

Camera, actual inventory, consent withdrawal, HealthKit hydration sync and data retention need a device and authorised account. Owner handles device acceptance and merge.
