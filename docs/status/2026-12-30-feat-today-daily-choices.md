# Today choices and evening ritual

PR #379 · Branch `feat/today-daily-choices` with #377, #368 and #375 on main

## Done
- Added a daily training intention and optional evening ritual below the Today scores. Use matching final day values and the user's current sleep goal. Allow manual choices without a tracker or sleep plan.
- Reuse the breathing exercise. Keep the latest selections local to the account, support clearing them, and preserve recording and first import priority. No new notifications, analytics, training writes or XP.
- Checked the light Direction layouts against frame 116-494 and the ritual preview. Xcode 27.2, iPhone 17e simulator, iOS 27.3. 132 tests in 13 suites and 5 UI tests passed, including German and English fixture screens and large text. Build, make lint and make style passed.
- Integrated main at `8e099f68` and reconciled the catalog count with #368. The combined catalog has 3,541 keys. Checked the screenshots again. Lint, 204 tests in 19 suites including Garmin measurements and Journey, and 6 UI tests passed.
- Updated to `46f4c173` after #375. Verified all 3,544 keys, lint, 283 tests in 25 suites including recording and 6 UI tests. Rechecked the Today and evening snapshots.
- Added the internal test checklist in `docs/work/2026-12-30-today-daily-choices/README.md`.

## Open
- Verify on a signed-in iPhone with actual scores and sleep plan, nightly rollover, offline relaunch, VoiceOver and reduced motion. Simulator screens use isolated fixtures.

## Blocked on Apple, Supabase or the owner
- Device acceptance remains with the owner. No new API required for these local choices. A synced companion profile, cross-device choices and personal coaching recommendations remain separate contract questions.
