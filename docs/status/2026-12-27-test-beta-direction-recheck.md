# Beta UI regression checks

Branch `test/beta-direction-recheck` from `3fd02c7c`

## Done

- Reviewed seven failures in the extended simulator run on iPhone 17e, iOS 27.3. All seven passed in a targeted rerun. No production code, entitlements, demo data or scoring changed.
- Direction Today measures the tile after closing Welcome. Its three-point return tolerance and linked-detail gestures stay in place.
- The other six cases run through the debug legacy harness. Tap the enabled Send button in its centre at both sizes, confirm deletion after the journal swipe, run the set swipe in list layout and verify the reminder time disappears before termination. The reminder initially failed once and passed on retry even before the additional check.
- The mock for a missing night explicitly sets D434. TodayPresentation gives that reason precedence. Assert the missing-night message after saving and retain the history and deletion checks. CheckinWakeDayTests separately cover days eligible for an estimate.
- Lint with the platform seed passed, including 173 exercises.

## Open

- Extended UI suite on this branch and PR checks. Simulator coverage is separate from signed acceptance on the device checklist.

## Blocked on Apple, Supabase or the owner

- Signed account, real notification permissions and physical device checks.
