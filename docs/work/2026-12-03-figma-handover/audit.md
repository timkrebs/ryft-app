# Audit: the prototype against the app

The first pass used the app's source at `8c6eebf` and `../plattform/docs/API.md` at `85d6ccb`. The simulator audit in §5
checks the prototype against the captures indexed in `shots/index.md`. A counterpart can be a page, a sheet or inline
content with the same job.

Status: **matches** (the compared content agrees) · **differs** (the content, presentation or destination differs) ·
**not found** (no matching counterpart in the audited build) · **not in this build** (counterpart pending in a PR).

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
| `o1` Start | `Design/LaunchStage` | differs | Held launch animation in the capture, interactive landing screen in the frame → §5 |
| `o2` Willkommen | `Features/Auth` (`WelcomeView`) | differs | Account actions in the signed-out welcome, an introduction and one forward action in the frame → §5 |
| `o3` Anmelden | `Features/Auth` (`LogInView`) | differs | Email sign-in in the capture, account creation in the frame → §5 |
| `o4` Ziel | — | not found | Confirmed with `shots/index.md`: the frame asks for a goal and this build has no first-run goal step → §5 |
| `o5` Über dich | `BodyDetailsFields`, step `aboutYou` | differs | Inline body fields in the capture, grouped summary in the frame → §5 |
| `o6` Apple Health | `HealthPermissionView`, step `health` | differs | The hosted preview shows the permission primer shipped in #181 → §5 |
| `o7` Uhr | `OnboardingTrackerSteps`, `TrackerPickerGrid`, steps `wear`, `trackerSetup` | differs | Device grid in the capture, shorter list in the frame → §5 |
| `o8` Mitteilungen | step `notifications` (open PR #182) | not in this build | The step is not merged yet; the capture is Today's pre-prompt card and is not compared. Re-audit after #182 → §5 |
| `o9` Fertig | — | not found | Confirmed with `shots/index.md`: the frame is a separate finish screen and first run goes straight to Today → §5 |
| not in Figma | invite, consent, analytics opt-in | — | A1 |

### Today

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `t1` Heute | `Features/Today` (`TodayView`, `TodayTiles`, `TodayHeader`), `OrbitGauge`, `MyDay` | differs | Filled gauge with `recovery.checkin` off. Two tiles over a full-width strain tile and a visible My Day feed → §5 |
| `t2` Erholung | Insights tab | not found | Today's recovery tile opens Insights, as recorded in `shots/index.md`. This build has no standalone recovery detail as drawn → §5 |
| `t3` Belastung | `Features/Strain` (`StrainView`, `StrainBoard`) | differs | Today's strain tile opens the Fitness tab in `shots/index.md`. Figma draws a standalone strain detail → §5 |
| `t4` Warum | the Why sheet behind `today.recommendation` (open PR #184) | not in this build | The captured `RecoveryScoreGuide` has another job (how scores form). Re-audit after #184 → §5 |
| `t5` Status setzen | — | not found | Confirmed with `shots/index.md`. Figma shows a status picker and this build has no status-setting screen → §5 |
| `t6` Morgen-Check-in | `CheckinSheet`, `CheckinCard`, `CheckinHistoryView`, `SleepDial` | differs | `recovery.checkin` on. The form shows a sleep dial, numeric ratings and a soreness control → §5 |
| `t7` Schnell-Log | `QuickLogSheet`, `QuickLogAction` | differs | The sheet is titled `Schnell erfassen`. Meal and barcode are absent in this demo capture → §5 |

### Sleep

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `s1` Schlaf | `SleepView`, `SleepTiles`, `SleepModesLayout` | differs | The Day capture leads with duration and splits the hypnogram from the stage bars → §5 |
| `s2` Nacht | Sleep Day mode, scrolled to `SleepHypnogramTile` | differs | The night's content is inline on Sleep → Day; Figma draws it as its own page (Q21) → §5 |
| `s3` Heute Nacht | `SleepPlannerView`, `SleepBedtimeSection`, `SleepNeedSheet` | differs | The Sleep planner shows three bedtime options for a selected wake time → §5 |
| `s4` Schlaf-Verlauf | `SleepRangeSection` | differs | The Week capture leads with average sleep and a bedtime strip, with the duration chart lower down → §5 |

### Fitness

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `f1` Fitness | `StrainView`: board, `FitnessLoadSection`, `FitnessCardioSection`, `FitnessMusclesSection`, `TrainSection` | differs | The frame leads with the muscle map. The app leads with day strain. Today's strain tile opens this tab too (`t3`) → §5 |
| `f2` Training starten | Train start sheet | differs | Sport grid in the frame, strength-session choices in the captured sheet → §5 |
| `f3` Training läuft | — | not found | The frame shows a live run. `shots/index.md` records a focused strength session and no live cardio screen → §5 |
| `f4` Aktivität | `WorkoutDetailView` | differs | The frame puts summary metrics and the heart-rate trace before zones. The app leads with zones after the strain score → §5 |
| `f5` Trainingslast | `FitnessLoadSection` | differs | The app shows two inline load summaries where the frame gives load its own page (A2, Q32) → §5 |
| `f6` Cardio-Fitness | `FitnessCardioSection` | differs | The app shows VO₂ max and heart-rate recovery inline. The frame gives VO₂ max its own page (Q33) → §5 |
| `f7` Muskelgruppen · Muskelfrische | `FitnessMusclesSection` | differs | The frame's All state groups rows by freshness. The inline section groups them by front and back → §5 |
| `f7b` Muskelgruppen · Filter Ermüdet | `FitnessMusclesSection` | differs | `f7` capture copy. The frame filters to `Ermüdet`. The app shows the full list → §5 |
| `f8` Muskelgruppen · Muskuläre Belastung | `FitnessMusclesSection` | differs | `f7` capture copy. The frame shows seven-day set counts. The inline rows show freshness → §5 |
| `f9` Brust | — | not found | Confirmed with `shots/index.md`. The frame is a Brust sheet and the app's muscle rows open no detail → §5 |
| `f10` Muskuläre Belastung | `FitnessLoadSection`, the muscular part | differs | The same weekly summary is an inline ruler in Fitness and a gauge on its own page in the frame (Q32) → §5 |
| `f11` Muskelgruppen · Muskelfrische (weiblich) | `FitnessMusclesSection` | differs | `f7` capture copy. The frame shows the female figure. The app shows the same rows → §5 |
| `f13` Trizeps | — | not found | Confirmed with `shots/index.md`. The frame is a Trizeps sheet and the app's muscle rows open no detail → §5 |

### Nutrition

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `n1` Ernährung | `NutritionView`, `NutritionDayLayout`, `NutritionOverviewModel` | differs | The simulator Nutrition tab shows separate intake bars and meal groups. The frame uses a calorie summary and one meal card → §5 |
| `n2` Mahlzeit loggen | `NutritionFoodPicker` | differs | Search and barcode are inline in the empty picker captured via the breakfast add action. The frame puts those choices in a method sheet → §5 |
| `n3`–`n11` photo log | — | not found | Confirmed with `shots/index.md` and all nine frames. The photo-log flow has no app capture or photo-analysis route and is outside this brief pending a platform design → §5 |
| `n12` Suchen | `NutritionFoodPicker` | differs | The typed-query capture shows portion information and add circles. The frame uses reference amounts and chevrons → §5 |
| `n13` Lebensmittel | `NutritionServingPreview` | differs | The serving preview puts energy with the macros and shows measured portions. The frame leads with energy and includes a meal picker → §5 |
| `n14` Tagesziele | `NutritionSettingsView` | differs | The capture shows the daily nutrient targets form. The frame shows plan-derived targets and a breakdown → §5 |

### Insights

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `i1` Insights | `InsightsView`, `InsightsLayout` (blocks: issue, attention, tile, age, behaviors, trends) | differs | The capture has a segmented period control and stacked insights. The frame has separate period pills and a single insight card → §5 |
| `i2` RYFT Age | `Features/RyftAge` (`RyftAgeView`, `AgeHero`, `AgeLockedView`) | differs | Confirmed via the in-app Age link in `shots/index.md`. The interval bar, confidence card and weekly rows reflect the later Age spec following #169 → §5 |
| `i3` So wird gerechnet | `Features/RyftAge` (`AgeMethodSheet`) | differs | Confirmed via the method sheet in `shots/index.md`. The captured detents and grouped formula copy reflect the later Age spec following #169 → §5 |
| `i4` Trend HRV | `TrendCard`, `TrendChart` | differs | The HRV card expands inline on Insights. Figma gives the trend its own page (Q47) → §5 |
| `i5` Wochenrückblick | — | not found | Confirmed with `shots/index.md`. Figma shows a weekly summary and a suggestion to accept. This build has no weekly review → §5 |
| `i6` Gewohnheiten | `Features/Journal` (`BehaviorsSection`, `JournalViews`) | differs | Insights shows the habit effects inline with intervals and a locked state. Figma gives them a page (Q49) → §5 |
| `c1` Coach fragen | — | not found | Confirmed with `shots/index.md`. Figma shows a chat composer and replies. The daily brief and Nutrition coaching have other jobs → §5 |

### Profile

| Frames | App | Status | Note |
| --- | --- | --- | --- |
| `p1` Profil | `ProfileView`, `ProfileLayout`, `ProfileRowList` | differs | Profile opens as a sheet from the header avatar with `app.structure_v2`. The app groups its rows under section headings → §5 |
| `p2` Du | `BodySettingsForms`, `ProfileIdentity`, `ProfileWeightPage` | differs | The captured body settings include maximum heart rate and base sleep need. The frame groups goal and body data → §5 |
| `p3` Geräte und Sync | `DevicesAndSyncView`, `SyncDetailsView`, `TrackerDetailView`, direct connections | differs | The app leads with tracker checks. The frame leads with Apple Health and puts sync last → §5 |
| `p4` Mitteilungen | `NotificationSettingsView` | differs | The capture shows rollout availability, a journal reminder and scoring or sync notices. The frame shows a different switch list → §5 |
| `p5` Datenschutz und Daten | `DataExport`, `AnalyticsOptInRow`, `SignInMethodsView` | differs | Demo mode shows only `Deine Daten`. Consent and analytics need a real account per `shots/index.md` → §5 |
| `p6` RYFT Plus | — | not found | Confirmed with `shots/index.md`. The frame shows a Plus offer. The Profile row stays hidden until StoreKit ships (Q59) → §5 |
| `p7` Hilfe und Feedback | the Profile row, which opens `ReportProblemView` directly | differs | Same row and job; Figma puts a help menu between the row and the report form, the app has no menu (Q60) → §5 |

## 3. Figures in the frames that no route serves

| Frame | Figure | Closest served field |
| --- | --- | --- |
| `f10` | a split of the muscular load by body region, contributions in points per session | none |
| `f6` | expected VO₂ max band for age and sex | none |
| `f5` | one combined weekly load | `training_load.cardio`, `.muscular` |
| `n3`–`n11` | recognised foods from a photo | none |
| `i4` | numerical bounds of the usual HRV range and the change versus the preceding window | `Trend.baseline`, `.avg`, `.min`, `.max` |
| `i5` | weekly review | none found |
| `i6` | habit effects in HRV milliseconds or sleep minutes | `BehaviorImpact.hrv_pct`, `.sleep_performance` |

## 4. Summary

- 61 frames: 40 compared with a counterpart (all differ in something; none matches as a whole), 19 not found (`o4`,
  `o9`, `t2`, `t5`, `f3`, `f9`, `f13`, `n3`–`n11`, `i5`, `c1`, `p6`), 2 not in this build because their counterpart is
  in an open PR (`o8` in #182, `t4` in #184). No "verify" is left.
- §5 records 32 changes for the app and 53 for Figma, shared ones once in §5.0. §7 lists the Figma side by frame,
  with the settled changes from §1.
- 60 open questions in §6.
- How the entries were checked and corrected: `review.md`.

## 5. On the simulator (step 1, 2026-12-04)

Each frame compared with its capture in `shots/` (iPhone 16, 393 × 852, German, demo data). Decisions follow `brief.md`'s order; the rule's number is in brackets.

### 5.0 Across all frames

- **Glass:** The neutral background light and translucent cards are shared. See `tokens.md` → Glass.
- **Type and muted colours:** See A5 and the settled mappings in `tokens.md` → Who moves.
- **First-run headers (`o5`–`o7`):** Figma shows a back circle beside the progress strip. The captures show the RYFT wordmark at the top, with a labelled progress strip below it on `o6`. See A1 for account-specific steps and progress and Q5 for Back.
- **State (`o5`, `o7`):** Figma: `Weiter` is the only footer action · App: `Überspringen` sits below `Weiter`. **Figma moves (2)**: retain the visible option to leave body or device details unset.
- **Words (`o6`):** Figma: `Später` · App: `Jetzt nicht`. **Figma moves (5)**: use the catalog's label for deferring the Apple Health prompt.
- **Tab bar (`t1`, `s1`, `f1`, `n1`, `i1`):** See A7 for the tab sets. Figma: `Insights` · App: `Erkenntnisse`. **Figma moves (5)**: use the catalog's German tab name and the same wording in the `i1` header.
- **Tab bar on detail pages (`n13`, `n14`, `i2`):** The captures keep the tab bar. The frames show Back without a tab bar. See Q31 for workout detail and Q43 for these pages.
- **Sheet header (`t6`, `t7`, `f2`, `p1`):** Figma: left-aligned title and a trailing close circle · App: the first three centre the title and put close on the left. Profile aligns its title left and uses `Fertig` on the right. **App moves (6)**: use the frame's shared header treatment with the hit area in A6.
- **Sleep navigation (`s1`–`s4`):** The captures share Sleep's mode picker, with the planner label clipped at the captured width. See Q21 for the choice between modes and separate screens.
- **Profile navigation (`p1`–`p5`, `p7`):** With `app.structure_v2`, the header avatar opens Profile as a sheet. The captured subpages stay inside it and keep its grabber. See A7 for the root navigation variants.

### o1 Start

Captures: [o1.png](shots/o1.png).

- Figma shows a monochrome orbit with a wordmark, tagline and account actions. The held launch capture has the larger orbit in metric colours on its own. See Q1 for the entry screens.
- **Matches:** Dark ground and a centred RYFT orbit.

### o2 Willkommen

Captures: [o2.png](shots/o2.png), signed out in the debug build.

- **Hierarchy:** Figma: three introductory items sit flush in one divided group · App: open gaps separate the three metric rows. **App moves (6)**: group the three introductory rows in one list.
- Figma leads with a left-aligned introduction and ends in `Weiter`. The app leads with the RYFT lockup and ends in account actions and footer links. See Q1 for the entry flow and Q2 for the introductory content.
- A1 covers the first-run gates and progress.
- **Matches:** Three icon-led rows, each with a heading and supporting text.

### o3 Anmelden

Captures: [o3.png](shots/o3.png).

- **Words:** Figma: `Konto anlegen` · App: `Konto erstellen` for the account-creation action in [o2.png](shots/o2.png). **Figma moves (5)**: use the catalog's account-creation wording.
- Figma offers Apple and Google under account creation, with a legal note. The captured email sign-in shows email and password fields, a reset link and a disabled `Anmelden` button. See Q3 for the screen's job and Q4 for Google.
- A1 covers first-run consent and progress.
- **Matches:** Dark form styling and a circular back control in the same position.

### o4 Ziel

No capture: `shots/index.md` records that the app has no first-run goal step. **Not found.** See A1.

### o5 Über dich

Captures: [o5.png](shots/o5.png), first-run step preview.

- **Hierarchy:** Figma: one divided block for the body fields · App: separate birth-year, sex and weight controls. **App moves (6)**: group the shared fields in one form block.
- **Words:** Figma: a general explanation about energy needs, cardio fitness and RYFT Age · App: specific explanations of why it asks for birth year and sex, including that it keeps only the year. **Figma moves (2)**: retain those field-specific data disclosures.
- Figma shows the field values as rows with chevrons, including `Größe`. The app shows a year wheel, sex choices and a weight field. See Q6 for the editors and Q7 for height.
- Header and skip: see §5.0.
- **Matches:** `Über dich`, the order of the three shared fields and `Weiter` as the primary action.

### o6 Apple Health

Captures: [o6.png](shots/o6.png), hosted Health permission preview.

- **Layout:** Figma: the title follows the header and the heart appears in the list · App: a large heart badge separates the header from the title. **App moves (6)**: place the heart with the data explanation so the title follows the header.
- **State:** Figma: five switches shown on above `Zugriff erlauben` · App: a data primer with `Weiter` and a defer action. **Figma moves (2)**: keep the primer separate from the permission choice.
- **Words:** Figma: RYFT reads what you allow and writes nothing back · App: it writes only when saving strength workouts is enabled, and explains that reads go to the RYFT account. **Figma moves (2)**: disclose the conditional write access and where the data goes.
- Header and defer label: see §5.0.
- **Matches:** `Apple Health verbinden`, one card about health data and stacked primary and defer actions.

### o7 Uhr

Captures: [o7.png](shots/o7.png), device selection preview.

- **Layout:** Figma: one column of divided device rows · App: a two-column grid of individual tiles for the visible brands. **App moves (6)**: use a grouped list for the device choices.
- **Words:** Figma: `Was trägst du?` and a line about adapting the analysis · App: `Welches Gerät trägst du?` and a line about finding available sync options. **Figma moves (5)**: use the catalog's device title and sync explanation.
- **Words:** Figma: Garmin carries the subtitle `über Apple Health` · App: Garmin has no route subtitle and the intro says selection shows available sync options. **Figma moves (1)**: let `GET /v1/me/connections` availability determine the sync route.
- Figma shows four choices and Apple Watch selected with `Weiter` active. The app shows more brands, with no visible choice selected and `Weiter` disabled. See Q8 for the choices and Q9 for the frame's selection state.
- Header and skip: see §5.0.
- **Matches:** Device icons, trailing selection indicators and a bottom `Weiter` pill.

### o8 Mitteilungen

Captures: [o8.png](shots/o8.png), hosted preview of the Today push pre-prompt. This build has no in-app capture of the first-run notifications step.

- **Not compared.** The frame's counterpart, the first-run notifications step, is in the open PR #182
  (`feat/first-run-beta-2`) and not in this build. The capture is a different component (Today's pre-prompt card), so
  its words and layout say nothing about the step. Compare `o8` again once #182 is merged. (Corrected in review, see
  `review.md`.)
- Figma's `Wochenrückblick` switch belongs to the weekly review, which no route serves (§3, `i5`); see Q10.

### o9 Fertig

No capture: `shots/index.md` records that first run ends on Today without a separate finish step. **Not found.** See A1.

### t1 Heute

Captures: [t1.png](shots/t1.png), [t1-2.png](shots/t1-2.png). The capture has `recovery.checkin` off so the readiness gauge and recovery tile are filled.

- **Type:** Figma: a solid readiness numeral with its label inside the orbit · App: dot numeral inside the orbit with the label below. **App moves (6)**: use the existing display role and place the label with the numeral. See A5 for the size.
- **Words:** Figma: `Bereitschaft` · App: `Tagesform`. **Figma moves (5)**: use the catalog's label for readiness.
- **Layout:** Figma: three compact orbit rings with smooth tracks · App: a larger orbit with ticked tracks on the outer and inner rings. **App moves (6)**: use the compact, smooth tracks for the same three rings.
- **Layout:** Figma: three equal metric tiles on one row · App: two tiles above a full-width strain tile. **App moves (6)**: put the shared tiles in one row using the settled spacing tokens and let them reflow at larger text sizes.
- **State:** Figma: a personalised range under `Ziel-Belastung` · App: a strain ruler marked `moderat`. **Figma moves (1)**: show a target only when the server returns `strain_target` and label the fixed moderate range as a band when used.
- The Today header, the separate readiness ruler, the sleep tile's headline metric and the recommendation card are in Q11–Q14. Status is in Q17.
- Glass and tab bar: see §5.0.
- **Matches:** RYFT wordmark, quick log and profile controls, three metric-coloured rings and recovery, sleep and strain tiles in that order.

### t2 Erholung

Captures: [t2.png](shots/t2.png), [t2-2.png](shots/t2-2.png).

- **Not compared.** The recovery tile opens the Insights tab, the same screen as `i1` in `shots/index.md`. The prototype frame is a dedicated recovery detail. See Q15.

### t3 Belastung

Captures: [t3.png](shots/t3.png).

- **Not compared.** The strain tile opens the Fitness tab, the same screen as `f1` in `shots/index.md`. The prototype frame is a dedicated strain detail. See Q16.

### t4 Warum

Captures: [t4.png](shots/t4.png).

- **Not compared.** The Today link opens the pushed `RecoveryScoreGuide` page. It explains how the day's scores are formed. The prototype sheet explains why today's recommendation was made. See Q14.
- The frame's real counterpart is the Why sheet behind `today.recommendation` in the open PR #184 (RFT-171), with the
  coach brief card that `t1`'s `Aufbauen` card draws (components in #183). Compare `t4` and that card once #184 is
  merged. (Added in review.)
- Training load and figures: see A2 and A8.

### t5 Status setzen

No capture: `shots/index.md` records that this build has no status-setting screen. **Not found.** See Q17.

### t6 Morgen-Check-in

Captures: [t6.png](shots/t6.png), with `recovery.checkin` on and the sheet at its large detent. The image ends at the soreness control.

- **Layout:** Figma: a bottom `Speichern` pill · App: `Speichern` in the header. **App moves (6)**: place the save action in the footer and retain validation.
- **State:** Figma: four sleep-quality choices and three freshness choices, with selected chips · App: two unselected 1–10 scales and a visible soreness control. **Figma moves (1)**: keep both required rating scales and the required soreness input in the check-in contract.
- **Words:** Figma: `Wie hast du geschlafen?` and `Wie fühlst du dich?` · App: `Wie gut hast du geschlafen?` and `Wie erholt fühlst du dich?`. **Figma moves (5)**: use the catalog's two rating prompts for this form.
- Figma has two time rows and the app has a sleep dial. See Q18 for the editor. Save is active with the frame's selections and disabled with the capture's unset ratings. See Q19 for the initial state. Figma shows an estimate note. The app capture ends at the soreness control, so any note below it is outside the comparison.
- Sheet header and glass: see §5.0.
- **Matches:** `Morgen-Check-in` in a sheet, sleep timing before the two ratings and a visible save action.

### t7 Schnell-Log

Captures: [t7.png](shots/t7.png). `shots/index.md` records that meal and barcode are absent in the Today demo, so those entries cannot be compared here.

- **Words:** Figma: `Schnell-Log` · App: `Schnell erfassen`. **Figma moves (5)**: use the catalog's quick-log title.
- The frame lists check-in, weight and status. The capture lists activity, journal and sleep logging alongside training. See Q20 for shortcuts and Q17 for status. Photo logging is covered in §2, Nutrition.
- Sheet header and glass: see §5.0.
- **Matches:** A sheet with one grouped, icon-led list, trailing chevrons and `Training starten`.

### s1 Schlaf

Captures: [s1.png](shots/s1.png), [s1-2.png](shots/s1-2.png), Sleep Day mode.

- **Hierarchy:** Figma: share of sleep need leads in the violet card and duration supports it · App: duration leads as a dot numeral and share of need sits below it. **App moves (6)**: put sleep performance first in the sleep-coloured card and keep duration as supporting text.
- **Layout:** Figma: a discrete stage timeline with clock labels · App: a continuous stepped trace with stage names along the side. **App moves (6)**: draw the served sleep segments on a time axis and keep the stages readable.
- **Hierarchy:** Figma: the stage duration bars sit with the timeline in a neutral card · App: the timeline has a violet card and the bars sit in a separate card below the sleep metrics. **App moves (6)**: group the timeline and stage breakdown in one card.
- **Words:** Figma: `Leicht` and `Tief` · App: `Leichtschlaf` and `Tiefschlaf`. **Figma moves (5)**: use the catalog's stage labels.
- See Q21 for the mode picker and links to planner, history and check-in, and Q22 for the visible extra Day metrics.
- Glass and tab bar: see §5.0.
- **Matches:** A last-night summary above a violet-accented stage plot, with four named stages, time asleep and sleep need.

### s2 Nacht

Captures: [s2.png](shots/s2.png), [s2-2.png](shots/s2-2.png).

The app has no separate night page; the night's content is on Sleep → Day, and the two captures are that screen
scrolled to the stages. Compared as content; whether it becomes its own page is Q21. (Corrected in review: Codex had
written "not compared", see `review.md`.)

- The timeline and stage breakdown share the layout move in `s1`. Figma puts `Wach` first. The inline breakdown
  puts it last and includes percentages.
- **Words:** Figma: `Phasen`, `Eingeschlafen`, `Aufgewacht` · App: `Schlafphasen`, `Schlafenszeit`, `Aufstehzeit`.
  **Figma moves (5)**: use the catalog's labels and the shared stage names from `s1`.
- **Hierarchy:** Figma: the night's numeral is sleep performance (`84`) on a 0–100 ruler · App: duration with "94 %
  deines Bedarfs" and a 0–10 h ruler. Same choice as `s1` and Q13.
- Figma's `In der Nacht` tiles (resting heart rate low, HRV night mean, respiratory rate, time to fall asleep) and the
  `Schlafmitte` row differ from the app's tiles (regularity, sleep debt, efficiency, restorative) and rows (time in
  bed, actual). Whether the night's route serves those four values is not visible in either image; see Q26.
- The capture shows times as `10:50 PM` under the German locale where the frame has `23:02`. Not counted: it may come
  from the simulator's region; check on a German device (`review.md`).
- **Matches:** four named stages with durations, the violet stage colour, the sleep-need row with its explanation.

### s3 Heute Nacht

Captures: [s3.png](shots/s3.png), Sleep planner mode.

- **State:** Figma: one recommended bedtime window · App: three bedtimes tied to 100%, 85% and 70% of sleep need for the chosen wake time. **Figma moves (1)**: use the three bedtimes served by `GET /v1/sleep/plan`.
- **Words:** Figma: the strain contribution is annotated with a training target · App: the explanation names today's strain and sleep debt. **Figma moves (1)**: explain that the planner uses today's strain so far, as specified by `SleepPlan.basis`.
- The frame shows an inline need breakdown and a single reminder switch. The capture has a setup action, a wake-time control and rows for the need explanation and sleep settings. See Q23 and Q24. Only the visible planner state is covered.
- Glass and Sleep navigation: see §5.0.
- **Matches:** `Heute Nacht` and suggested bedtimes tied to sleep need.

### s4 Schlaf-Verlauf

Captures: [s4.png](shots/s4.png), Sleep Week mode. The duration chart is partly below the tab bar.

- **State:** Figma: a selected 14-day period alongside 7 and 30 days · App: Week selected with Month also available. **Figma moves (1)**: use the Week and Month windows served by `GET /v1/sleep`.
- **State:** Figma: a minute-valued midpoint spread and earliest and latest midpoints · App: a `Regelmäßigkeit` score and a bedtime and wake-time strip. **Figma moves (1)**: use the served range consistency and bedtimes because the range response has no midpoint summary.
- **State:** Figma: the duration chart includes mean sleep need · App: the visible chart header shows mean sleep duration. **Figma moves (1)**: use the served average duration because the range response has no average need.
- **Hierarchy:** Figma: the duration chart leads the history · App: it follows the average, bedtime strip and summary tiles. **App moves (6)**: bring the duration chart to the top of the history content. See Q25 for the app's other blocks and the detail in the bars.
- Glass and Sleep navigation: see §5.0.
- **Matches:** A selected period, violet bars for nightly duration, mean duration and a regularity summary.

### f1 Fitness

Captures: [f1.png](shots/f1.png), [f1-2.png](shots/f1-2.png), [f1-3.png](shots/f1-3.png), and
[f7-3.png](shots/f7-3.png) for Train and activities farther down the same tab. [t3.png](shots/t3.png) shows the
same Fitness screen reached from Today's strain tile. See Q16 for that destination.

- **Layout:** Figma: a solid strain numeral and a ruler share a strain-blue tile · App: a dot numeral and a ruler sit above a blue zones card. **App moves (6)**: group the day's strain in the strain-blue tile and use the existing solid number role.
- **Layout:** Figma: activity rows share a divided card · App: each activity has its own rounded tile. **App moves (6)**: group the rows in a single card.
- **Hierarchy:** Figma: cardio fitness follows activities · App: cardio fitness comes before muscles and Train. **App moves (6)**: put cardio fitness after the activity list. See `f6` for its title and detail.
- **State:** Figma: the strain tile gives points remaining to the target · App: the ruler labels the moderate band. **Figma moves (1)**: the day route has no remaining-strain field. See `t1` for when the target range appears.
- Muscle map and its placement: see A3 and `muscle-map/ui.md` §0 and §5. Weekly load: see A2.
- The date strip, heart-rate zones, steps, active energy, plan and history entries are visible in Fitness. See Q27 for their placement.
- The `Heute: Aufbauen` row has the job of the coach brief card and Why sheet (open PRs #183/#184, RFT-171). See Q28 for its placement on Fitness.
- Glass and tab bar: see §5.0.
- **Matches:** Fitness header with quick log and profile controls, strain on a tick ruler, the light `Training starten` pill, and icon-led activity rows with strain where available.

### f2 Training starten

Captures: [f2.png](shots/f2.png), the sheet opened from `Training starten` on Fitness.

- The frame opens to a two-column sport grid, with a note about starting on Apple Watch. The captured sheet opens partway up and shows a highlighted choice from today's strength plan, followed by repeat, plan-day and empty-session choices. See Q29 for the start flow.
- Sheet header and glass: see §5.0.
- **Matches:** `Training starten` in a sheet with a grabber, close control and icon-led start choices.

### f3 Training läuft

Captures: [f3.png](shots/f3.png), a focused strength session.

- **Not compared.** The frame shows a live run with heart rate, distance and pace. `shots/index.md` records that the captured component is the focused strength session and this build has no live cardio screen. See Q29.

### f4 Aktivität

Captures: [f4.png](shots/f4.png), [f4-2.png](shots/f4-2.png), the detail of a run.

- **Layout:** Figma: the left-aligned strain summary includes duration and distance, with the date below · App: the date sits with the centred title, and duration and distance are in the tiles. **App moves (6)**: group the date, duration and distance with the strain numeral.
- **Hierarchy:** Figma: the metric tiles and heart-rate trace come before the zone breakdown · App: zones lead after the strain ruler and the trace follows the tiles. **App moves (6)**: place the heart-rate trace before the zone breakdown.
- **Layout:** Figma: zones run from 1 to 5 with continuous bars · App: zones run from 5 to 1 with segmented bars. **App moves (6)**: use ascending rows and continuous bars for the same zone totals.
- **Colour:** Figma: the heart-rate trace is strain blue · App: it is white. **App moves (6)**: use the existing strain colour for the trace.
- **Words:** Figma: `Ø Herzfrequenz`, `Maximal`, `Zeit in den Zonen` · App: `Durchschnittliche Herzfrequenz`, `Maximale Herzfrequenz`, `Herzfrequenzzonen`. **Figma moves (5)**: use the catalog's labels for the workout metrics.
- **State:** Figma: a `Tempo` tile in min/km · App: the summary shows duration and distance. **Figma moves (1)**: `GET /v1/workouts/{id}` has no pace field.
- **State:** Figma: the `Wirkung` row quantifies what the workout counts towards the day's target · App: the workout has a strain score against a moderate band. **Figma moves (1)**: the API serves the workout score and the daily target separately, without an additive contribution. See `f1` for the remaining-points label.
- See Q30 for the workout ruler, TRIMP, effort rating and chart annotations, and Q31 for navigation.
- Glass: see §5.0.
- **Matches:** Circular Back, a dot numeral for strain, a two-column metric grid, a heart-rate trace, five zone durations and source attribution.

### f5 Trainingslast

Captures: [f5.png](shots/f5.png), Fitness scrolled to training load.

Figma gives training load its own page. Fitness shows the same subject inline in two cards. See Q32 for the page
and history.

- **Colour:** Figma: blue ticks mark the band on the ruler · App: lighter neutral ticks mark each band. **App moves (6)**: use the existing strain colour for band ticks and keep the range in text.
- **Words:** Figma: `Trainingslast` · App: `Trainingsbelastung`. **Figma moves (5)**: use the catalog's training-load label.
- **State:** Figma: the history note promises markers for weekly jumps above 30% · App: the load section explains the optimal band as a training guide. **Figma moves (1)**: the load contract has no 30% jump marker.
- The frame gives the acute and chronic values their own tiles below the history. The app leads each card with the acute value and shows the ratio to the weekly average underneath. See Q32.
- One combined load and its `üblich` band: see A2 and §3.
- Glass: see §5.0.
- **Matches:** A weekly load numeral and a tick ruler with a bright needle and a marked band.

### f6 Cardio-Fitness

Captures: [f6.png](shots/f6.png), Fitness scrolled to cardio fitness.

- **Words:** Figma: `Cardio-Fitness` · App: `Ausdauerfitness`. **Figma moves (5)**: use the catalog's section title, including the entry on `f1`.
- **Words:** Figma: the source row attributes the estimate to a specific watch · App: the tile calls it the latest estimate from Apple Health in the last 30 days. **Figma moves (1)**: the Fitness field identifies no device for that reading.
- Expected band: see A8 and §3. The RYFT Age contract can supply one expected VO₂ max value and a years contribution when available. That Age work is covered by #169.
- The frame leads with VO₂ max and a 90-day plot. The inline section gives VO₂ max and heart-rate recovery parallel tiles, with a seven-day VO₂ max change. See Q33 for the page and history and Q34 for the RYFT Age link.
- Glass: see §5.0.
- **Matches:** VO₂ max as a number and supporting text about where the estimate comes from.

### f7 Muskelgruppen · Muskelfrische

Captures: [f7.png](shots/f7.png), [f7-2.png](shots/f7-2.png), [f7-3.png](shots/f7-3.png), the inline muscle section.

- **Words:** Figma: `Lat`, `Quadrizeps`, `Beinbeuger`, `Bauch`, `Trapez`, `Gesäß` · App: `Breiter Rückenmuskel`, `Vorderer Oberschenkel`, `Hinterer Oberschenkel`, `Bauchmuskulatur`, `Trapezmuskel`, `Gesäßmuskulatur`. **Figma moves (5)**: use the catalog's labels for the shared muscles. For the shoulder groups, see A3.
- Figma has the figure, tabs, filter and date controls, with a freshness list and set counts. The app has two inline groups, front and back, with one row per muscle. See `muscle-map/ui.md` §0 and §5.
- Glass: see §5.0.
- **Matches:** The three named freshness states, muscle names with scores, and the explanation that freshness is estimated from logged sets.

### f7b Muskelgruppen · Filter Ermüdet

Captures: [f7b.png](shots/f7b.png), [f7b-2.png](shots/f7b-2.png), [f7b-3.png](shots/f7b-3.png), byte copies of the `f7` captures.

- The frame selects `Ermüdet` and shows only Brust and Trizeps. The capture still shows the full list. Filtering and figure treatment: see `muscle-map/ui.md` §5.
- Glass: see §5.0.
- **Matches:** Brust and Trizeps both carry the `Ermüdet` state and a freshness score.

### f8 Muskelgruppen · Muskuläre Belastung

Captures: [f8.png](shots/f8.png), [f8-2.png](shots/f8-2.png), [f8-3.png](shots/f8-3.png), byte copies of the `f7` captures.

- The frame selects the load tab, puts an optimal-band summary above the list and ranks rows by seven-day sets. The app keeps the rows in anatomical groups and shows freshness. See `muscle-map/ui.md` §5 for this mode, `f7` for the shared muscle labels, and `f10` for the inline load summary.
- Glass: see §5.0.
- **Matches:** Named muscle rows with freshness state words.

### f9 Brust

No capture: `shots/index.md` records that tapping a muscle row opens no detail. **Not found.** The frame shows a
Brust sheet. See `muscle-map/ui.md` §5.

### f10 Muskuläre Belastung

Captures: [f10.png](shots/f10.png), [f10-2.png](shots/f10-2.png), Fitness scrolled to the load section. The inline
muscular card is the counterpart. See Q32 for the page and history.

- **Layout:** Figma: an arc surrounds the load value in a strain-blue card · App: a horizontal tick ruler sits in a neutral card. **App moves (6)**: use the radial summary with the existing strain colour and keep the band and state in text.
- **Words:** Figma: the confidence note attributes the estimate to activity type, duration and pulse · App: the muscular card sits alongside a separate cardio card under the training-load explanation. **Figma moves (1)**: muscular load comes from completed strength sessions.
- The muscular part and its optimal band: see A2. Regional percentages and the ranked contributions as drawn: see A8 and §3. The workout contract serves muscular points only for an attached strength session.
- Glass: see §5.0.
- **Matches:** A seven-day muscular load value, a marked optimal band, a state word and copy describing the band as a training guide.

### f11 Muskelgruppen · Muskelfrische (weiblich)

Captures: [f11.png](shots/f11.png), [f11-2.png](shots/f11-2.png), [f11-3.png](shots/f11-3.png), byte copies of the `f7` captures.

- The frame uses the female figure. The capture shows the same inline muscle rows with no figure or switch. See `muscle-map/ui.md` §0 and §5 for the profile-driven figure and `f7` for the shared labels.
- Glass: see §5.0.
- **Matches:** The same three freshness states on muscle entries.

### f13 Trizeps

No capture: `shots/index.md` records that tapping a muscle row opens no detail. **Not found.** The frame shows a
Trizeps sheet. See `muscle-map/ui.md` §5.

### n1 Ernährung

Captures: [n1.png](shots/n1.png), the simulator Nutrition tab with fixture data. The capture ends at the dinner heading.

- **Type:** Figma: a large energy total with the goal beside it · App: energy is the first of four equal-weight progress rows. **App moves (6)**: give energy the leading number role with the existing type scale.
- **Hierarchy:** Figma: breakfast and the lunch add action share a divided card · App: breakfast and lunch have separate cards. **App moves (6)**: group the shared meal rows while retaining their headings and actions.
- **State:** Figma: the intake headline reads as a full total · App: the energy row shows `Teilwert`. **Figma moves (1)**: show the partial state when `GET /v1/nutrition/daily` marks the logged subtotal as incomplete.
- The app has a date strip and intake detail link. The frame has a compact macro summary. See Q35 for the date strip and progress detail, Q36 for the logging entry and Q37 for the advice row and assessment. The goals entry falls outside this capture. See `n14` for the form.
- Glass and tab bar: see §5.0.
- **Matches:** `Ernährung` header with quick log and profile, intake against an energy goal, protein, carbs and fat, and meal-specific entries.

### n2 Mahlzeit loggen

Captures: [n2.png](shots/n2.png), the empty food picker opened from the breakfast add row.

- The frame groups search and barcode in a sheet. The app exposes both at the top of the pushed picker as a search field and a barcode button. The method sheet itself is **not compared** as a sheet because the capture opens the picker directly. See Q36 for the route into logging and Q38 for the search, barcode and recents placement.
- The frame includes a photo action and recognition note. The picker shows `Privates Lebensmittel anlegen`. Photo logging is outside this brief. See `n3`–`n11`.
- **Matches:** Search and barcode as ways into food selection.

### n3–n11 Photo log

No capture: `shots/index.md` records no photo capture, import or analysis flow in this build. **Not found.** The nine
frames show photo consent (`n3`), camera (`n4`), food recognition and amount estimation (`n5`, `n6`), review and
editing (`n7`–`n9`), a photo meal saved to the diary (`n10`), and recognition failure (`n11`). The meal API accepts
photo provenance for reviewed items and has no photo submission or recognition route. The brief leaves this flow
outside scope until a platform design exists. See §3.

### n12 Suchen

Captures: [n12.png](shots/n12.png), the same picker with a query and results.

- **Spacing:** Figma: the search field sits closer to the pushed title · App: a larger gap separates the title and search row. **App moves (6)**: bring the search row up to the frame's position.
- **Words:** Figma: `Lebensmittel suchen` as the page title · App: `Lebensmittel hinzufügen`. **Figma moves (5)**: use the catalog's food picker title.
- The frame has result filters, a catalog note and reference quantities with energy on the trailing edge. The app puts the portion and energy below each name and gives the trailing edge to an add circle. See Q38 for filters and search actions and Q39 for the result rows.
- Glass: see §5.0.
- **Matches:** Back, a search field, and a single divided list of food names with quantities and energy.

### n13 Lebensmittel

Captures: [n13.png](shots/n13.png), [n13-2.png](shots/n13-2.png), the selected food's serving preview.

- **Hierarchy:** Figma: selected-amount energy is the headline above the quantity controls · App: it is the first row in `Für diese Menge`. **App moves (6)**: lead with the served energy for the selected amount when available.
- **Layout:** Figma: the current quantity is centred between minus and plus · App: it is grouped with the minus button. **App moves (6)**: centre the quantity between the controls.
- **Words:** Figma: `Hinzufügen` · App: `Zur Mahlzeit hinzufügen`. **Figma moves (5)**: use the catalog's add-to-meal action.
- The prototype puts unit chips under the stepper and lets the user choose a meal here. The app has measured portion choices and multipliers above the stepper. It also shows catalog reference values and a problem-report action below Add. See Q40–Q42. Both nutrient lists depend on the selected food.
- Glass and detail tab bar: see §5.0.
- **Matches:** Food name in the header, quantity controls, a group of selected-amount nutrients and a light Add pill.

### n14 Tagesziele

Captures: [n14.png](shots/n14.png), the form reached from Nutrition settings. The capture ends partway through the form.

- **Words:** Figma: `Tagesziele` · App: `Tägliche Nährstoffziele`. **Figma moves (5)**: use the catalog's title for the daily targets form.
- **State:** Figma: the energy target has a day-over-day explanation and a calculation split into resting, everyday and training energy · App: a form of user-entered targets. **Figma moves (1)**: the goals route serves saved targets and no prescription, three-part calculation or reason for a change.
- The frame ties the macros and the goal row to planned training. The app has fields for energy, macros and more nutrients. The separate gated coaching contract serves plan targets and estimated exercise energy, and its goal profile serves the goal and race date. See Q44 for whether those belong on a separate page.
- Glass and detail tab bar: see §5.0.
- **Matches:** Back, daily energy and the three macro targets in the same order.

### i1 Insights

Captures: [i1.png](shots/i1.png), [i1-2.png](shots/i1-2.png). The captures reach the habits list. The frame's trend
rows are below the captured area.

- **Layout:** Figma: separate period pills · App: the same three periods share one segmented track. **App moves (6)**: use separate pills with the existing control tokens and hit areas.
- **Layout:** Figma: one featured insight as a sleep-coloured glow card, with no severity line or dismiss control ·
  App: a stack of neutral and glow cards, each with a severity line, a link and a dismiss control. See Q45. The
  frame's insight text ("earlier nights, calmer mornings") is sample content: which insights appear is
  `GET /v1/insights`'s job, so it is not a difference. (Corrected in review: Codex had moved Figma by rule 1 for the
  sample text.)
- The frame's habit rows use short summaries with chevrons. The app shows effects and intervals inline. See `i6` and Q46.
- The RYFT Age entry follows the insights and precedes habits in both. The frame places the age beside its comparison sentence with confidence and range beneath. The app puts calendar age beside the value and the comparison sentence below the range, as in the later Age spec following #169. The weekly review row is outside the brief. See §3 and `i5`.
- Glass, header wording and tab bar: see §5.0. Training load in the frame's trend list: see A2.
- **Matches:** Period choices, insight content above the RYFT Age card and a grouped habits section below it.

### i2 RYFT Age

Captures: [i2.png](shots/i2.png), [i2-2.png](shots/i2-2.png), [i2-3.png](shots/i2-3.png), the in-app `ok` state.
The images end in the weekly list. The lower method row and page footer are outside the comparison.

- #169 holds the initial spec and primitives. The capture follows the later implementation spec (`d98a2447`, included with #171). The frame's tick ruler, signed row bars and history chart with a calendar-age line are earlier treatments. The later spec shows the interval band with a calendar-age tick, quality marks beside contribution rows, and a line with dated history rows. The capture also shows the later spec's grouped confidence and trend cards, with calendar age beside the main numeral and both labels below.
- **State:** Figma: the confidence summary counts six measured inputs · App: the confidence card counts measured, estimated and missing among four named inputs. **Figma moves (1)**: VO₂ max and sleep regularity contribute years and are outside the contract's confidence calculation.
- **State:** Figma: an absolute 28-day age alongside its difference from 90 days · App: the difference between the last 28 days and the 13-week age. **Figma moves (1)**: `GET /v1/age` serves the trend as a difference from the 91-day window.
- **Words:** Figma: `Apple Watch` pills in the input rows · App: `Aus Apple Health`. **Figma moves (1)**: the source field names Apple Health or check-in data and carries no device name.
- **State:** Figma: a sleep-regularity what-if alongside the heart-zone option · App: a heart-zone option and a note about the one-habit comparison. **Figma moves (1)**: use only the served options, which exclude sleep regularity.
- **Words:** Figma: `Sicherheit`, `Zonenminuten`, `Cardio-Fitness`, `Schlaf-Regelmäßigkeit` and `0,0 Jahre` on neutral rows · App: `Verlässlichkeit`, `Herzzonen-Minuten`, `Ausdauerfitness (VO₂max)`, `Schlafregelmäßigkeit` and `ohne Veränderung`. **Figma moves (5)**: use the catalog's confidence and contribution labels.
- Glass and detail tab bar: see §5.0.
- **Matches:** Dot age, calendar age, a comparison in years, numeric range, six contributions in order, total, what-if and weekly trend.

### i3 So wird gerechnet

Captures: [i3.png](shots/i3.png), [i3-2.png](shots/i3-2.png), at the medium detent and then the large detent. The
captures cover the formula and the first input explanations. The lower sections are outside the comparison.

- The frame shows a tall sheet with a leading title and trailing close circle. The app opens at medium with a centred title and leading close circle. The newer Age spec following #169 calls for the captured detents and shared close scaffold. It also makes the formula a card and puts input explanations in a divided card, where the frame puts the formula on the sheet background and combines its short input explanations with citations.
- **Words:** Figma: `So wird gerechnet` · App: `So wird es berechnet`. **Figma moves (5)**: use the catalog's method title.
- **State:** Figma: the formula describes changes in years from a 90-day comparison and the sleep row describes time per night · App: the explanation names the weighting, age floor, four core inputs and two optional inputs, and distinguishes measured sleep from check-in time in bed. **Figma moves (1)**: explain the served formula and input basis. See `i2` for the 13-week window.
- Glass: see §5.0.
- **Matches:** A dismissible sheet that explains the formula before listing the inputs, starting with resting heart rate, steps and sleep.

### i4 Trend HRV

Captures: [i4.png](shots/i4.png), [i4-2.png](shots/i4-2.png). The HRV card expands inline on Insights. The continuation shows the next trends below it. See Q47 for an inline card or a separate page.

- **Layout:** Figma: a prominent current reading above one full chart with stats in its footer · App: a compact reading and sparkline above the expanded chart and its stats. **App moves (6)**: give the reading the leading number role and use one plot in the expanded state.
- **State:** Figma: `Üblicher Bereich` shows two numerical bounds and `Veränderung` compares with the preceding 30 days · App: a shaded band with a labelled baseline and separate window statistics. **Figma moves (1)**: use the served baseline and window statistics, since the trend response has no typical bounds or prior-window delta.
- **State:** Figma: a source line identifies Apple Watch · App: the HRV card shows `SDNN`. **Figma moves (1)**: show the HRV metric when available from day coverage, as the trend response carries no device attribution.
- The frame lists marked days below the plot. Neither capture shows such a list. See Q48 for its scope. The period control shared with Insights is covered in `i1`.
- Glass and tab bar: see §5.0.
- **Matches:** HRV in ms, a recovery-coloured trace, a dashed reference line, and minimum and maximum values.

### i5 Wochenrückblick

No capture: `shots/index.md` records no weekly review in this build. **Not found.** The frame shows a weekly summary with Training, Energy and Recovery, followed by a suggestion to accept. The brief leaves it outside scope pending a platform design. See §3.

### i6 Gewohnheiten

Captures: [i6.png](shots/i6.png), Insights scrolled to the inline habits card. See Q49 for an inline card or a separate page.

- **State:** Figma: a 30-day count and `zu wenig` with a single five-day threshold · App: a 90-day window, comparison counts and a locked row with days still needed. **Figma moves (1)**: show the served window and the remaining days with and without the habit, as both samples must reach five days.
- **Type:** Figma: HRV in milliseconds and another effect in minutes, without intervals · App: effects in recovery points with a 90% interval. **Figma moves (1)**: use the served effect units and include the interval with each visible effect. The contract serves HRV in percent and sleep performance in points.
- The frame explains the journal comparison above the list and places `Heute notieren` in a bottom pill. The app shows the effect and locked rows together inline. See Q46 for when effects are revealed and Q50 for the journal entry point.
- Glass: see §5.0.
- **Matches:** `Gewohnheiten`, a divided list with habit names, effect summaries and a state for insufficient data.

### c1 Coach fragen

No capture: `shots/index.md` records a reserved coach flag and no coach chat. **Not found.** The frame shows a conversation, suggested questions and a composer. The Today brief and Why sheet in #183/#184 (RFT-171) cover a separate flow. Chat is outside this brief pending a platform design.

### p1 Profil

Captures: [p1.png](shots/p1.png), the Profile sheet opened from Today with `app.structure_v2`. The capture ends at `Neuigkeiten`. The frame's lower actions are outside the comparison.

- **Layout:** Figma: shared settings entries have leading icons and trailing chevrons · App: the shared entries have text and trailing chevrons. **App moves (6)**: add leading icons to the shared navigation rows.
- Figma groups the visible settings into one list. The app groups them by `Du`, `Allgemein`, `Daten` and `Ressourcen`, with more visible settings. See Q51 for grouping and scope, and `p2` for the body-settings label.
- Figma puts a goal line beside the avatar. The capture puts a demo data status there. See Q52. The Plus offer is covered in `p6` and Q59.
- Sheet close and hit area: see §5.0 and A6. Profile navigation and glass: see §5.0.
- **Matches:** Profile in a sheet with a grabber, avatar and identity above the settings, and chevrons on shared destinations.

### p2 Du

Captures: [p2.png](shots/p2.png), from `Körper und Grundwerte` in Profile.

- **Words:** Figma: `Du` as the page title and the entry label on `p1` · App: `Körper und Grundwerte` in both places. **Figma moves (5)**: use the catalog's body-settings title on the page and its entry.
- Figma puts a goal card above the body rows and adds height. The app includes maximum heart rate and base sleep need in the body group. See Q53 for the goal and height and Q54 for the baseline settings.
- Profile navigation and glass: see §5.0.
- **Matches:** Back, birth year before sex and weight, trailing values, and Apple Health identified as the weight source.

### p3 Geräte und Sync

Captures: [p3.png](shots/p3.png). The image reaches the start of the Apple Health access instructions.

- **Hierarchy:** Figma: Apple Health leads and sync comes later · App: tracker and sync checks come before Apple Health access. **App moves (6)**: put the shared Apple Health entry above the tracker and sync blocks.
- **State:** Figma: Apple Health is connected with a count of data types · App: `Nicht angefragt` and `Zugriff erlauben`. **Figma moves (2)**: include the unrequested state and its permission entry.
- **State:** Figma: `Garmin verbinden` specifies `über Apple Health` · App: the configured tracker and the sources found in Apple Health appear in separate groups. **Figma moves (1)**: show the available connection path from `GET /v1/me/connections`, as in `o7`.
- The frame offers `Jetzt synchronisieren` and a morning check-in switch. The capture offers tracker editing, `Sync prüfen` and a list of sources detected in Apple Health. See Q55 for the sync actions and Q56 for the check-in switch.
- Profile navigation and glass: see §5.0.
- **Matches:** `Geräte und Sync`, Back, an Apple Watch row with a leading watch icon, and Apple Health and sync sections.

### p4 Mitteilungen

Captures: [p4.png](shots/p4.png), account rollout unavailable in this capture.

- **State:** Figma: notification switches are presented as available · App: a rollout notice appears before the visible reminders and descriptions. **Figma moves (2)**: show the rollout state before offering gated push settings.
- **State:** Figma: a scheduled `Morgen-Brief`, a weekly review and protection alerts · App: `Morgenwerte`, `Training bewertet`, `Bestleistungen` and `Keine neuen Daten`. **Figma moves (1)**: use the four contract categories for server push and describe the morning alert as score-driven.
- **Words:** Figma: the footer promises one fixed quiet-hours window · App: the visible time window belongs to `Keine neuen Daten`. **Figma moves (1)**: show the account's saved quiet hours when set, since the contract serves them as optional preferences.
- Figma shows a bedtime reminder, while the capture shows a journal reminder with a time control. See Q57 and Q24 for where local reminders belong.
- Profile navigation and glass: see §5.0.
- **Matches:** `Mitteilungen`, Back, grouped notification rows with supporting text, and visible toggle states.

### p5 Datenschutz und Daten

Captures: [p5.png](shots/p5.png). `shots/index.md` records that demo mode shows only `Deine Daten`. Consent and analytics require a real account. The account-only controls are outside this comparison.

- Figma's `Einwilligungen` group is not compared: demo mode hides the app's consent and analytics rows, which need a
  real account (`shots/index.md`). Compare them on an account in step 4. (Corrected in review: Codex had asked Figma
  to draw the demo state.)
- **Layout:** Figma: the export icon leads the `Daten exportieren` row · App: the download icon trails it. **App moves (6)**: put the export icon beside the label and preserve the direct action.
- The demo capture puts `Frühere Check-ins` above export. See Q58 for that entry. The frame's policy and deletion rows are outside the captured account state.
- Profile navigation and glass: see §5.0.
- **Matches:** `Datenschutz und Daten`, Back, and a divided `Deine Daten` card with `Daten exportieren`.

### p6 RYFT Plus

No capture: `shots/index.md` records that the Profile Plus row stays hidden until StoreKit ships. **Not found.** The frame shows a Plus offer with coaching benefits, a price placeholder and an entry action. See Q59 for scope.

### p7 Hilfe und Feedback

Captures: [p7.png](shots/p7.png), the report form reached from the help and feedback row.

- **Hierarchy:** Figma: the `Hilfe und Feedback` row opens a help menu (report, method, feedback, release notes) ·
  App: the same row opens `Ein Problem melden` directly, with no menu. Whether to add the menu is Q60. The report form
  itself has no frame, so it is not compared. (Status set to "differs" in review: the row and its job exist.)

## 6. Questions for the owner

- **Q1 (`o1`, `o2`).** Keep the orbit launch followed by the signed-out account welcome, or use the prototype's interactive landing followed by a separate introduction? The required gates leave the signed-out entry sequence open.
- **Q2 (`o2`).** Keep one explanation each for sleep, recovery and strain, or use the prototype's goal, daily scores and uncertainty topics? The catalog fixes existing wording and leaves the choice of topics open.
- **Q3 (`o3`).** Use the frame for account creation as drawn, or align it with the returning-user email sign-in in the capture? The ordering rules leave the screen's job open.
- **Q4 (`o2`, `o3`).** Offer Google alongside Apple as drawn, or keep the captured Apple entry and separate account and email sign-in actions? Sign-in provider scope needs a product decision.
- **Q5 (`o5`–`o7`).** Add a Back action to these first-run headers, or keep the captured brand header without a visible Back action? A1 settles the steps and progress. The images give no destination for Back.
- **Q6 (`o5`).** Keep the year wheel, sex choices and weight field inline, or open editors from compact summary rows? The frame shows only the summary, so the rules cannot settle how its editors would work or fare at AX3.
- **Q7 (`o5`).** Add a height field to first run, or keep the three fields in the capture? Height in the Nutrition goal profile has a separate purpose, and `PATCH /v1/me` has no height field.
- **Q8 (`o7`).** Show the app's broader brand selection, or group devices into the prototype's shorter choices? The sync contract determines availability after selection and leaves the scope of the picker open.
- **Q9 (`o7`).** Show device selection before any choice, or keep the frame's selected Apple Watch state? A still image cannot establish whether the selection is a default or an example.
- **Q10 (`o8`).** Keep the prompt to one permission choice, or add category controls to the first-run step once their features are available? The permission gate and push contract leave the placement open. The weekly review needs a platform design before it is in scope.
- **Q11 (`t1`).** Keep the greeting, data freshness and calendar next to the Today header, or use the compact prototype header and surface those details elsewhere? The rules leave the placement of these existing elements open.
- **Q12 (`t1`).** Keep the seven-day change and separate readiness ruler below the orbit, or use the orbit alone for the readiness summary? Both presentations can use the served readiness data.
- **Q13 (`t1`).** Lead the sleep tile with hours asleep, or with the share of sleep need shown in Figma? The day route serves both and leaves the headline metric open.
- **Q14 (`t1`, `t4`).** The recommendation card and its Why sheet are being built (open PRs #183, #184, RFT-171), so
  the question is only the order on Today: the card above My Day as in the frame, or below it? The contract leaves
  placement open. (Narrowed in review.)
- **Q15 (`t2`).** Keep the recovery tile linked to Insights, or add a dedicated recovery detail? The rules leave this destination and the scope of a new page open.
- **Q16 (`t3`).** Keep the strain tile linked to Fitness, or add a dedicated day-strain detail? The rules leave this destination and the scope of a new page open.
- **Q17 (`t1`, `t5`, `t7`).** Add the status picker and its entry points when eligible, or leave status out of this app pass? The contract serves status behind `today.recommendation` and requires consent to a policy version that names it. The rules leave shipping scope open.
- **Q18 (`t6`).** Keep the sleep dial, or use two time rows with separate editors? Both can supply the required times. The frame does not show the editors or their behaviour at AX3.
- **Q19 (`t6`).** Start each new check-in with both ratings unset, or prefill the ratings and allow edits? The API requires values at save time and leaves their initial state open.
- **Q20 (`t7`).** Keep the captured activity, journal and sleep shortcuts, or use that space for the check-in and weight shortcuts drawn in Figma? The choice of shortcuts needs a product decision.
- **Q21 (`s1`–`s4`).** Keep the Sleep modes with stages inline and a mode switcher that fits its labels, or use linked Night, planner and history screens as in Figma? The data contract supports either structure and leaves the check-in entry point open.
- **Q22 (`s1`).** Keep the extra Day metrics and notes visible in the capture, or tuck them behind a detail entry? The prototype leaves these blocks out of the overview and the rules leave their placement open.
- **Q23 (`s3`).** Keep the need breakdown behind the existing explanation row, or show it inline? The planner serves the breakdown either way. The capture only shows the entry to the explanation.
- **Q24 (`s3`).** Put the bedtime reminder in the sleep settings reached from the planner, or show a switch inline once setup is complete? The rules leave the reminder's placement open. The capture shows the setup action and settings entry only.
- **Q25 (`s4`).** Keep the captured bedtime strip, summary tiles and segmented duration bars, or use a shorter history with plain duration bars and a regularity summary? The contract serves the underlying data and leaves the history's scope open.
- **Q26 (`s2`).** The night's four tiles: keep the app's regularity, sleep debt, efficiency and restorative sleep, or
  show the frame's resting heart rate low, HRV night mean, respiratory rate and time to fall asleep (and the sleep
  midpoint row) where served? The API limits which values are eligible and leaves the selection and placement open.
  (Added in review.)
- **Q27 (`f1`).** Keep the date strip, heart-rate zones, steps, active energy and Train plan and history entries on Fitness, or use the shorter overview and move those blocks behind detail entries? The rules leave the scope of the overview open.
- **Q28 (`f1`).** Keep the coach brief and Why entry on Today as in #183/#184, or also show it beside strain on Fitness? The PRs cover the component and the rules leave its placement on Fitness open.
- **Q29 (`f2`, `f3`).** Keep the strength-first start sheet, or start with a sport picker and include live cardio and Watch starts? The rules leave workout recording scope open.
- **Q30 (`f4`).** Keep the strain ruler, TRIMP, effort rating and chart annotations on run detail, or use a shorter summary and place those details and controls elsewhere? The contract supports the existing information and leaves its placement open.
- **Q31 (`f4`).** Keep the tab bar on workout detail, or hide it and use Back and a link to day strain as drawn? The target contract sets which numbers can appear and leaves navigation open.
- **Q32 (`f5`, `f10`).** Keep the inline load summaries with their ratios, or add linked detail pages with history and the absolute weekly average? The contract serves both formats and leaves the Fitness entry points open. The muscle map's detail link is covered by `muscle-map/ui.md` §5.
- **Q33 (`f6`).** Keep VO₂ max, its seven-day change and heart-rate recovery together inline, or add a linked cardio fitness page with a VO₂ max history? The day routes serve date-based values and leave the page and history window open.
- **Q34 (`f6`).** Keep the VO₂ max contribution inside RYFT Age, or also link to it from cardio fitness when the Age response makes it available? The Age contract fixes availability and leaves the link placement open.
- **Q35 (`n1`).** Keep date browsing, per-nutrient progress bars and an intake detail link on Nutrition, or use the compact summary in the frame and move the date and progress detail behind a separate entry? The API serves date-based totals and saved goals and leaves their placement open.
- **Q36 (`n1`, `n2`).** Keep meal-specific add actions that go directly to the picker, or add the primary `Mahlzeit loggen` action with a separate method sheet? The meal contract takes a meal type and an input method and leaves their selection order open.
- **Q37 (`n1`).** Keep the visible assessment row with its unavailable state, or give this position to gated coaching advice when the account has it? Diary scoring and coaching have separate availability rules and those rules leave the overview's scope open.
- **Q38 (`n2`, `n12`).** Keep barcode and private-food entry in the picker with an unfiltered query, or use a method sheet for barcode and place recent and own-food filters at the search results? The catalog contract supports lookup and private foods and leaves this organization and recents scope open.
- **Q39 (`n12`).** Keep portion-first rows with a separate add control, or use reference amounts with a single route into serving detail? The search contract can return both portion bases and leaves the row actions open.
- **Q40 (`n13`).** Keep the captured portion sizes and multipliers above the stepper, or use a stepper with one row of unit and measured portion choices below? The contract determines which portions are available and leaves the choice of controls open.
- **Q41 (`n13`).** Keep the meal context already chosen when logging starts, or let the user change the meal on the serving preview as drawn? The save contract accepts a meal type either way.
- **Q42 (`n13`).** Keep catalog reference values and problem reporting inline on the serving preview, or open them from a detail link below Add? The catalog contract serves reference amounts and leaves their placement and the report action open.
- **Q43 (`n13`, `n14`, `i2`).** Keep the tab bar on these pushed pages, or hide it while each detail is open? A7 defines the root tabs and leaves detail navigation open.
- **Q44 (`n14`).** Keep the daily goals form as the only destination, or add a separate read-only view for eligible coaching accounts alongside it? The contracts distinguish saved targets from gated plan guidance and leave the page scope open.
- **Q45 (`i1`).** Keep the visible stack of insights with severity labels, links and dismiss actions, or feature one at the top and move the others behind an entry? The route orders returned cards by urgency and leaves the number displayed at once open.
- **Q46 (`i1`, `i6`).** Show each habit effect and its interval on the first view, or reveal both on demand from a compact row? The habits contract specifies the interval treatment and leaves the initial detail level open.
- **Q47 (`i4`).** Keep the expanded HRV card inline on Insights, or give it a dedicated page with the period picker on it? The trend contract serves the chart in either location.
- **Q48 (`i4`).** Limit annotations to eligible status periods, or also show related journal days in a list? The trend route supplies gated status periods and the journal has its own day route. The rules leave the scope of the annotation list open.
- **Q49 (`i6`).** Keep habit effects inline on Insights, or link to a separate Habits page? The habits contract serves the same rows either way.
- **Q50 (`i6`).** Add `Heute notieren` to the habits view, or keep logging in the existing journal flow? The journal contract leaves the entry point open.
- **Q51 (`p1`).** Keep Profile's labelled settings groups, or use a shorter menu and give the other settings separate entry points? The rules leave the grouping and placement of these destinations open.
- **Q52 (`p1`).** Keep data freshness beside the profile identity, or use that space for a goal summary when an eligible account has one? The rules govern which data can appear and leave the identity block's scope open.
- **Q53 (`p2`).** Keep the body and baseline form focused on its current settings, or surface eligible goal, race date and height here through the separate Nutrition goal profile? The general settings contract has no height or race date and the rules leave the placement of these separate fields open.
- **Q54 (`p2`).** Keep maximum heart rate and base sleep need with the body fields, or put them behind a separate baseline settings entry? The settings contract serves both and leaves their placement open.
- **Q55 (`p3`).** Keep `Sync prüfen` and the detected sources visible on this page, or lead with a manual sync action and put source checks behind a detail entry? The sync contract leaves the page's actions and diagnostic layout open.
- **Q56 (`p3`).** Add a morning check-in switch to Devices and Sync for eligible accounts, or keep check-in access on Today? The flag and consent govern eligibility and leave the settings entry point open.
- **Q57 (`p4`).** Keep the journal reminder here and bedtime reminders under Sleep, or group both local reminders on this page? The push contract fixes the server categories and leaves local reminder placement open.
- **Q58 (`p5`).** Keep `Frühere Check-ins` under `Deine Daten`, or put that entry in a separate check-in history area? The rules leave the history entry point open.
- **Q59 (`p1`, `p6`).** Leave the Plus entry hidden for this pass, or plan a Profile entry and offer for the StoreKit release? StoreKit is a prerequisite. The rules leave the offer and its scope to the owner.
- **Q60 (`p1`, `p7`).** Keep `Hilfe und Feedback` linked directly to the report form, or add a help menu with report, method, feedback and release-note destinations? The rules leave the navigation and help scope open.

## 7. Frames to change in Figma

| Key | What changes | Rule |
| --- | --- | --- |
| All frames | Add English alongside German. Use app text and colour tokens and 44 pt hit areas. For the applicable frames, show account-specific first-run steps, keep Skip and the Health defer wording, and show both tab sets with `Erkenntnisse` in German. See [§5.0](#50-across-all-frames) and A1, A4–A7. | 2–5 |
| [`o3`](#o3-anmelden) | Use `Konto erstellen`. | 5 |
| [`o4`](#o4-ziel) | Leave `Ziel` out of the required first-run sequence (A1). | 2 |
| [`o5`](#o5-über-dich) | Keep the field-specific body-data disclosures. | 2 |
| [`o6`](#o6-apple-health) | Put permission choices after the primer. Explain conditional writes and where reads go. | 2 |
| [`o7`](#o7-uhr) | Use the catalog's device title and sync explanation. Show available connection paths. | 1, 5 |
| [`o8`](#o8-mitteilungen) | Mark the weekly review switch as a placeholder (A8, `i5`). | 1 |
| [`o9`](#o9-fertig) | End the required first-run sequence on Today (A1). | 2 |
| [`t1`](#t1-heute) | Use `Tagesform`. Show a personalised strain target only when served. | 1, 5 |
| [`t4`](#t4-warum) | Replace the single weekly load and usual band with the two-part model (A2, A8). | 1 |
| [`t6`](#t6-morgen-check-in) | Add the two 1–10 scales and soreness input. Use the catalog rating prompts. | 1, 5 |
| [`t7`](#t7-schnell-log) | Use `Schnell erfassen`. | 5 |
| [`s1`](#s1-schlaf) | Use the catalog's sleep-stage labels. | 5 |
| [`s2`](#s2-nacht) | Use the catalog's stage, bedtime and wake-time labels. | 5 |
| [`s3`](#s3-heute-nacht) | Show the three served bedtimes and describe the actual need inputs. | 1 |
| [`s4`](#s4-schlaf-verlauf) | Use Week and Month, the served regularity score and bedtimes, and mean duration. | 1 |
| [`f1`](#f1-fitness) | Remove remaining target points. Use two-part load, contract muscle groups and `Ausdauerfitness` (A2, A3, `f6`). | 1, 5 |
| [`f4`](#f4-aktivität) | Use catalog metric labels. Remove pace and the quantified target contribution. | 1, 5 |
| [`f5`](#f5-trainingslast) | Use `Trainingsbelastung`, two load parts and their optimal and building states. Drop the 30% marker (A2). | 1, 5 |
| [`f6`](#f6-cardio-fitness) | Use `Ausdauerfitness`. Remove the specific watch attribution and expected range (§3). | 1, 5 |
| [`f7`](#f7-muskelgruppen--muskelfrische) | Use catalog muscle names and align the figure and rows to the contract groups (A3). | 1, 5 |
| [`f7b`](#f7b-muskelgruppen--filter-ermüdet) | Apply the contract's muscle-group mapping to the filtered figure (A3, `f7`). | 1 |
| [`f8`](#f8-muskelgruppen--muskuläre-belastung) | Apply the contract's muscle-group mapping and the catalog muscle names (A3, `f7`). | 1, 5 |
| [`f10`](#f10-muskuläre-belastung) | Base muscular load on completed strength sessions. Use the optimal band and building state. Drop regional and session splits as drawn (A2, A8). | 1 |
| [`f11`](#f11-muskelgruppen--muskelfrische-weiblich) | Apply the contract's muscle-group mapping and the catalog muscle names (A3, `f7`). | 1, 5 |
| [`n1`](#n1-ernährung) | Show the partial-total state. | 1 |
| [`n3`](#n3n11-photo-log) | Mark photo consent as a future-flow placeholder (§3, A8). | 1 |
| [`n4`](#n3n11-photo-log) | Mark photo capture as a future-flow placeholder (§3, A8). | 1 |
| [`n5`](#n3n11-photo-log) | Mark recognition as a future-flow placeholder (§3, A8). | 1 |
| [`n6`](#n3n11-photo-log) | Mark amount estimation as a future-flow placeholder (§3, A8). | 1 |
| [`n7`](#n3n11-photo-log) | Mark the recognition result as a future-flow placeholder (§3, A8). | 1 |
| [`n8`](#n3n11-photo-log) | Mark the photo-result editor as a future-flow placeholder (§3, A8). | 1 |
| [`n9`](#n3n11-photo-log) | Mark the reviewed photo result as a future-flow placeholder (§3, A8). | 1 |
| [`n10`](#n3n11-photo-log) | Mark the saved photo result as a future-flow placeholder (§3, A8). | 1 |
| [`n11`](#n3n11-photo-log) | Mark the recognition failure as a future-flow placeholder (§3, A8). | 1 |
| [`n12`](#n12-suchen) | Use `Lebensmittel hinzufügen` as the picker title. | 5 |
| [`n13`](#n13-lebensmittel) | Use `Zur Mahlzeit hinzufügen`. | 5 |
| [`n14`](#n14-tagesziele) | Use `Tägliche Nährstoffziele` and the saved targets. Drop the unserved calculation. | 1, 5 |
| [`i1`](#i1-insights) | Align the training-load trend entry to the two-part model (A2). See the shared header and tab wording above. | 1, 5 |
| [`i2`](#i2-ryft-age) | Use four confidence inputs, the served trend difference and source, the served what-if options, and catalog labels. | 1, 5 |
| [`i3`](#i3-so-wird-gerechnet) | Use `So wird es berechnet` and explain the served formula and input basis. | 1, 5 |
| [`i4`](#i4-trend-hrv) | Use the served HRV baseline and window statistics. Replace watch attribution with the HRV metric when available. | 1 |
| [`i5`](#i5-wochenrückblick) | Mark the weekly review as a future-flow placeholder (§3, A8). | 1 |
| [`i6`](#i6-gewohnheiten) | Use the 90-day window, both sample thresholds, served effect units and intervals. | 1 |
| [`p1`](#p1-profil) | Use the body-settings entry label from `p2`. | 5 |
| [`p2`](#p2-du) | Use `Körper und Grundwerte`. | 5 |
| [`p3`](#p3-geräte-und-sync) | Show the unrequested Apple Health state and available connection paths. | 1, 2 |
| [`p4`](#p4-mitteilungen) | Show the rollout state, supported push categories and saved quiet hours. | 1, 2 |
