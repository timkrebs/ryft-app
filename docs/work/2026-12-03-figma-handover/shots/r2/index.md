# Shots, round 2: the app's counterpart of each frame (2026-12-08)

Captured from the app built from `docs/figma-audit-2` (= `origin/main` c584ae05) on the simulator "RYFT figma-audit-2"
(iPhone 16, 393 × 852 pt, iOS 27.2), Debug build, by a throwaway XCUITest
(`RyftUITests/FigmaAudit2CaptureUITests.swift`) and a throwaway hosted render (`RyftTests/FigmaAudit2RenderTests.swift`),
both deleted after the run. Every PNG is the screen at 1x, 393 × 852 px, taken from the screen (status bar included) in the
in-app cases and drawn from a hosted window (no status bar) in the render cases. This file says what was captured and how;
it compares nothing.

**Base arguments** on every launch ("base" below):
`-demoMode YES -coachMarks.today.done YES -AppleLanguages (de) -AppleLocale de_DE -RyftFlags app.structure_v2,coach.enabled,today.recommendation,today.redesign,today.my_day,nutrition.enabled,nutrition.diary_enabled,nutrition.recognition,hydration.enabled,plus.enabled,age.enabled,recovery.checkin,physiology.card`
(13 flags). The simulator's own language is de-DE / de_DE. The app is dark only. Taps are by accessibility identifier (`id`).

- `-2`, `-3` …: the same screen after a slow drag of about 520 pt up each (some overlap with the shot before). A further
  shot was taken only while the page still moved. The last one is the page end (its offset from the one before can be
  small, for example `t1-6` sits a few points below `t1-5`).
- Content in demo mode is demo data. Some of it comes from the demo data itself and stays English (Insights cards,
  habit names, exercise names); the check-in sheet draws its times in the 12-hour form ("11:00 PM — 7:00 AM") in this locale.
- "Render": a hosted 393 × 852 window, dark, `de_DE`, 1x, showing a view the app cannot reach in demo, from its existing
  `#Preview` content. Every render was checked for pixel content (not blank).
- A key with a counterpart not written twice is marked "copy of …": no byte copies were made.

| key | file(s) | how reached |
| --- | --- | --- |
| o1 | `o1.png` | In-app. Launch sequence held on screen: base + `-RyftTab today -RyftResetTrain YES -RyftLaunchSequence play -RyftHoldLaunchForTap`; shot 2.5 s after `launch.sequence` appeared. |
| o2 | `o2.png` | In-app. Welcome, signed out: base with `-demoMode NO`; waited for `welcome.logIn`. Shows "Mit Apple fortfahren", "Konto erstellen", "Anmelden", and the Debug-only "Developer: use an API key" link. |
| o3 | `o3.png`, `o3-login.png` | In-app. As o2, then tap `welcome.createAccount` → `CreateAccountView` ("Konto erstellen", Name focused, keyboard up) as `o3.png`; separately tap `welcome.logIn` → `LogInView` ("Anmelden", email focused, keyboard up) as `o3-login.png`. Round 1's `o3` was the log-in screen. iOS's one-time "Speed up your typing" keyboard hint was dismissed (tapped "Continue") before `o3.png`. |
| o4 | — | **No first-run goal step.** `FirstRunStep` (`Features/Onboarding/FirstRunPlan.swift`) has `invite, consent, aboutYou, wear, analytics, crashReports, health, notifications, trackerSetup`; no goal. The only goal question is the coach's setup sheet, which is not a first-run step: `o4-coach-setup.png` (extra, not a counterpart claim) shows "Richte deinen Coach ein", step 1 of 4, "Wofür trainierst du?" (goal list). Reached in-app: base + `-RyftTab today -RyftCoachBrief notSetUp`, scroll to `coach.fuel`, tap its button → `coach.setup.sheet`. |
| o5 | `o5.png` | In-app. base + `-RyftScreen aboutYou` (`OnboardingStepPreview(step: .aboutYou)`). |
| o6 | `o6.png` | **Render.** `HealthPermissionView(progress: FirstRunProgress(step: 5, count: 7), back: {})` with `AppEnvironment.test()`, as its `#Preview("Connect Apple Health")`. Demo mode never shows it and there is no `DebugScreen` for it. "Schritt 5 von 7". |
| o7 | `o7.png` | In-app. base + `-RyftScreen wear` (the wear step). |
| o8 | `o8.png` | **Render.** `NotificationPrimer(style: .screen, …, progress: FirstRunProgress(step: 6, count: 8))` with `AppEnvironment.test(flags: [.pushEnabled: true])`: what `primerPreview()` in `NotificationPrimerStep.swift` builds (that function is `private`, so the same call was written in the render test). Title "Von RYFT hören, wenn es zählt". Not reachable in demo (no `DebugScreen`). |
| o9 | — | **No such screen.** `FirstRunStep` has no done or finish step (list under o4); the run ends on Today. |
| t1 | `t1.png`, `t1-2.png` … `t1-6.png`; `t1-scored.png` | In-app. base + `-RyftTab today`; waited for `today.readinessGauge`, then 5 s. **Recovery reads "—"** (VoiceOver: "Keine Daten") and the gauge is empty with "Aus den vorliegenden Daten lässt sich keine Tagesform ermitteln", because no check-in is saved and `recovery.checkin` is on. So `t1-scored.png` is the same launch with **`recovery.checkin` dropped from `-RyftFlags`** (12 flags): Recovery 82 %, Tagesform 84. Today continues through the coach card, My Day, journal and check-in cards, Train and Trends (`t1-6` is the page end). |
| t2 | `t2.png`, `t2-2.png`, `t2-3.png` | In-app. base + `-RyftTab today`, tap `today.tile.recovery`. **It opens the Insights tab** (no separate recovery screen); same screen as i1. |
| t3 | `t3.png`, `t3-2.png`, `t3-3.png` | In-app. As t2 with `today.tile.strain`. **It opens the Fitness tab**, top of the page; same screen as f1. |
| t4 | `t4.png` | In-app. Scroll to `coach.card`, tap the card's header button → `coach.why.sheet` "So wurde heute entschieden" (Training, Erholung, Energie, Gestern, link "So bewertet RYFT"). The demo's mock brief (Mara, "Aufbauen") shows it; no render needed. The sheet did not scroll further. |
| t5 | `t5.png` | In-app. Scroll to `coach.card`, tap `coach.status` → `status.sheet` (`AthleteStatusSheet`): "Kein Status" (selected), Krank, Verletzt, Auf Reisen, Auszeit, Save disabled. In-app, no render needed. |
| t6 | `t6.png`, `t6-2.png` | In-app. Tap `checkin.open` → `checkin.sheet` ("Morgen-Check-in"); `t6-2` after a drag up. |
| t7 | `t7.png` | In-app. Tap `header.quickLog` ("+") → "Schnell erfassen": Training starten, Aktivität hinzufügen, Tagebuch, Schlaf erfassen, **Wasser hinzufügen** (new since round 1). No meal or barcode row (nutrition is not part of the demo's Today). |
| s1 | `s1.png`, `s1-2.png`, `s1-3.png` | In-app. base + `-RyftTab sleep`; waited for `sleep.numeral`. |
| s2 | `s2.png`, `s2-2.png`, `s2-3.png` | In-app. As s1, scrolled until `sleep.hypnogram` sits near the top (the night's stages are on Sleep → Day; no separate night screen). `s2-3` is the same page end as `s1-3`. |
| s3 | `s3.png` | In-app. base + `-RyftTab sleep -RyftSleepMode plan`. |
| s4 | `s4.png` | In-app. base + `-RyftTab sleep -RyftSleepMode week`. |
| f1 | `f1.png`, `f1-2.png` … `f1-6.png` | In-app. base + `-RyftTab strain -RyftResetTrain YES` (the Fitness tab); waited for `fitness.load`. Continues through load, cardio fitness, "Muskeln" (front and back rows), Train and Aktivitäten (`f1-6`). |
| f2 | `f2.png` | In-app. As f1, scroll to and tap `train.start` → "Training starten" sheet. |
| f3 | `f3.png`, `f3-2.png` | In-app. As f2, then tap `train.start.today` → the live strength session (focused layout, "Upper A"). No extra flag was needed. No live cardio screen exists. |
| f4 | `f4.png`, `f4-2.png` | In-app. base + `-RyftTab strain -RyftResetTrain YES -RyftOpenWorkout YES` (pushes the day's first workout, a run). |
| f5 | `f5.png` | In-app. As f1, scrolled until `fitness.load` ("Trainingsbelastung": Ausdauerbelastung and Muskuläre Belastung) sits near the top. No load detail screen exists. |
| f6 | `f6.png` | In-app. As f1, scrolled until `fitness.cardio` ("Ausdauerfitness": VO₂max, Herzfrequenzerholung) sits near the top. |
| f7 | `f7.png`, `f7-2.png`, `f7-3.png` | In-app. As f1, scrolled until `fitness.muscles` ("Muskeln") sits near the top. Rows only, no figure: "Muskeln der Vorderseite" and "Muskeln der Rückseite", each row name, state (Ermüdet, In Erholung, Erholt) and a 0–100 figure. |
| f7b | — | Copy of f7. `FitnessMusclesSection` is the only muscle view; it has no filter (no "Ermüdet" filter). |
| f8 | — | Copy of f7 for the muscles; the app has no per-muscle muscular-load view. The muscular load itself is the card in the load section, see f10. |
| f9 | — | **No such screen.** In-app: scrolled to `fitness.muscles` and tapped the first row, `fitness.muscle.chest` ("Brust", hittable). Nothing opened: the page stayed as f7. The rows are `accessibilityElement(children: .ignore)` with no button or navigation in `FitnessSectionViews.swift`. |
| f10 | `f10.png`, `f10-2.png` | In-app. As f1, scrolled until `fitness.load.muscular` ("Muskuläre Belastung", 118, "Unter dem optimalen Bereich") sits high on the screen; `f10-2` after the next drag (cardio fitness and the start of "Muskeln"). Same section as f5, different offset. |
| f11 | — | Copy of f7. The app has no female or male figure; the rows do not change. |
| f13 | — | **No such screen.** As f9. |
| n1 | `n1.png`; `n1-sim.png`, `n1-sim-2.png`, `n1-sim-3.png` | `n1.png`: In-app, **the real Nutrition tab in demo**: base + `-RyftTab nutrition`. It shows "Heutiger Überblick · Aufbauen" (energy plan and macro targets), the **hydration card "Flüssigkeit"** ("Heute 1.250 von 2.950 ml", guide value, 250 ml and 500 ml buttons, "Aufkleber" row), and the line "Ernährung ist nicht Teil der Demodaten." (no diary in demo). The page does not scroll. `n1-sim*`: In-app, the simulator-only fixture path, base + `-RyftScreen nutrition -RyftNutritionTab` (the diary with data: date row, "Aufnahme im Überblick", "Ernährungsbewertung", meal sections); waited for `nutrition.summary`. This is where the diary-based keys below are reached. |
| n2 | `n2.png` | In-app, fixture path. As n1-sim, tap `nutrition.add.breakfast` → "Lebensmittel hinzufügen": search field, barcode button, "Privates Lebensmittel anlegen". **No photo row here**: `nutrition.photoEntry` does not exist (checked); `MealPhotoAvailability.allowsCapture` needs a real account (`!env.isDemo`), so the entry is not shown in demo or on the fixture path. The photo entry row is in n4. |
| n3 | `n3.png` | **Render.** `MealPhotoPreview.dark("consent")` ("Mahlzeitenfotos", "KI Lebensmittel aus deinen Fotos vorschlagen lassen?", Nicht erlauben / Erlauben). Not reachable in demo. |
| n4 | `n4.png` | **Render.** `MealPhotoPreview.dark("entry")`: the "Lebensmittel hinzufügen" page with the **"Per Foto erfassen" entry row** ("KI-Vorschlag. Du prüfst ihn vor dem Speichern.") and "Privates Lebensmittel anlegen". The simulator has no camera, and the source chooser is a system dialog, so neither the camera nor the chooser is captured. |
| n5 | `n5.png` | **Render.** `MealPhotoPreview.dark("analysing")`: "Dein Foto", the sample photo, "Suche nach Lebensmitteln in deinem Foto" (placeholder row; the "This can take a moment" footer comes after 12 s and is not shown). The render forces `scenePhase` active: the flow's privacy cover paints the background otherwise. |
| n6 | — | Copy of n5. `.preparing` and `.analysing` both draw `MealPhotoAnalysingView`; there is no coarse/fine split. |
| n7 | `n7.png` | **Render.** `MealPhotoPreview.dark("review")`: "Mahlzeit prüfen", photo, hint "Teilen Sie den Tisch? …", item "Apfel" with candidates (Apfel, roh, mit Schale selected; Apfelsaft and Birne, roh marked "Bitte prüfen"), Verwerfen / Speichern (disabled). The page scrolls under its pinned bar; a render is static, so no continuation. |
| n8 | `n8.png` | **Render.** `MealPhotoPreview.dark("search")`: the review's food search ("Suchen", empty "Lebensmittel suchen" field). Editing an item in place (`NutritionPhotoReviewItemCard` amount field) is not drawn here. |
| n9 | `n9.png` | **Render.** `MealPhotoPreview.dark("review-ready")`: as n7 with Speichern enabled. |
| n10 | — | **No such screen reachable.** A saved photo meal needs a real account and the recognition route; demo and the fixture path cannot produce one (`MealPhotoAvailability.allowsCapture`, `!env.isDemo`). |
| n11 | `n11.png`, `n11-unclear.png` | **Render.** `MealPhotoPreview.dark("nothing-found")` ("In diesem Foto wurde kein Lebensmittel erkannt.", Anderes Foto versuchen, Stattdessen suchen) and `.dark("unclear")` as the variant. |
| n12 | `n12.png` | In-app, fixture path. As n2, then type "Apf" into `nutrition.foodQuery` (results "Apfel · Mittel · 182 g · 94.6 kcal" and "Apple Juice · 200 mL · 92 kcal", each with a "+" button; keyboard up). |
| n13 | `n13.png`, `n13-2.png` | In-app, fixture path. As n12, then tap the "Apfel" result → its serving preview ("Menge" Klein/Mittel/Groß, Gramm, 0,5× … 2×, "Für diese Menge", "Mahlzeitentyp"). |
| n14 | `n14.png`, `n14-2.png` | In-app, fixture path. As n1-sim, tap "Ernährungseinstellungen" → "Tägliche Nährstoffziele" (the daily targets form: Energie, Protein, Kohlenhydrate, Fett and the optional nutrients). |
| i1 | `i1.png` … `i1-4.png` | In-app. base + `-RyftTab insights`; 8 s for the cards. Continues through the RYFT Age card, "Gewohnheiten" and the trend cards. |
| i2 | `i2.png` … `i2-4.png` | In-app. As i1, scroll to `insights.age` and tap it (**the card itself is the target now; round 1 tapped `insights.age.link`, which is not there in this state**) → `RyftAgeView` ("RYFT Age", 26,0 vs. Kalenderalter 29). |
| i3 | `i3.png`, `i3-2.png` | In-app. As i2, scroll to and tap `age.method` → `AgeMethodSheet` ("So wird es berechnet"), medium detent; `i3-2` after dragging it up (large detent). |
| i4 | `i4.png`, `i4-2.png` | In-app. As i1, scrolled to `insights.trend.hrv` and tapped it: the HRV trend card expands in place (no detail screen). |
| i5 | — | **No such screen.** Nothing for a weekly review in `Ryft/` except the copy "the weekly review" in the Plus introduction's feature list (`Features/Plus/PlusCopy.swift`, `PlusIntroFeatures.swift`: `weeklyReview`) and the entitlement key `coach.weekly_review` (`Plus/PlusAccess.swift`). |
| i6 | `i6.png` | In-app. As i1, scrolled until "Gewohnheiten" (`BehaviorsSection`) sits near the top. |
| c1 | — | **No such screen.** No coach chat view: the only mentions of an "ask" are the Plus entitlement `coach.ask` (`Plus/PlusAccess.swift`, `Preview/MockPlus.swift`) and the Plus introduction's feature list (`ask`); no screen behind them. |
| p1 | `p1.png`, `p1-2.png` | In-app. base + `-RyftTab today -RyftProfileSheet YES` (Profile as a sheet); waited for `profile.identity`. Rows: Körper und Grundwerte, Konto, Einheiten und Anzeige, Training, Tagebuch, Schlafen und Aufwachen, Geräte und Sync, Datenschutz und Daten, Neuigkeiten, Hilfe und Feedback, links. **No Mitteilungen row and no RYFT Plus row** in this launch (see p4, p6). |
| p2 | `p2.png` | In-app. As p1, tap `profile.bodyAndBaselines`. |
| p3 | `p3.png` | In-app. As p1, tap `profile.devices`. |
| p4 | `p4.png` | In-app, **with `notifications.reminders` added to `-RyftFlags`** (14 flags): in demo the row shows only with that flag (`ProfileViewModel.showsNotifications`). As p1, tap `profile.notifications` ("Mitteilungen"). |
| p5 | `p5.png` | In-app. As p1, tap `profile.privacyAndData`. Demo shows only "Deine Daten" (Frühere Check-ins, Daten exportieren); the consent, analytics, crash and photo cards need a real account. |
| p6 | `p6.png`, `p6-offer.png` | **Render.** Profile has **no Plus row in demo**: `PlusProfilePresentation.showsSlot` returns false unless signed in and not demo (`profile.plus` does not exist). `p6.png`: `PlusProfilePreview.page("free", locale: de_DE)` (the Plus page: "Abonnement · Nicht aktiv", "Ansehen, was Plus bringt", "Käufe wiederherstellen"). `p6-offer.png`: `PlusIntroductionPreview.inSheet("offer", locale: de_DE)` (the introduction sheet with the Monthly and Yearly offers; products come from the mock store). |
| p7 | `p7.png` | In-app. As p1, tap `profile.reportProblem` ("Hilfe und Feedback") → "Ein Problem melden" directly. |

## Notes on the run

- Files: 93 PNGs for 50 of the 61 keys (40 in-app, 10 rendered). In-app: o1–o3, o5, o7, t1–t7, s1–s4, f1–f7, f10, n1, n2, n12–n14, i1–i4, i6, p1–p5, p7 (plus the extra `o4-coach-setup`). Rendered: o6, o8, n3, n4, n5, n7, n8, n9, n11, p6. Of the in-app ones, n2 and n12–n14 (and `n1-sim`) come from the simulator-only fixture path. No counterpart: o4 (first-run goal), o9, f9, f13, n10, i5, c1. Same screen as another key, not written twice: n6 (= n5), f7b, f8, f11 (= f7).
- Extra flag beyond the 13: only `notifications.reminders` for p4. `t1-scored` drops `recovery.checkin`. No `train.focused_session` was needed for f3.
- The hosted renders need `scenePhase` forced to `.active` (the test host never is); without it the photo flow's privacy cover drew nothing for n5 and n11.
- The first-run Health and notification steps and the photo-log screens have no in-app route in demo; those are the renders.
- Run with `xcodebuild test -project Ryft.xcodeproj -scheme Ryft -testPlan Full -destination 'platform=iOS Simulator,id=88B94521-…' -derivedDataPath build/DerivedData -parallel-testing-enabled NO` with `-only-testing:` lists for `RyftUITests/FigmaAudit2CaptureUITests` and `RyftTests/FigmaAudit2RenderTests`; each case passed. Taps that missed an identifier did not fail a case; the misses (`insights.age.link`, `profile.notifications`, `profile.plus`) were found by checking the notes after each run and fixed or recorded above.
