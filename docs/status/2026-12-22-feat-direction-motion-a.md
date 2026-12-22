## 2026-12-22 · Everyday motion, exercise pilot and offline edits in Direction

Branch `feat/direction-motion-a`

### Done

- Based on the approved `b7d407fa` from PR #274. The app’s launch model owns the Today playback latch. Today always draws final score numbers. On a normal launch the two plots and the target outline enter during the 600 ms handoff, with 400 ms of motion and 45 ms between accents. The full logo still runs for 2.96 s. An inactive scene, another tab, missing readings or a sheet at release consumes the opportunity silently.
- Today’s Strain card zooms into Training Load. Refreshable Recovery, Sleep and Effort pages keep the system transition so vertical pulls stay available. Score cards respond immediately and ease back on release. The fixture shell uses the same transitions. The briefing, Add Sleep, other tabs and the glass backdrop have no score source.
- On refreshable tab roots, the header stroke follows the pull. The native refresh control remains the only spinner. Only the admitted pull signals feedback. The stroke observes progress locally. The glass sample and dock cutout observe scroll geometry without rebuilding the shell.
- Segmented controls and toggles share the 150 ms selection curve. Existing presentation, overlay and onboarding transitions keep their curves in DirectionMotion. Loading animations pause while covered, offscreen or in quiet mode. The exercise picker computes its search groups once per render.
- Health exposes dated HRV and resting heart rate readings from the current account’s existing week. Chart inspection preserves gaps, the HRV metric, local day boundaries and units. VoiceOver adjustments skip missing days. Undated design heights, Train artwork and tappable Today cards stay outside inspection.
- Reduce Motion, Low Power Mode and VoiceOver suppress the score entrance, score zoom, pull decoration and new feedback. Chart inspection stays available.
- Muscle Groups and exercise thumbnails render the generated Studio paths. Profile resolution checks the current account and its record before showing the female or male athlete. A missing, unspecified, stale or mismatched profile uses the neutral illustration.
- Only the built-in dumbbell curl with a verified biceps target exposes the manual guide in Debug. The thumbnail remains static in Release. The 16 guide strings use the shared Direction catalog and its generator input.
- Paket C adds a pulse for newly completed local sets and suppresses it in quiet modes. Quick add keeps a 44 pt target. The exercise picker ranks matches. Closing the Journal day picker preserves the draft.
- Paket D keeps offline edits in protected, account-scoped storage. Replay runs on launch, sign-in, foreground and reconnect when the relevant gates allow it. Journal separates drafts from confirmed days and queues habit changes. Profile queues supported body values, goals, time zone, notification categories and quiet hours. Journal and Profile keep conflicting edits for review.
- Workout effort saves, edits and clears coalesce per workout. Reopening shows the queued choice. Pending morning check-ins are visible on an offline launch. After session expiry, the same account can recover parked check-ins for up to 30 days, subject to the server’s editing window.
- Profile counts unsent activities and nights, open and unsent workouts, check-ins and edits. It rechecks after “Send first” and after push deregistration, before recording a wipe. Unreadable queues prevent automatic logout. A higher count in any category requires fresh confirmation.

### Verification

- C+D were tested and approved on the device at 20:39 on 22 December. The full set of offline scenarios was not verified on the phone.
- The C+D run on the iPhone 18 Pro simulator with iOS 27.2 covered 69 selected suites. Xcode reported 855 passed, 6 optional screenshot captures skipped and 0 failed. The SQLite errors in `TrainStoreWipeTests` came from deliberate failure triggers. The German and English catalog checks and `git diff --check` passed. See `build/evidence/offline-d/20261222-202312/tests.log` and the workspace report `docs/work/2026-12-22-offline/Ergebnis.md`.

- The approved A+B baseline at `234a446d` passed 249 Swift tests in 22 suites and 3 simulator gesture tests with zero failures. See `build/evidence/motion-a/final.log`. The tested app launched in local demo mode on RYFT Motion A, UDID `7C077979-BEC7-471E-9025-66D26DF588B9`.
- The consistency pass passed 461 Swift tests in 36 suites and 4 simulator gesture tests in `build/evidence/motion-a/consistency/integrated.log`. The original Fuel reselect case passed three consecutive attempts and the integrated run after an earlier timeout. The tab test scrolled Train in both directions and opened Recovery after returning via Health to Today.
- The Studio generator now writes the paths and the shared Design palette. Both regenerate byte for byte. All 239 Studio and 12 guide paint references match the original colors, opacity and layer order. See `consistency/palette.txt` and `consistency/regen.txt`. The original literal and Reduce Motion scans passed unchanged.
- The motion consistency build rendered 105 German screenshots in `consistency/de/` after setting the dedicated simulator language to German. The initial run caught English strings with the Xcode flags alone. The simulator’s previous language and locale were restored.
- The same five measured pulls per gesture on the Debug simulator averaged 42.6 → 7.6 long-pull hitches and 1,410.4 → 306.2 ms of hitch time per window. Short pulls went from 18.4 to 10.0 hitches but 528.0 to 573.2 ms of hitch time, including a 1,331 ms window. Samples include settling and idle time. Host load varied and another cached simulator test ran alongside the comparison. See `performance/pull-summary.txt`, `performance/after-summary.txt` and `performance/tabs-summary.txt`.
- Standalone Swift exercised all 128 weekly missing-day patterns at three widths and 1,204 pull offsets. Ignored evidence lives in `build/evidence/motion-a/`.
- The guide and its sheet use an explicit white surface. Both hosted locales check the background pixel, adjust the slider and reset. Visual checks of `frames/guide-de.png` and `frames/guide-en.png` confirmed dark text on white.
- On the iPhone 18 Pro simulator, a vertical pull left Recovery open and an interactive back swipe returned to a tappable score. The Health test uses accessibility text sizing to ensure scroll range and checks that dragging up from the chart moves the page. Horizontal scrubs in both directions and tap selection passed in a separate test.
- Regenerating the Studio paths in scratch produced an identical file. SwiftFormat and SwiftLint checked all 35 changed Swift files. Both locales passed the 1,031-key Direction catalog check.
- Local demo arguments are `-RyftDirection 1 -demoMode YES -RyftTab today -coachMarks.today.done YES -RyftLaunchSequence play`. Use `-RyftTab insights` for Health. Fixture previews retain their undated artwork.

### Open

- Coaching review is still required before releasing the moving guide. The beta scope is unchanged.
- The selected simulator suites used local fixtures and controlled dependencies. They do not establish coverage with a personal account, the production backend or a physical network outage. If iOS suspends or terminates the app, sync may wait until the next open.
- Sign-in, consent and account deletion require their own flows. Sleep without a tracker and local sleep planning stay on the device. Local edits can be lost with the device, app removal or explicit discard.
- Server editing windows still apply. Expired Journal entries remain readable. The API lacks an atomic version check, so simultaneous edits on two devices can still race.
- Profile compares counts by category. A replacement within the same category can go undetected if the count stays unchanged. Logout through onboarding, nutrition and hydration logs, and active imports remain outside the verified protection.

### Blocked on Apple, Supabase or the owner

- None.
