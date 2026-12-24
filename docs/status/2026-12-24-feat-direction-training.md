# Direction training · 24 December 2026

Branch `feat/direction-training` on `feat/direction-today-details` (#285)

## Done

Compared simulator captures with both training prototypes, including weekly gaps, filters, movement guide, timer, pause and review. Local lint passed. 541 tests in 33 suites passed, then 96 in nine overlapping suites after the source audit fixes. Ten UI cases passed on the first run. The AX5 case passed after moving custom exercise creation below the scrolling list for accessibility sizes.

## Open

No inferred pulse or GPS samples, invented targets, new strength pause semantics or unconfirmed XP. Manual checks include gestures, motion interruption and data reconciliation. See [acceptance matrix](../work/2026-12-24-direction-training/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

Real HealthKit, GPS, locked screen, energy and exports require device checks. Owner handles device acceptance and merge.
