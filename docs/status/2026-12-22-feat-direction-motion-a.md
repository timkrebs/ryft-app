## 2026-12-22 · Everyday motion and exercise pilot in Direction

Branch `feat/direction-motion-a`

### Done

- Based on the approved `b7d407fa` while PR #274 is open. The app’s launch model owns the Today playback latch. A visible Today with readings reveals the final numbers and indicators over 650 ms with 45 ms offsets. Replacing the shell or switching tabs cannot replay it.
- Today’s Strain card zooms into Training Load. Refreshable Recovery, Sleep and Effort pages keep the system transition so vertical pulls stay available. Score cards give subtle press feedback. The fixture shell without refresh can zoom from the other score sources too. The briefing, Add Sleep, other tabs and the glass backdrop have no score source.
- On refreshable tab roots, the header stroke follows the pull. The native refresh control remains the only spinner. Only the admitted pull signals feedback.
- Health exposes dated HRV and resting heart rate readings from the current account’s existing week. Chart inspection preserves gaps, the HRV metric, local day boundaries and units. VoiceOver adjustments skip missing days. Undated design heights, Train artwork and tappable Today cards stay outside inspection.
- Reduce Motion, Low Power Mode and VoiceOver suppress the score entrance, score zoom, pull decoration and new feedback. Chart inspection stays available.
- Muscle Groups and exercise thumbnails render the generated Studio paths. Profile resolution checks the current account and its record before showing the female or male athlete. A missing, unspecified, stale or mismatched profile uses the neutral illustration.
- Only the built-in dumbbell curl with a verified biceps target exposes the manual guide in Debug. The thumbnail remains static in Release. The 16 guide strings use the shared Direction catalog and its generator input.

### Verification

- The final focused run passed 249 Swift tests in 22 suites and 3 simulator gesture tests with zero failures. See `build/evidence/motion-a/final.log`. The tested app launched in local demo mode on RYFT Motion A, UDID `7C077979-BEC7-471E-9025-66D26DF588B9`.
- Standalone Swift exercised all 128 weekly missing-day patterns at three widths and 1,204 pull offsets. Ignored evidence lives in `build/evidence/motion-a/`.
- The guide and its sheet use an explicit white surface. Both hosted locales check the background pixel, adjust the slider and reset. Visual checks of `frames/guide-de.png` and `frames/guide-en.png` confirmed dark text on white.
- On the iPhone 18 Pro simulator, a vertical pull left Recovery open and an interactive back swipe returned to a tappable score. The Health test uses accessibility text sizing to ensure scroll range and checks that dragging up from the chart moves the page. Horizontal scrubs in both directions and tap selection passed in a separate test.
- Regenerating the Studio paths in scratch produced an identical file. SwiftFormat and SwiftLint checked all 35 changed Swift files. Both locales passed the 1,031-key Direction catalog check.
- Local demo arguments are `-RyftDirection 1 -demoMode YES -RyftTab today -coachMarks.today.done YES -RyftLaunchSequence play`. Use `-RyftTab insights` for Health. Fixture previews retain their undated artwork.

### Open

- Coaching review before any release of the moving guide. Device review of gesture feel, haptics and VoiceOver. Simulator and mock data only for this pass.

### Blocked on Apple, Supabase or the owner

- None.
