# Direction profile · 24 December 2026

Branch `feat/direction-profile` on `feat/direction-today-details` (#285)

## Done

Implemented profile and settings, protected navigation into sensitive actions, shared quiet hours, goal and discard handling. Simulator iOS 27.3, 224 tests in 18 suites passed, plus German UI including companion selection, search in both lists and AX5 workout navigation. Reviewed screenshots of the hosted pages and the running demo. make lint passed.

PR #289 follow-up moved the preview-only buddy selector into the existing Debug companion directory. The announcement test now expects the profile’s current sleep heading. On iPhone 17 (iOS 27.3), all 92 tests in nine selected suites passed, including the unchanged OrbitGauge fade comparison that failed on CI. Both make lint and make style passed. The exercise cross-check skipped because the worktree has no adjacent platform checkout. SwiftFormat additionally verified all 38 listed Swift files explicitly.

## Open

Simulator uses fixtures. The live weekly summary reports recorded minutes. Active days, companion choice and XP are preview-only pending contracts. Existing profile editors, native system transitions, Plus and consent controls take precedence over illustrative HTML controls. Further checks include detailed motion timing and interactive gesture interruption. See [acceptance matrix](../work/2026-12-24-direction-profile/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

Real account, HealthKit, Apple sign-in, push, alternate icons, privacy flows, tracker providers and companion contracts. Owner handles device acceptance and merge.
