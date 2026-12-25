# Direction training · 24 December 2026

Branch `feat/direction-training` on `feat/direction-today-details` (#285)

## Done

Compared simulator captures with both training prototypes, including weekly gaps, filters, movement guide, timer, pause and review. Local lint passed. 541 tests in 33 suites passed, then 96 in nine overlapping suites after the source audit fixes. Ten UI cases passed on the first run. The AX5 case passed after moving custom exercise creation below the scrolling list for accessibility sizes.

PR #286 follow-up corrected all five failed source checks in the app. The training clock has a native preview, the week sheet uses the Direction presentation root, and the companion renderer remains entirely Debug-only. The release host stays separate. All 78 tests in eight focused suites passed on the iPhone 18 Pro Max simulator. Reviewed the training overview and recording captures. Both lint and style passed, including a separate explicit SwiftFormat pass on all 55 changed Swift files and comparison of the 173 exercises with the platform seed.

## Open

No inferred pulse or GPS samples, invented targets, new strength pause semantics or unconfirmed XP. Manual checks include gestures, motion interruption and data reconciliation. See [acceptance matrix](../work/2026-12-24-direction-training/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

Real HealthKit, GPS, locked screen, energy and exports require device checks. Owner handles device acceptance and merge.
