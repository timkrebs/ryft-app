# Resting heart rate with partial offline history

Branch `fix/verified-resting-pulse` from `5f266ff3`

## Done

- Reproduced the P0 “Werte und Quellen” risk with a synthetic partial cache. Two tests recorded seven failed assertions before the fix. Trend points have no carry flag and could inflate the number of measured days, alter the mean and fill a missing current pulse. A conflicting recovery driver could show a different value or the wrong unit.
- Health, My Focus and Recovery use the dated daily score for the weekly series. A carried value remains labelled for display only. Two equal measurements count separately when confirmed. Recovery requires the matching rounded value in bpm. Verified against the existing API contract at `e0adee68` (D339, D437 and trends). No stored data, network requests or scoring changes.
- Xcode 27.2, iOS 27.3 Simulator, Full plan selection. 403 tests across 42 suites and three UI tests passed, including weekly selection, HRV linking, sleep and back navigation. No build warnings. `make lint` passed including 173 exercises. Core Data I/O errors came from the deliberate failed-merge cases. Navigation update diagnostics also occurred in earlier simulator runs.
- Compared the English simulator capture `build/LakeReview/live.png` against frame 116:1295 and the newer 24 December Health acceptance sheet. The lake panorama, four instruments and interactive week follow the newer design. The resting HR tile shows bpm. Layout is unchanged. The cache regression uses synthetic model tests. Xcode Canvas was not exercised.

## Open

- Internal build 20261229.075641 predates this fix. Repeat the source comparison and airplane mode relaunch on hardware with a carried day and a fresh reading after the next distribution.

## Blocked on Apple, Supabase or the owner

- Real HealthKit data and physical device acceptance remain with the owner.
