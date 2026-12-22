## 2026-12-22 · Everyday motion and exercise pilot in Direction

Branch `feat/direction-motion-a`

### Done

- Based on the approved `b7d407fa` while PR #274 is open. The app’s launch model owns the Today playback latch. Today always draws final score numbers. On a normal launch the two plots and the target outline enter during the 600 ms handoff, with 400 ms of motion and 45 ms between accents. The full logo still runs for 2.96 s. An inactive scene, another tab, missing readings or a sheet at release consumes the opportunity silently.
- Today’s Strain card zooms into Training Load. Refreshable Recovery, Sleep and Effort pages keep the system transition so vertical pulls stay available. Score cards respond immediately and ease back on release. The fixture shell uses the same transitions. The briefing, Add Sleep, other tabs and the glass backdrop have no score source.
- On refreshable tab roots, the header stroke follows the pull. The native refresh control remains the only spinner. Only the admitted pull signals feedback. The stroke observes progress locally. The glass sample and dock cutout observe scroll geometry without rebuilding the shell.
- Segmented controls and toggles share the 150 ms selection curve. Existing presentation, overlay and onboarding transitions keep their curves in DirectionMotion. Loading animations pause while covered, offscreen or in quiet mode. The exercise picker computes its search groups once per render.
- Health exposes dated HRV and resting heart rate readings from the current account’s existing week. Chart inspection preserves gaps, the HRV metric, local day boundaries and units. VoiceOver adjustments skip missing days. Undated design heights, Train artwork and tappable Today cards stay outside inspection.
- Reduce Motion, Low Power Mode and VoiceOver suppress the score entrance, score zoom, pull decoration and new feedback. Chart inspection stays available.
- Muscle Groups and exercise thumbnails render the generated Studio paths. Profile resolution checks the current account and its record before showing the female or male athlete. A missing, unspecified, stale or mismatched profile uses the neutral illustration.
- Only the built-in dumbbell curl with a verified biceps target exposes the manual guide in Debug. The thumbnail remains static in Release. The 16 guide strings use the shared Direction catalog and its generator input.

### Verification

- The approved A+B baseline at `234a446d` passed 249 Swift tests in 22 suites and 3 simulator gesture tests with zero failures. See `build/evidence/motion-a/final.log`. The tested app launched in local demo mode on RYFT Motion A, UDID `7C077979-BEC7-471E-9025-66D26DF588B9`.
- The consistency pass passed 461 Swift tests in 36 suites and 4 simulator gesture tests in `build/evidence/motion-a/consistency/integrated.log`. The original Fuel reselect case passed three consecutive attempts and the integrated run after an earlier timeout. The tab test scrolled Train in both directions and opened Recovery after returning via Health to Today.
- The Studio generator now writes the paths and the shared Design palette. Both regenerate byte for byte. All 239 Studio and 12 guide paint references match the original colors, opacity and layer order. See `consistency/palette.txt` and `consistency/regen.txt`. The original literal and Reduce Motion scans passed unchanged.
- The final build rendered 105 German screenshots in `consistency/de/` after setting the dedicated simulator language to German. The initial run caught English strings with the Xcode flags alone. The simulator’s previous language and locale were restored.
- The same five measured pulls per gesture on the Debug simulator averaged 42.6 → 7.6 long-pull hitches and 1,410.4 → 306.2 ms of hitch time per window. Short pulls went from 18.4 to 10.0 hitches but 528.0 to 573.2 ms of hitch time, including a 1,331 ms window. Samples include settling and idle time. Host load varied and another cached simulator test ran alongside the comparison. See `performance/pull-summary.txt`, `performance/after-summary.txt` and `performance/tabs-summary.txt`.
- Standalone Swift exercised all 128 weekly missing-day patterns at three widths and 1,204 pull offsets. Ignored evidence lives in `build/evidence/motion-a/`.
- The guide and its sheet use an explicit white surface. Both hosted locales check the background pixel, adjust the slider and reset. Visual checks of `frames/guide-de.png` and `frames/guide-en.png` confirmed dark text on white.
- On the iPhone 18 Pro simulator, a vertical pull left Recovery open and an interactive back swipe returned to a tappable score. The Health test uses accessibility text sizing to ensure scroll range and checks that dragging up from the chart moves the page. Horizontal scrubs in both directions and tap selection passed in a separate test.
- Regenerating the Studio paths in scratch produced an identical file. SwiftFormat and SwiftLint checked all 35 changed Swift files. Both locales passed the 1,031-key Direction catalog check.
- Local demo arguments are `-RyftDirection 1 -demoMode YES -RyftTab today -coachMarks.today.done YES -RyftLaunchSequence play`. Use `-RyftTab insights` for Health. Fixture previews retain their undated artwork.

### Open

- Coaching review before any release of the moving guide. Device review of gesture feel, haptics and VoiceOver. Simulator and mock data only for this pass.
- Log out's data-loss guard (Paket D, D1) is written but not built and not run: `LogOutGuard.swift` and the Profile log-out confirmation in both paths, with `LogOutGuardTests`. SwiftFormat passes and SwiftLint reports nothing in those files; the integrated gate still has to compile it and run the log-out suites. Open behind it: data saved between the last count and the wipe (while the push registration is deleted) is not listed; hydration, a pending meal and an unsent training import are not counted yet; the onboarding sign-out paths have no confirmation; the new German copy needs a copy review.

### Blocked on Apple, Supabase or the owner

- None.
