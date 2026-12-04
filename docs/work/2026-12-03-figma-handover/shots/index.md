# Shots: the app's counterpart of each frame (2026-12-03)

Captured from the app built from `docs/figma-audit` on the simulator "RYFT figma-audit" (iPhone 16, 393 × 852 pt,
iOS 27.2), Debug build, by a throwaway XCUITest (`RyftUITests/FigmaAuditCaptureUITests.swift`) and, for two keys, a
throwaway hosted render (`RyftTests/FigmaAuditRenderTests.swift`). Every PNG is the screen at 1x, 393 × 852 px. This
file says what was captured and how; it compares nothing.

**Base arguments** on every launch ("base" below):
`-demoMode YES -coachMarks.today.done YES -RyftFlags app.structure_v2,today.my_day,recovery.checkin,age.enabled,nutrition.enabled,nutrition.diary_enabled,train.focused_session,notifications.reminders,analytics.enabled -AppleLanguages (de) -AppleLocale de_DE`.
The app is dark only. Taps are by accessibility identifier (`id`) or by visible German label ("…").

- `-2`, `-3`: the same screen after a slow drag of about 520 pt up each (some overlap with the shot before). A further
  shot was taken only while the frame's height wasn't covered yet and only while the page still moved.
- "Copy": the file is a byte copy of another key's file, because those frames share one app screen.
- Content in demo mode is demo data. Some of it comes from the demo data itself and stays English (Insights cards,
  habit names); times are drawn as the app formats them.
- All 61 frames of the README are listed below.

| key | file(s) | how reached |
| --- | --- | --- |
| o1 | `o1.png` | Launch sequence held on screen: base + `-RyftTab today -RyftResetTrain YES -RyftLaunchSequence play -RyftHoldLaunchForTap`; shot 2.5 s after `launch.sequence` appeared. |
| o2 | `o2.png` | Welcome, signed out: base with `-demoMode NO` (no session on the simulator, so the app shows `WelcomeView`); waited for `welcome.logIn`. Debug build: the "Developer: use an API key" link is visible. |
| o3 | `o3.png` | As o2, then tap `welcome.logIn` → Log in (`LogInView`); the email field has focus, so the keyboard is up. |
| o4 | — | **No such screen.** No goal step in `FirstRunStep` (invite, consent, aboutYou, wear, analytics, health, notifications, trackerSetup) or in `Features/Onboarding`; nothing matching "goal" there. |
| o5 | `o5.png` | base + `-RyftScreen aboutYou` (`OnboardingStepPreview(step: .aboutYou)`). |
| o6 | `o6.png` | **Rendered from preview, not in-app.** `HealthPermissionView(progress: FirstRunProgress(step: 5, count: 7))` with `.test()` environment, as its `#Preview("Connect Apple Health")`, in a hosted 393 × 852 window, dark, `de_DE` locale, 1x. Demo mode never shows it and there is no `DebugScreen` for it. No status bar in a hosted render. |
| o7 | `o7.png` | base + `-RyftScreen wear` ("Welches Gerät trägst du?", the wear step). |
| o8 | `o8.png` | **Rendered from preview, not in-app.** The onboarding notifications step isn't in this build (`OnboardingCoordinator.isDue(.notifications)` returns false; the step is a stacked PR). What exists is Today's push pre-prompt card: `PushPrePromptCard` from its `#Preview`, placed at the top of a 393 × 852 dark window, `de_DE` locale, 1x. |
| o9 | — | **No such screen.** No "done" or finish step after the first run's last step; the run ends on Today (`FirstRunStep` comment). |
| t1 | `t1.png`, `t1-2.png` | base **with `recovery.checkin` dropped from `-RyftFlags`** (for this key only) + `-RyftTab today`; waited for `today.readinessGauge`, the "Deine Werte erscheinen …" line gone, then 5 s. The flag is off because the frame draws the scored day: with it on and no check-in saved, recovery reads —; that state is noted separately. Here Recovery shows a value and the gauge is filled. |
| t2 | `t2.png`, `t2-2.png` | As t1, then tap `today.tile.recovery`. **It opens the Insights tab** (`open(.insights)`, hint "Opens Insights"); there is no separate recovery screen. Same screen as i1. |
| t3 | `t3.png` | As t1, then tap `today.tile.strain`. **It opens the Fitness tab** (`open(.strain)`), top of the page. Same screen as f1. |
| t4 | `t4.png` | As t1, then scroll to and tap the row "Wie entstehen deine Werte?" → `RecoveryScoreGuide`, **a pushed page, not a sheet**. It is the only screen that explains the day's values (Recovery, Readiness, Strain). The page fits one screen; no second shot. |
| t5 | — | **No such screen.** No status (sick, travel …) to set anywhere: searched `Features` for status/sick/travel; the check-in sheet has sleep, quality, freshness and soreness only. |
| t6 | `t6.png` | As t1, then tap `checkin.open` (the check-in card on Today) → `checkin.sheet` ("Morgen-Check-in"), large detent. |
| t7 | `t7.png` | As t1, then tap `header.quickLog` ("+") → quick log sheet ("Schnell erfassen"). Meal and barcode rows are absent: nutrition isn't part of demo data on Today. |
| s1 | `s1.png`, `s1-2.png` | base + `-RyftTab sleep` (Day mode); waited for `sleep.numeral`. |
| s2 | `s2.png`, `s2-2.png` | As s1, then scrolled until `sleep.hypnogram` ("Schlafphasen") sits near the top. There is no separate night screen; the night's stages are on Sleep → Day. |
| s3 | `s3.png` | base + `-RyftTab sleep -RyftSleepMode plan` (the "Schlafenszeit" mode, header "Heute Nacht"). |
| s4 | `s4.png` | base + `-RyftTab sleep -RyftSleepMode week` ("Woche", the range view). |
| f1 | `f1.png`, `f1-2.png`, `f1-3.png` | base + `-RyftTab strain -RyftResetTrain YES` (the Fitness tab); waited for `fitness.load`. The page continues below (Train, activities). |
| f2 | `f2.png` | As f1, then scroll to and tap `train.start` → the "Training starten" sheet (from today's plan, repeat, a plan day, empty). |
| f3 | `f3.png` | As f2, then tap `train.start.today` → the live strength session (focused layout, `train.focused_session`). No live cardio screen exists. |
| f4 | `f4.png`, `f4-2.png` | base + `-RyftTab strain -RyftResetTrain YES -RyftOpenWorkout YES` (pushes the day's first workout: a run, `WorkoutDetailView`). |
| f5 | `f5.png` | As f1, then scrolled until `fitness.load` ("Trainingsbelastung": cardio and muscular parts) sits near the top. No load detail screen exists. |
| f6 | `f6.png` | As f1, then scrolled until `fitness.cardio` ("Ausdauerfitness": VO₂max, heart-rate recovery) sits near the top. |
| f7 | `f7.png`, `f7-2.png`, `f7-3.png` | As f1, then scrolled until `fitness.muscles` ("Muskeln": front and back rows) sits near the top. No figure; rows only. The muscles end on `f7-2`/`f7-3`, after them Train and activities. |
| f7b | `f7b.png`, `f7b-2.png`, `f7b-3.png` | Copy of f7. **No filter exists** (no "fatigued" filter); the same section. |
| f8 | `f8.png`, `f8-2.png`, `f8-3.png` | Copy of f7 (the same muscle rows; no separate muscular-load view of the muscles). |
| f9 | — | **No such screen.** The muscle rows (`fitness.muscle.<name>`) don't open anything; no muscle sheet in `Features/Strain`. |
| f10 | `f10.png`, `f10-2.png` | As f5 (the load section, its muscular part "Muskuläre Belastung"), plus a second shot further down. |
| f11 | `f11.png`, `f11-2.png`, `f11-3.png` | Copy of f7. The app has no female or male figure; the rows don't change. |
| f13 | — | **No such screen.** As f9. |
| n1 | `n1.png` | base + `-RyftScreen nutrition -RyftNutritionTab` (the simulator-only Nutrition path with fixture data, tab layout); waited for `nutrition.summary`. Nutrition isn't reachable in plain demo mode. |
| n2 | `n2.png` | As n1, then tap `nutrition.add.breakfast` ("Zum Frühstück hinzufügen") → food picker ("Lebensmittel hinzufügen"), empty query. |
| n3 | — | **No such screen.** No photo log: no camera, photo picker or image upload in `Ryft/` (searched PhotosPicker, UIImagePickerController, AVCaptureSession); `API.md` has no photo route (audit §2). |
| n4 | — | **No such screen.** As n3. |
| n5 | — | **No such screen.** As n3. |
| n6 | — | **No such screen.** As n3. |
| n7 | — | **No such screen.** As n3. |
| n8 | — | **No such screen.** As n3. |
| n9 | — | **No such screen.** As n3. |
| n10 | — | **No such screen.** As n3. |
| n11 | — | **No such screen.** As n3. |
| n12 | `n12.png` | As n2, then type "Apf" into `nutrition.foodQuery` (results "Apfel", "Apple Juice"; keyboard up). |
| n13 | `n13.png`, `n13-2.png` | As n12, then tap the "Apfel" result → its serving preview ("Für diese Menge"). |
| n14 | `n14.png` | As n1, then tap "Ernährungseinstellungen" (`NutritionSettingsView`) → "Tägliche Nährstoffziele" (the daily targets form). |
| i1 | `i1.png`, `i1-2.png` | base + `-RyftTab insights`; 7 s for the cards. |
| i2 | `i2.png`, `i2-2.png`, `i2-3.png` | As i1, then scroll to `insights.age` and tap `insights.age.link` → **the app's RYFT Age screen** (`RyftAgeView`, demo data, state "ok"), reached in-app, not via `-RyftScreen age-*`. |
| i3 | `i3.png`, `i3-2.png` | As i2, then scroll to and tap `age.method` → `AgeMethodSheet` ("So wird es berechnet"), opening at the medium detent; `i3-2` after dragging it up (large detent, scrolled). |
| i4 | `i4.png`, `i4-2.png` | As i1, then scrolled to `insights.trend.hrv` and tapped it: the HRV trend card expands in place (no detail screen). |
| i5 | — | **No such screen.** No weekly review: nothing matching weekly review / week review in `Ryft/`. |
| i6 | `i6.png` | As i1, then scrolled until "Gewohnheiten" (`BehaviorsSection`) sits near the top. |
| c1 | — | **No such screen.** No coach chat: `coach.enabled` is a reserved flag with no feature behind it (`Seams.swift`); the only coaching view is Nutrition's `NutritionCoachingView`. |
| p1 | `p1.png` | base + `-RyftTab today -RyftProfileSheet YES` (Profile opens as a sheet); waited for `profile.identity`. |
| p2 | `p2.png` | As p1, then tap `profile.bodyAndBaselines` ("Körper und Grundwerte"). |
| p3 | `p3.png` | As p1, then tap `profile.devices` ("Geräte und Sync"). |
| p4 | `p4.png` | As p1, then tap `profile.notifications` ("Mitteilungen"). |
| p5 | `p5.png` | As p1, then tap `profile.privacyAndData` ("Datenschutz und Daten"). In demo mode only "Deine Daten" shows (`ProfileRowFacts`: consent and analytics cards need a real account). |
| p6 | — | **No such screen.** Profile has no RYFT Plus row and no purchase flow: `ProfileRowFacts.showsPlus` is hard-coded `false` ("The slot stays hidden until StoreKit ships"); nothing in Profile opens one. |
| p7 | `p7.png` | As p1, then scroll to and tap `profile.reportProblem` (the "Hilfe und Feedback" row) → it opens "Ein Problem melden" (`ReportProblemView`) directly. |

## Notes on the run

- 44 keys have files (42 from the running app, 2 rendered from previews: o6, o8); 17 have no such screen.
- The variable `TEST_RUNNER_AUDIT_SHOTS_DIR` could not be passed (an environment prefix on `xcodebuild` was refused in
  this environment). Both throwaway tests fall back to this folder, found from their own source path (`#filePath`).
- Run with `xcodebuild test -scheme Ryft -testPlan Full -destination 'platform=iOS Simulator,id=5F4D2B4E-…'
  -derivedDataPath build/DerivedData -parallel-testing-enabled NO -only-testing:RyftUITests/FigmaAuditCaptureUITests
  -only-testing:RyftTests/FigmaAuditRenderTests`; all 32 UI cases and 2 render cases passed.
