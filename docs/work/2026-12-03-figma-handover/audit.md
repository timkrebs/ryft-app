# Audit, first pass: the prototype against the app

**How this was made:** by reading the app's source at `8c6eebf` (file and type names, layouts, `Networking/Models.swift`)
and `../plattform/docs/API.md` at `85d6ccb`. Nothing was run and no screen was compared on a simulator. "Counterpart"
means a view with that job exists; it does not mean it looks like the frame. The visual comparison is step 1 of
`brief.md`.

Status: **exists** (a view with this job is in the app) · **differs** (exists, with a different model or content) ·
**not found** (no counterpart found by name; verify before building).

## 1. Where Figma has to change, not the app

These are facts of the app and the contract the prototype was drawn without. The app keeps them; the frames are
corrected.

| # | Topic | App and contract | Prototype |
| --- | --- | --- | --- |
| A1 | First run | `FirstRunStep`: invite, consent, about you, wear, analytics, health, notifications, tracker setup; a step indicator counts the account's own steps. | `o1`–`o9` have no invite, no consent and no analytics step, and add "Ziel" and "Fertig". Consent and the invite gate are required. |
| A2 | Training load | `DailyScore.training_load` has two parts, `cardio` and `muscular`, each with `acute_7d`, an optimal band (`optimal_low`, `optimal_high`), `state` (below, optimal, above) and `days_with_data`; `state` is `null` under 21 days. The band is a training guide, never an injury-risk claim. | `f5` shows one number ("620") with "üblich 540–660". `f10` shows "126" with "üblich 90–120". Both need the two-part model, the word "optimal" and the building state. |
| A3 | Muscle freshness | `DayDetail.muscles`: 18 muscles of a closed vocabulary, `freshness` 0–100, three states (`fresh` ≥ 80, `recovering` 50–79, `fatigued` < 50), `last_trained_at`, `sets_7d`. `null` until the account completed a session. | Corrected on 2026-12-03 to three states and sets in 7 days. Still open: the figure's 18 groups are not the contract's 18 (one shoulder shape for three muscles, two groups without a muscle). `muscle-map/ui.md` §2. |
| A4 | Language | English source, German translation, both in the catalog. | German only. |
| A5 | Text colours and sizes | Secondary 62 %, tertiary 48 % (the contrast floor), `surfaceRaised` `#2F312F`, body 16, display 52, title 26. | 66 %, 54 %, `#1C201F`, 15, 56, 28. See `tokens.md`. |
| A6 | Hit targets | 44 pt box around a 40 pt circle. | Some circles are 36 (date bar, sheets). |
| A7 | Tab bar | `AppTab.tabs(structureV2:)`: Today, Sleep, Fitness, Nutrition, Insights behind `app.structure_v2`; without it Today, Sleep, Strain, Insights, Profile. | Only the five-tab form with Profile behind the avatar. |
| A8 | The phone computes no scores | Every figure on screen is served. | Several frames show figures no route serves (see section 3). They are placeholders until a request is answered. |

## 2. Frame by frame

### Onboarding

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `o1` Start, `o2` Willkommen, `o3` Anmelden | `Features/Auth` (`WelcomeView`, `CreateAccountView`, `LogInView`, `CheckInboxView`), `Design/LaunchStage` | exists | The app also has forgot and set password, account hints. |
| `o4` Ziel | — | not found | No goal step in `FirstRunStep`. |
| `o5` Über dich | `BodyDetailsFields`, step `aboutYou` | exists | |
| `o6` Apple Health | `HealthPermissionView`, step `health` | exists | "Not now" and the primer shipped in #181. |
| `o7` Uhr | `OnboardingTrackerSteps`, `TrackerPickerGrid`, steps `wear`, `trackerSetup` | exists | |
| `o8` Mitteilungen | step `notifications` | exists | RFT-192 PR 2 is open for this step. |
| `o9` Fertig | — | not found | |
| not in Figma | invite, consent, analytics opt-in | — | A1 |

### Today

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `t1` Heute | `Features/Today` (`TodayView`, `TodayTiles`, `TodayHeader`), `OrbitGauge`, `MyDay` | exists | Compare the order of blocks; the app has My Day and calibration states the frame lacks. |
| `t2` Erholung | `Features/Recovery` (`RecoveryRing`), `RecoveryScoreGuide` | exists | |
| `t3` Belastung | `Features/Strain` (`StrainView`, `StrainBoard`) | exists | The app's strain screen is the Fitness tab. Verify what Today's strain tile opens. |
| `t4` Warum | `RecoveryScoreGuide`, `ReadinessCopy` | differs | Verify which sheet explains the day's target. |
| `t5` Status setzen | — | not found | |
| `t6` Morgen-Check-in | `CheckinSheet`, `CheckinCard`, `CheckinHistoryView`, `SleepDial` | exists | Shipped in #180; the app has history and delete. |
| `t7` Schnell-Log | `QuickLogSheet`, `QuickLogAction` | differs | The app's actions: meal, barcode, workout, activity, journal, sleep. Compare with the frame's list. |

### Sleep

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `s1` Schlaf | `SleepView`, `SleepTiles`, `SleepModesLayout` | exists | |
| `s2` Nacht | `SleepHypnogramTile`, `HypnogramPlot`, `StageRow` | exists | |
| `s3` Heute Nacht | `SleepPlannerView`, `SleepBedtimeSection`, `SleepNeedSheet` | exists | |
| `s4` Schlaf-Verlauf | `SleepRangeSection` | exists | |

### Fitness

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `f1` Fitness | `StrainView`: board, `FitnessLoadSection`, `FitnessCardioSection`, `FitnessMusclesSection`, `TrainSection` | differs | The frame puts the muscle map first; the app's order is board, load, cardio, muscles, Train. The app has no figure, only rows. |
| `f2` Training starten | `Features/Train` (plans, `SessionView`), `Activities/SportPicker` | differs | The frame is a grid of sports. The app starts a strength session from a plan and adds other activities by hand. |
| `f3` Training läuft | `Train/Session` (`FocusedSessionView`, `SetRow`, `RestBar`) | differs | The frame is a live cardio screen with heart rate and pace. The app's live screen is the strength session. No live cardio recording was found. |
| `f4` Aktivität | `WorkoutDetailView`, `ActivityDetailView`, `SplitsTable` | exists | |
| `f5` Trainingslast | `FitnessLoadSection` | differs | A2 |
| `f6` Cardio-Fitness | `FitnessCardioSection` (VO₂ max with 7-day change, heart-rate recovery) | differs | The frame's "erwartet für dich" band is not served. |
| `f7`, `f7b`, `f8`, `f11` Muskelgruppen | `FitnessMusclesSection` (front and back rows) | differs | Same data, new form: the figure, the screen, filters, date bar. `muscle-map/ui.md`. |
| `f9`, `f13` muscle sheets | — | not found | New. |
| `f10` Muskuläre Last | `FitnessLoadSection`, the muscular part | differs | A2 |

### Nutrition

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `n1` Ernährung | `NutritionView`, `NutritionDayLayout`, `NutritionOverviewModel` | exists | The app also has `NutritionCoachingView` and net energy. |
| `n2` Mahlzeit loggen, `n12` Suchen, `n13` Lebensmittel | `NutritionFoodPicker`, `NutritionMealEditor`, `NutritionServingPreview` | exists | |
| `n3`–`n11` photo log | — | not found | New feature. No route in `API.md` takes a photo; it needs a platform design (consent, provider, storage) before any app work. |
| `n14` Tagesziele | `NutritionSettingsView` | exists | |

### Insights

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `i1` Insights | `InsightsView`, `InsightsLayout` (blocks: issue, attention, tile, age, behaviors, trends) | exists | |
| `i2` RYFT Age, `i3` So wird gerechnet | `Features/RyftAge` (`RyftAgeView`, `AgeHero`, `AgeMethodSheet`, `AgeLockedView`) | exists | The frame was drawn from the spec before the app's screen was built. Verify; where they differ, the app is the newer one. |
| `i4` Trend HRV | `TrendCard`, `TrendChart` | exists | |
| `i5` Wochenrückblick | — | not found | |
| `i6` Gewohnheiten | `Features/Journal` (`BehaviorsSection`, `JournalViews`) | exists | |
| `c1` Coach fragen | — | not found | The platform has a daily brief (RFT-170) and the flag `coach.enabled`; no chat. |

### Profile

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `p1` Profil | `ProfileView`, `ProfileLayout`, `ProfileRowList` | exists | |
| `p2` Du | `BodySettingsForms`, `ProfileIdentity`, `ProfileWeightPage` | exists | |
| `p3` Geräte und Sync | `DevicesAndSyncView`, `SyncDetailsView`, `TrackerDetailView`, direct connections | exists | |
| `p4` Mitteilungen | `NotificationSettingsView` | exists | |
| `p5` Datenschutz und Daten | `DataExport`, `AnalyticsOptInRow`, `SignInMethodsView` | exists | |
| `p6` RYFT Plus | rows in `ProfileRows`, `ProfileView` | differs | Verify what the app shows; no purchase flow was looked for. |
| `p7` Hilfe und Feedback | `ReportProblemView`, `LicensesView` | exists | |

## 3. Figures in the frames that no route serves

| Frame | Figure | Closest served field |
| --- | --- | --- |
| `f10` | a split of the muscular load by body region, contributions in points per session | none |
| `f6` | expected VO₂ max band for age and sex | none |
| `f5` | one combined weekly load | `training_load.cardio`, `.muscular` |
| `n3`–`n11` | recognised foods from a photo | none |
| `i5` | weekly review | none found |

## 4. Summary

- 61 frames. A counterpart exists for most of Today, Sleep, Nutrition, Insights and Profile.
- New work: the glass look for the whole app (decided, `tokens.md` → Glass), the muscle map (figure, screen,
  sheets), the photo log, "Coach fragen", the weekly review.
- Not found in the app: `o4`, `o9`, `t5`, `i5`, `c1`, `f9`, `f13`, `n3`–`n11`.
- Eight topics where the frames move (section 1).
