# Today choices and evening ritual

Branch `feat/today-daily-choices` from `07a04c7a` with #377 on main

## Done
- Added a daily training intention and optional evening ritual below the Today scores. Use matching final day values and the user's current sleep goal. Allow manual choices without a tracker or sleep plan.
- Reuse the breathing exercise. Keep the latest selections local to the account, support clearing them, and preserve recording and first import priority. No new notifications, analytics, training writes or XP.
- Checked the light Direction layouts against frame 116-494 and the ritual preview. Xcode 27.2, iPhone 17e simulator, iOS 27.3. 132 tests in 13 suites and 5 UI tests passed, including German and English fixture screens and large text. Build, make lint and make style passed.
- Added the internal test checklist in `docs/work/2026-12-30-today-daily-choices/README.md`.

## Open
- Verify on a signed-in iPhone with actual scores and sleep plan, nightly rollover, offline relaunch, VoiceOver and reduced motion. Simulator screens use isolated fixtures.

## Blocked on Apple, Supabase or the owner
- Device acceptance remains with the owner. No new API required for these local choices. A synced companion profile, cross-device choices and personal coaching recommendations remain separate contract questions.
