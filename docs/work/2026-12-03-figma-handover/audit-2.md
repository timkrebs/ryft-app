# Audit 2: today's app against the prototype, and a build plan per gap (2026-12-08)

Round 2 of [`audit.md`](audit.md) (2026-12-04). The owner compared his iPhone with the prototype and misses the muscle
map, the start screen, the photo log in detail "and more". This round compares every frame of the
[README](README.md) table with `main` as it is today, and turns the gaps into build slices. Docs only; no app code.

Contents: [§0 Summary](#0-summary) · [§1 Frame by frame](#1-frame-by-frame) · [§2 Build slices](#2-build-slices) ·
[§3 Data](#3-data-what-the-contract-serves) · [§4 The owner's decisions](#4-the-owners-decisions) ·
[§5 Figma changes](#5-what-figma-must-change-instead-of-the-app) · [§6 The device draft](#6-the-device-draft-a-debug-build-on-the-owners-iphone) ·
[§7 Method](#7-how-this-was-done) · [§8 Spot checks](#8-spot-checks)

## 0. Summary

**What the owner misses, and why.**

- **The muscle map** is not built. Fitness shows the contract's 18 muscles as text rows far down the tab; no figure,
  no Muskelgruppen sheet, no filters, no muscle sheet, and the rows don't open anything. All the data it needs is
  served (D309, D304/D308). → **slice A**, L, after the beta.
- **The photo log** is built (2026-12-07) but nobody can see it: the platform's alpha allow-list is empty, Demo data
  hides it, and Demo data has no Nutrition diary at all. Against the frames it also differs in presentation: one
  analysing screen, a long review with every candidate open, no totals, no "gespeichert · Rückgängig", no photo mark.
  → **B0** (a Debug draft mode for the phone, M) and **slice B**, L.
- **The start screen** is **Today (`t1`)**, not the sign-in screens: it's the tab a signed-in user lands on, and its
  first screenful shows a tall orbit and two rows of tiles with the recommendation only at the bottom edge; with the
  check-in on and none saved, the readiness centre is blank. `o1`–`o3` are signed-out screens and a product choice
  (round 1's Q1–Q4). → **slice C**, M; its four S tickets could go into the beta, dark.
- **"And more"**: the glass look is in every frame and nowhere in the app (**D**, M); Today's sheets (**E**); Fitness
  beyond the map (**F**); Sleep (**G**); first run, where a goal step is now possible (**H**); Insights (**I**);
  Profile (**J**). Coach chat (`c1`) and the weekly review (`i5`) aren't served (**K**).

**Frames:** 61 compared; **0 same**, **52 differ**, **9 missing** (`o2`, `o4`, `o9`, `t2`, `f3`, `f9`, `f13`, `i5`, `c1`). New counterparts since round 1: `t4` (Why sheet), `t5` (status sheet), `o8` (notification step), `p6` (Plus), and the photo log `n3`–`n11`. 93 captures in `shots/r2/` (40 frames in the running app, 10 rendered from previews).

**Before 13 Dec** (feature stop, merged by 11 Dec, about three working days): only what the owner pulls forward;
recommended B0 and C1–C4, dark behind flags (R-1). After the beta: D (glass) first, then A.

**On the iPhone:** a Debug build from Xcode has Profil → Geräte und Sync → Erweitert → Feature flags; no code change is
needed to switch the 13 flags. The switches can't show what isn't built (A, C, D) or what the platform gates (the
photo log); §6 has the steps and the one change (B0) that puts the photo log on the phone.

## 1. Frame by frame

Verdict: **same** (layout, hierarchy, spacing, colour and type roles, states and copy agree), **differs**, **missing**
(no counterpart). Sample numbers, names and demo content never count. "→ slice" names where the gap is planned. The
per-difference lists (each with "app moves", "Figma moves" or "owner decides" and its reason) are in
[`r2/compare/`](r2/compare/); captures in [`shots/r2/`](shots/r2/), indexed in [`shots/r2/index.md`](shots/r2/index.md).

**Across all frames (§0 of every comparison).** The glass look (translucent cards with a rim, soft light behind the
content; decided 2026-12-03, `tokens.md` → Glass) is in every frame and not built: slice D. Type sizes and the muted
text colours follow `tokens.md`'s settled mapping (Figma moves; **reversed on 2026-12-08**: the app takes Figma's
sizes and inks, ADR 0030 and `../2026-12-08-light-mode/tokens.md`). German tab name `Erkenntnisse`, not "Insights" (Figma
moves). Two flags the brief turns on, `today.redesign` and `physiology.card`, change nothing today: no screen reads them.

| Key | Frame | App counterpart today | Verdict | The main differences | → |
| --- | --- | --- | --- | --- | --- |
| `o1` | Start | `LaunchStage` (orbit animation on a cold launch) | differs | Figma: an interactive landing with wordmark, tagline, "Loslegen" and "Ich habe schon ein Konto". App: the animation hands off to Today or, signed out, to `WelcomeView`; the orbit is in metric colours | C6 (C-3) |
| `o2` | Willkommen | none (nearest: `WelcomeView`) | missing | A pre-sign-in intro with a three-row card and "Weiter"; the app's welcome carries value lines and the ways in on one screen | C6 (C-3) |
| `o3` | Anmelden | `WelcomeView` (Release: Apple, Google), `CreateAccountView`, `LogInView` (Debug) | differs | A provider-only step with a fixed 2-of-8 bar; the app has the providers on Welcome and email forms behind it. Words: "Konto erstellen", Apple's own "Mit Apple fortfahren" | C6 (C-3), Figma |
| `o4` | Ziel | none (the coach's setup asks a Nutrition goal) | missing | No first-run goal step, although `User.goal` is served | H1 |
| `o5` | Über dich | About you step | differs | Compact rows with chevrons vs year wheel, sex chips and a weight field; height isn't served; skip and the field disclosures stay (rule 2) | H2, Figma |
| `o6` | Apple Health | `HealthPermissionView` (render) | differs | Heart as a list icon vs a 72 pt illustration between header and title; five switches vs the primer that leads to iOS's sheet (rule 2) | H2, Figma |
| `o7` | Uhr | wear step | differs | One divided list vs a two-column tile grid; single vs multi-select; skip stays | H2, Figma |
| `o8` | Mitteilungen | `NotificationPrimer` (render) | differs | Category switches vs a lock-screen example and one permission choice (round 1's Q10) | Figma |
| `o9` | Fertig | none (first run ends on Today) | missing | A finish screen with three "fills in when" counters; all three are served | H3 (H-2) |
| `t1` | Heute | `TodayView` | differs | Compact orbit with the numeral inside vs tall orbit and label row; three tiles in one row vs two + one; the brief at the bottom edge of the first screen; empty readiness without a check-in; status link inside the card; no glass | C1–C5, D |
| `t2` | Erholung | none (the tile opens Insights) | missing | A recovery page; personal range and usual respiratory rate not served | E6 (round 1 Q15) |
| `t3` | Belastung | the Fitness tab (the tile opens it) | differs | A day-strain page with the target on the ruler and activities before zones; "noch …" not served | E6 (Q16), F1 |
| `t4` | Warum | `CoachWhySheet` | differs | Stance and summary first vs pillars first; leading title, trailing close; ranges for recovery and load aren't served | E1, E4 |
| `t5` | Status setzen | `AthleteStatusSheet` (new since round 1) | differs | Compact sheet, icon rows, bottom pill vs large sheet with header Save; five statuses incl. "Kein Status" (contract) | E1, E2 |
| `t6` | Morgen-Check-in | `CheckinSheet` | differs | Bottom Save, an estimate note; Figma's verbal scales and two time rows vs the contract's 1–10 scales, soreness and the sleep dial | E1, E3, Figma |
| `t7` | Schnell-Log | `QuickLogSheet` | differs | Leading title, trailing close; check-in, weight and status shortcuts vs activity, journal, sleep, water ("Wasser hinzufügen" is new) | E1, E5 |
| `s1` | Schlaf | Sleep → Day | differs | Share of need first vs duration first; discrete stage blocks with the bars in one card vs a stepped trace and a separate card; the mode picker truncates its label | G1 |
| `s2` | Nacht | Sleep → Day, scrolled | differs | A pushed night page vs inline (round 1's Q21); night tiles differ (HRV and respiratory rate as drawn aren't served) | G1, G3 |
| `s3` | Heute Nacht | Sleep → planner | differs | One window vs the three served bedtimes; need breakdown inline vs behind a row | G3, Figma |
| `s4` | Schlaf-Verlauf | Sleep → week | differs | Duration chart first; 14 days, mean need and midpoints aren't served | G2, Figma |
| `f1` | Fitness | `StrainView` | differs | The muscle map first (not built); strain on a glow tile with a solid numeral; activities in one card; cardio after activities; "noch 2,8", "üblich 540–660", "erwartet 36,8" not served | A2, F1–F3 |
| `f2` | Training starten | `StartWorkoutSheet` | differs | A sport grid vs plan-first strength choices (round 1's Q29); the Watch-start note isn't true | E1, F6, Figma |
| `f3` | Training läuft | none (only the strength session) | missing | A live cardio screen; live strain not served | F6 (not planned) |
| `f4` | Aktivität | `WorkoutDetailView` | differs | Summary and trace before zones, zones 1→5, trace in strain blue, no tab bar; pace not served | F5 |
| `f5` | Trainingslast | `FitnessLoadSection` (inline) | differs | A page with one combined load vs two inline parts; the band ticks in strain blue; "üblich" and the 30 % marker not served | F4, Figma |
| `f6` | Cardio-Fitness | `FitnessCardioSection` (inline) | differs | A page with a 90-day line and the RYFT Age link; expected band and watch attribution not served | F3, Figma |
| `f7` | Muskelgruppen · Muskelfrische | `FitnessMusclesSection` (rows) | differs | No figure, sheet, modes, filters, date bar or visible sets; anatomical order vs by freshness | A1, A3 |
| `f7b` | Filter Ermüdet | same rows | differs | No filter | A3 |
| `f8` | Muskuläre Belastung (mode) | same rows + `FitnessLoadSection` | differs | No load mode, no list by sets, no summary row to `f10` | A3, A5 |
| `f9` | Brust | none (rows don't open) | missing | The muscle sheet; "Letzte Einheit" not served | A4 |
| `f10` | Muskuläre Belastung | `FitnessLoadSection`, muscular card | differs | A page with a radial dial vs an inline ruler; "Verteilung" and run/ride contributions not served | A5 |
| `f11` | Muskelfrische (weiblich) | same rows | differs | The female figure from the profile's sex | A1, A3 |
| `f13` | Trizeps | none | missing | As `f9` | A4 |
| `n1` | Ernährung | Nutrition tab; the diary only on the simulator fixture | differs | Energy as the hero vs four equal rows; one meals card vs one card per meal; a leading "Mahlzeit erfassen" pill; Demo data has no diary | B1, B8 |
| `n2` | Mahlzeit loggen | `NutritionFoodPicker` (+ `MealPhotoPickerEntry`) | differs | A method sheet vs going straight into the picker; "Zuletzt gegessen" not served as a list | B1 |
| `n3` | Einwilligung | `MealPhotoConsentView` (render) | differs | Presentation; the app's balanced choice and its disclosure (Anthropic, USA) stay (rule 2) | Figma |
| `n4` | Kamera | system camera (`MealPhotoCamera`) | differs | A RYFT camera with framing guide, flash and library shortcut | B2 (B-1) |
| `n5` | Analyse grob | `MealPhotoAnalysingView` (render) | differs | Staged progress and a mosaic vs one indeterminate line; stages not served | B3 |
| `n6` | Analyse fein | as `n5` | differs | As `n5` | B3, Figma |
| `n7` | Ergebnis offen | `NutritionPhotoReviewView` (render) | differs | Header with count and meal/time; answer chips (not served); compact rows with a pencil; "Zusammen" totals; Save primary | B4 |
| `n8` | Bearbeiten | inline in `NutritionPhotoReviewItemCard` | differs | An editor sheet with stepper and unit chips vs inline fields | B5 |
| `n9` | Ergebnis geprüft | as `n7`, ready to save | differs | As `n7` | B4 |
| `n10` | Gespeichert | the normal diary after save (no capture) | differs | "Gespeichert · Rückgängig" banner and a photo mark (`input_method` is served) | B6 |
| `n11` | Nichts erkannt | the flow's outcome message (render) | differs | Layout and words; both outcomes exist | B7 |
| `n12` | Suchen | `NutritionFoodPicker` with a query | differs | Search field closer to the header; "Zuletzt"/"Eigene" scopes not served; round 1's Q38/Q39 | B8, Figma |
| `n13` | Lebensmittel | the serving preview | differs | Energy as the hero; quantity centred; unit chips vs the catalog's portions; the meal-type row shipped (Q41) | B8 |
| `n14` | Tagesziele | `NutritionTargetsEditor` | differs | A read-only computed plan with a breakdown vs an editable form; the breakdown isn't served (round 1's Q44) | B8, Figma |
| `i1` | Insights | `InsightsView` | differs | Separate period pills vs one segmented track; one featured insight vs the stack (Q45); compact trend rows; a weekly-review row (not served) | I1, I2 |
| `i2` | RYFT Age | `RyftAgeView` | differs | The frame predates the Age spec (#171) the app follows: ruler, six-input confidence, sleep-regularity what-if, "Apple Watch" source are not served; the app drops two rescore answers | Figma, I5 |
| `i3` | So wird gerechnet | `AgeMethodSheet` | differs | Formula and inputs as in #171; the catalog's title "So wird es berechnet"; the sheet header (E1) | Figma, E1 |
| `i4` | Trend HRV | the HRV `TrendCard`, expanded | differs | The reading as the leading number, one plot; numeric usual bounds, prior-window change and device not served | I3, Figma |
| `i5` | Wochenrückblick | none | missing | Not served | K |
| `i6` | Gewohnheiten | `BehaviorsSection` (inline) | differs | Compact rows vs effects with intervals inline; HRV in ms and minutes vs the served % and points | I4, Figma |
| `c1` | Coach fragen | none | missing | Not served | K |
| `p1` | Profil | `ProfileView` (sheet) | differs | Trailing close vs "Fertig"; leading row icons; one short group vs four labelled groups (Q51); goal line vs sync line (Q52) | J1 |
| `p2` | Du | body and baselines page | differs | Goal, race date and height on the page (Q53); the weight's date | J2, Figma |
| `p3` | Geräte und Sync | `DevicesAndSyncView` | differs | Apple Health first; "Jetzt synchronisieren" vs `Sync prüfen`; a check-in switch isn't served (Q56) | J3, Figma |
| `p4` | Mitteilungen | `NotificationSettingsView` | differs | Four switches vs the rollout notice and the four server categories; weekly review and protection alerts not served | Figma |
| `p5` | Datenschutz und Daten | privacy page (Demo shows "Deine Daten" only) | differs | Export icon leading; the consent, analytics, crash and photo cards need a real account to compare | J1 |
| `p6` | RYFT Plus | `PlusProfilePage`, `PlusIntroductionView` (renders; new since round 1) | differs | One pitch page vs status page + offer sheet; ask isn't shipped; StoreKit prices | J4, Figma |
| `p7` | Hilfe und Feedback | the row opens `ReportProblemView` | differs | A help menu in between (Q60) | Figma (Q60) |

## 2. Build slices

Sizes: **S** under a day, **M** 1–3 days, **L** more; each includes tests, EN + DE strings, previews and captures at
the default size and AX3. The beta's feature stop is **13 December** (merged by 11 December or not in the beta;
`docs/work/rft-192/plan.md`): about three working days, so only what the owner pulls forward fits (R-1); everything
else ships dark after it.

### A. The muscle map (`f1`, `f7`, `f7b`, `f8`, `f9`, `f10`, `f11`, `f13`)

**What the owner sees today.** Fitness → far down, below load and cardio fitness: "Muskeln", two text cards (front,
back), one line per muscle with state word and score; the sets in 7 days only reach VoiceOver. No figure, no sheet, no
filter, no date bar, no muscle detail; tapping a row does nothing (`f9`/`f13`: tapped in r2, nothing opened). Of
`muscle-map/ui.md` only the contract-backed rows exist.

**Data: served** (§3). `DayDetail.muscles[]` for the figure, list and sheet; `training_load.muscular` for the summary
and `f10`; `User.sex` for the figure; `SessionSummary.muscular_trimp` for `f10`'s "Größte Beiträge" (strength sessions
only). Not served: "Letzte Einheit" in `f9`/`f13`, `f10`'s "Verteilung", runs and rides as muscular contributions.

| Ticket | Frames | New or changed SwiftUI (proposed names in *italics*) | Data | Size |
| --- | --- | --- | --- | --- |
| A1 Figure | `f1`, `f7`, `f11` | *`MuscleFigure`*: one `Canvas` per pose, paths parsed once from `muscle-map.json` moved into the bundle with the contract's keys (72 muscle paths per sex, 44 front, 28 back, plus the outlines); outline glow, radial fade, opacity 0.28–1.0 by `sets_7d`, resting grey without a value; *`MuscleFigurePair`* with captions, the strength hint, the legend, one VoiceOver summary per pose | `muscles[]`, `User.sex` | M |
| A2 Fitness card | `f1` | *`FitnessMuscleMapCard`*: "N von 18 Muskeln erholt · Details", the pair, legend, a three-value strip (muscular load + state word, fresh count, fatigued count, counted from the served states); `StrainView` puts it where decision A-4 says | `muscles[].state`, `training_load.muscular.acute_7d`/`.state` | S |
| A3 Muskelgruppen sheet | `f7`, `f7b`, `f8`, `f11` | *`MuscleGroupsSheet`* on `SheetFrame`/`SheetHeader`: mode switch (Muskuläre Belastung · Muskelfrische), filter chips that are also the legend (Alle · Erholt · In Erholung · Ermüdet), a *`DayStepper`* (back, day, calendar, forward disabled on today) sharing `StrainViewModel`'s day loading, the list on `GroupedCard`/`GroupedRow` (freshness mode: not-fresh rows by freshness, one closing row naming the fresh ones; load mode: by `sets_7d`, a summary row → A5) | `muscles[]` of the selected day (`GET /v1/days/{day}`) | M |
| A4 Muscle sheet | `f9`, `f13` | *`MuscleDetailSheet`*: state chip, freshness on `RulerScale` 0–100 with the fresh zone from 80, "Zuletzt trainiert", "Sätze in 7 Tagen"; the rows of A3 become buttons | one `muscles[]` entry; no "Letzte Einheit" | S |
| A5 Load detail | `f10` | *`MuscularLoadDetailView`* (pushed): *`LoadDial`* (radial ticks, band arc, marker; new), state word, the band sentence incl. "says nothing about injury risk", "Größte Beiträge" as the window's strength sessions; "Letzte 7 Tage" per decision A-7 | `training_load.muscular.*`, `SessionSummary.muscular_trimp` | M |
| A6 States | all | outline-only loading; `muscles == nil` → resting grey, "fills from your logged sets", Start/Import; stale line offline; building load ("N von 21 Tagen", no band); unknown muscles dropped (as today) | — | in A1–A5 |

Flag: a new remote flag *`fitness.muscle_map`*, on top of `app.structure_v2`. **Size L** (A1–A5 ≈ 6–8 days).
About 25 new catalog keys.

Risks:
- **13 Dec.** A doesn't fit before the feature stop; it ships dark after the beta unless the owner trades (A-0).
- **Performance of the paths.** 2 × 74 closed paths on one screen inside a scrolling tab. Parse once and cache the
  `Path`s; one `Canvas` per pose; no per-shape blur while scrolling (render the outline glow once, or
  `drawingGroup()`); no animated fills. performance-profiler measures the Fitness scroll with signposts before the flag
  opens.
- **Contrast.** At 0.28 a fill is close to the body's grey: the state is never read from the fill alone (words in
  legend, chips and list; dots at 3:1); a floor for fatigued (A-5).
- **AX3.** The figure keeps its size; legend, chips, date bar and list wrap; the summary strip becomes one column.
- **Shoulders.** `Schultern` is one group per pose (one path per side) for three served muscles; the mapping needs a
  rule (A-2). Nacken and Schienbein have no contract key (A-3). **Decided 2026-12-08:** one shape per side with the
  lowest freshness of the three (A-2); Nacken and Schienbein grey, not tappable (A-3). The shoulder split under
  "Figma moves" below is dropped. All of A-1 to A-7: `muscle-map/ui.md` §7.

Owner decisions: A-0 to A-7 (§4). Design note first: ios-architect on where the path data lives and how the figure is
cached and drawn (a new resource and a drawing layer).

Figma moves: remove the anatomy toggle (the profile's sex picks the figure); ~~split the shoulder into front, side and
rear~~ (dropped by A-2); the catalog's muscle names (Breiter Rückenmuskel, Vorderer/Hinterer Oberschenkel, Bauchmuskulatur, Trapezmuskel,
Gesäßmuskulatur, Seitliche Bauchmuskulatur, Vordere/Seitliche/Hintere Schulter); `f1` without "noch 2,8", with the
two-part load instead of "Diese Woche 620 · üblich 540–660", and without "erwartet 36,8" (it belongs to RYFT Age);
`f9`/`f13` without "Letzte Einheit", ruler labels 50 and 80 at their values; `f10` without "Verteilung", with "aus
protokollierten Sätzen" instead of "aus Trainingsart, Dauer und Puls", contributions from strength sessions only, and
the building state; all: loading, no session yet, stale.

### B. The photo log in detail (`n1`–`n14`; the flow `n2` → `n3` → `n4` → `n5`/`n6` → `n7` ↔ `n8` → `n9` → `n10`, or `n11`)

**What exists.** The whole flow shipped dark on 2026-12-07 (D3): an entry row in the food picker, the AI consent
sheet (`n3`), the system camera or the library (`n4`), one analysing screen (`n5`/`n6`), an editable review with hints,
match choice and amounts inline (`n7`–`n9`), save, and the outcome messages (`n11`). **Why the owner can't see it:**
the platform's alpha allow-list for `nutrition.recognition` is documented as empty and `ai_consents.meal_photo` must
be served for his account; Demo data hides the entry and refuses capture; and Demo data has no Nutrition diary at all
("Ernährung ist nicht Teil der Demodaten", `shots/r2/n1.png`). The r2 captures of `n3`–`n11` are therefore hosted
renders of the flow's own previews; `n6` and `n10` have none (one analysing view; no saved-photo state in the diary).

**The gaps that matter** (full lists in `r2/compare/n*.md`):
- `n1`/`n2`: no "Mahlzeit loggen" method sheet; the photo row lives inside the picker; the energy total isn't the hero.
- `n4`: system camera, no framing guide.
- `n5`/`n6`: one indeterminate screen ("Suche nach Lebensmitteln in deinem Foto"); the frames' staged progress isn't
  served (one synchronous answer).
- `n7`/`n9`: no header with count and meal/time, hints are read-only text (answer chips aren't served), every item is a
  tall card with its candidate list open, no "Zusammen" totals, Save and Discard are equal outline pills.
- `n8`: editing is inline, not a sheet.
- `n10`: after Save the cover closes and the normal diary reloads; no "gespeichert · Rückgängig" banner, no photo mark
  (although `input_method` is served).
- `n11`: `no_food` and `failed`/`unclear` already have their own messages with another photo or search; layout only.
- `n12`–`n14`: round 1's points stand (Q38–Q44); the meal-type row (Q41) shipped.

| Ticket | Frames | New or changed SwiftUI | Data | Size |
| --- | --- | --- | --- | --- |
| B0 Device draft mode | all | Debug only: compile the Nutrition fixture diary for devices (today `#if DEBUG && targetEnvironment(simulator)`), and a launch argument that, in that fixture, lifts the two Demo refusals (picker entry, capture), routes the flow to `MockMealPhoto.API` with an upload stub, treats consent as granted and writes the confirmed meal into the fixture's meal store | fixtures | M |
| B1 Method sheet | `n1`, `n2` | *`MealLogMethodSheet`* (Foto aufnehmen · Suchen · Barcode scannen; "Zuletzt gegessen" per B-3) opened by a leading "Mahlzeit erfassen" pill on Nutrition; the picker keeps search and barcode | existing routes | S |
| B2 Camera | `n4` | *`MealPhotoCameraView`* on AVFoundation in place of `MealPhotoCamera` (`UIImagePickerController`): framing guide, flash, library shortcut, shutter; keeps the privacy cover and the permission paths | none | M |
| B3 Analysis | `n5`, `n6` | `MealPhotoAnalysingView`: the photo with a scan treatment and two honest lines ("wird gesendet" while the upload runs, then "wird erkannt"); needs upload progress from the transport (URLSession task progress), which `MealPhotoTransport` doesn't expose today | `NutritionRecognitionDraft.state` | S |
| B4 Review | `n7`, `n9` | `NutritionPhotoReviewView`: header (photo, "N Lebensmittel erkannt", AI provenance, meal/time row); hints as one "Hinweise" card; compact item rows (name, amount, pencil, details, one confidence mark); a "Zusammen" card (B-4); Save as the primary pill, Discard as the header ×, the open-hints notice | items, `candidates[].proposed_portion.{kcal,protein_g,carbs_g,fat_g}` | M |
| B5 Item editor | `n8` | *`PhotoItemEditorSheet`*: amount stepper with unit chips from the catalog's portions, the candidate list, search for another food, remove; edits staged until "Übernehmen" | `candidates[]`, food detail portions | S |
| B6 Saved | `n10` | Nutrition after save: "Mittagessen gespeichert · Rückgängig" (undo deletes the meal through the diary's delete route) and a photo mark on the meal row | `NutritionMeal.input_method` | S |
| B7 Outcomes | `n11` | restyle the `no_food` and `failed` messages to the frame (reason, "Neu aufnehmen", "Manuell erfassen") | `state`, `failure_reason` | S |
| B8 Diary, search, food, goals | `n1`, `n12`–`n14` | energy as the hero (`.numberLarge`) with inline macros; one meals card; search field closer to the header; the energy hero on the serving preview; the rest per round 1's Q35–Q44 | `NutritionDaily.nutrients`, food search, food detail | M |

Flags: `nutrition.recognition` with `nutrition.enabled` or `nutrition.diary_enabled` (B2–B7); diary flags only (B1,
B8). **Size L** (B1–B8 ≈ 6–8 days). **B0 is the fastest way to put the flow on the owner's phone.**

Risks: B2 widens the privacy surface (camera session lifetime, the app-switcher cover, the permission copy): security-
privacy-reviewer; B4 at AX3 with long German food names; nothing can be checked against the real model until the
platform puts an account on the alpha list; 13 Dec: B0, B6 and B7 fit before the stop if pulled forward, the rest after.

Owner decisions: B-1 to B-6 (§4).

Figma moves: `n5`/`n6` as one screen with two honest steps; hints as text without answer chips (or mark the chips as
pending a contract change, B-5); no item-level plausibility callout ("0,5 ml → 0,5 l?" isn't served); "≈" totals only
from served candidate values; the catalog's words (`Mahlzeit erfassen`, `Mahlzeit prüfen`, `Verwerfen`, `Erlauben`,
`Nicht erlauben`); a balanced consent choice with Anthropic (USA) named (rule 2); draw the declined, offline,
quota-used-up, expired and no-match states the app has; `n12` without the "Zuletzt"/"Eigene" scopes (not served).

### C. The start screen (`o1`, `o2`, `o3`, `t1`)

**Which one the gap really is: `t1`, Today.** Today is the default tab after sign-in; `o2`/`o3` belong to the
signed-out route and the owner, signed in, doesn't see them again; `o1`'s app counterpart, the orbit launch animation,
can play on a cold launch before Today, signed in or not. On Today the distance to the frame is largest:
- the frame puts the brief's stance ("Aufbauen") right under a compact orbit and one row of three tiles; in the app
  the tall orbit, two tall tiles and a full-width strain tile push the brief to the bottom edge of the first screen
  (`t1-scored.png`: the card starts at y ≈ 715, the stance below it);
- with `recovery.checkin` on and no check-in saved, the readiness centre is blank, Erholung reads "—" and a note
  explains it; sleep and strain arcs still draw (`t1.png`; round 1 had the flag off);
- no glass (slice D);
- the brief shows "10:00 PM–10:30 PM" in German, where the frame has "22:30"; check on the device whether the 12-hour
  clock is the simulator's region or a formatter bug.

`o1`–`o3` differ as a product choice, not as a defect (round 1's Q1–Q4): Figma has a landing ("Loslegen"), an intro
and a social-only account step; the app has one `WelcomeView` with the value lines and the ways in (Release: Apple and
Google; Debug also routes to Create account and Log in).

| Ticket | Frames | New or changed SwiftUI | Data | Size |
| --- | --- | --- | --- | --- |
| C1 Compact hero | `t1` | `OrbitGauge` compact variant (smooth tracks, ≈ 236 pt, numeral and label inside, the solid `.display` numeral instead of `DotNumeral` when scored); `TodayOrbitLabelRow` folds in; the score guide stays a button | `DailyScore.readiness/.recovery/.sleep_performance/.strain` | S |
| C2 One tile row | `t1` | `TodayTiles`: three equal `GlowTile`s at ≈ 92 pt, the strain ruler leaves the tile; a column at accessibility sizes | as today; Schlaf's headline per C-2 | S |
| C3 Compact brief | `t1`, `t4` | `BriefCard`: stance and "Warum" on one line; Train ruler with 0/7/14/21 and no "bisher" caption; Fuel macros on one wrapping line; Recover as one bedtime row (ruler, need and wake move to the Why sheet); `PillarConfidenceLine` flows | `CoachBrief.train.strain_target`, `.fuel.*`, `.recover.*`, `.confidence.*` (each can be null) | S |
| C4 Status link | `t1`, `t5` | `BriefStatusControl` leaves the card: a centred link with a 44 pt target | `GET/PUT /v1/me/status` (non-normal statuses need the flag and a policy naming status) | S |
| C5 Check-in due | `t1` | the hero when `RecoveryStatus.needs_checkin`: a "Check-in" action in the centre instead of a blank numeral and a note | `RecoveryStatus.needs_checkin` | S |
| C6 Landing (only if C-3 is yes) | `o1`, `o2`, `o3` | *`LandingView`* (orbit, wordmark, tagline, "Loslegen", "Ich habe schon ein Konto"), *`IntroView`* (the three-row card), a provider-only step with `AppleSignInButton`/`GoogleSignInButton` | none | M |

Flag: C1–C5 behind `today.redesign` (exists, off, read by nothing yet). **Size M** (C1–C5 ≈ 2–3 days), +M for C6.

Risks: the hero at AX3 (a numeral inside a ring); three tiles at ≈ 112 pt wide need the column fallback from the
first accessibility size; `TodayLayout`'s tests pin today's measurements and change with it; the readiness 7-day delta
is computed on the phone today (C-4). 13 Dec: C1–C4 are small enough for the beta if the owner wants them, dark behind
`today.redesign` until he opens it.

Owner decisions: C-1 to C-5 (§4).

Figma moves: `Tagesform` (not "Bereitschaft"); "Nicht ganz gut drauf? Status setzen"; the variants without a check-in
and without a brief; what follows the brief (My Day, check-in, trends) and the sync line under the header; for `o1`–`o3`
the catalog's words ("Konto erstellen"), Apple's own button label ("Mit Apple fortfahren"), the Google button as built,
and no fixed eight-step bar (first run counts the account's own steps).

### D. The glass look (every frame)

The most visible "and more": every frame has translucent cards with a gradient rim, colour tiles with the same rim,
and soft light behind the content (`tokens.md` → Glass, decided 2026-12-03 for the app). None of it is built.

| Ticket | New or changed SwiftUI | Size |
| --- | --- | --- |
| D1 Components | a *`GlassSurface`* background (fill `textPrimary` 6 %, the 1 pt gradient rim, the top highlight; blur per D-2) used by `Card`, `NeutralTile` and `GroupedCard`; the rim on `GlowTile`; *`BackgroundLight`* (static blurred ellipses per tab, colours per `tokens.md`); Reduce Transparency → opaque `surface`, no light | M |
| D2 Measurements before the flag opens | contrast of `textSecondary`/`textTertiary` on the lightest spot a card can sit on (raise the fill or lower the light until 4.5:1); scroll cost on the longest lists (Activities, Profile, Fitness) with and without blur (performance-profiler) | S |
| D3 Rollout | one remote flag for the whole app (*`app.glass`*), captures of every tab at default and AX3 | S |

Data: none. **Size M.** Risks: contrast (the brief's rule 3 wins over the look), blur cost per frame on long lists,
sheets on sheets. 13 Dec: not with B0 and C1–C4 in the same three days; first after the beta (D-1), so that A, B and
the rest are built on the glass components rather than restyled later.
Owner decisions: D-1, D-2 (§4). Figma moves: nothing (the frames already draw it); app tokens stay (`tokens.md`; reversed on 2026-12-08: the app
takes Figma's values, ADR 0030).

### E. Today's sheets and details (`t2`–`t7`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| E1 Sheet header | `t4`, `t5`, `t6`, `t7`, `f2`, `p1` | `SheetHeader`/`SheetFrame`: title leading, close trailing (44 pt), primary action as a bottom pill; sheets sized to their content (round 1 §5.0) | — | S |
| E2 Status sheet | `t5` | `AthleteStatusSheet`: icon-led rows, "Speichern" as the bottom pill; keeps "Kein Status" and the until-date | `GET/PUT /v1/me/status` | S |
| E3 Check-in | `t6` | `CheckinSheet`: Save at the bottom, a short estimate note before saving; keeps both 1–10 scales and soreness (contract) | `RecoveryCheckinPut` | S |
| E4 Why sheet | `t4` | `CoachWhySheet`: stance and summary first, then the pillars | `CoachBrief.*` | S |
| E5 Quick log | `t7` | explicit labels for the eligible routes ("Morgen-Check-in" when due); weight/status shortcuts per round 1's Q20 | — | S |
| E6 Recovery and strain pages | `t2`, `t3` | only if round 1's Q15/Q16 say so: *`RecoveryDetailView`* (14-day line from `DailyScore.recovery`, factors), *`DayStrainDetailView`* (strain on the served target, zones, activities) | personal recovery range, usual respiratory rate and "noch …" are **not served** | M each |

Flags: under `today.redesign` with C. **Size M** without E6. Owner decisions: E-1 (§4); round 1's Q15, Q16, Q18–Q20.
Figma moves: the five statuses and the catalog's words (`t5`), the 1–10 scales and soreness (`t6`), no "noch …" (`t3`).

### F. Fitness beyond the muscle map (`f1` lower half, `f2`–`f6`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| F1 Strain tile | `f1`, `f4` | `StrainHeroView` on a `GlowTile` with the solid numeral; the personal target band on the ruler; **decode `DailyScore.strain_target`** (D331, served behind the recommendation flag since 2026-11-30; not in the app's model) | `DailyScore.strain`, `.strain_target` | S |
| F2 Activities | `f1` | one `GroupedCard` of activity rows with chevrons instead of separate tiles; relative day + duration | `Workout`, `SessionSummary` | S |
| F3 Cardio page | `f1`, `f6` | cardio after activities; *`FitnessCardioDetailView`*: VO₂ max hero, 90-day line from the days range, the RYFT Age contribution link | `DailyScore.vo2max`, `.vo2max_delta_7d`, `.hrr_bpm`; expected band **not served** | M |
| F4 Load page | `f5` | *`TrainingLoadDetailView`* for the cardio part (the muscular part is A5; shares *`LoadDial`* and the chart) | `training_load.cardio.*`; one combined load and the "30 % jump" marker **not served** | M |
| F5 Workout detail | `f4` | summary (strain, duration, distance, date) before zones; heart-rate trace in `metricStrain` before zones; zones 1→5 with continuous bars; no tab bar (round 1's Q31) | `WorkoutDetail.*`; pace **not served** | S |
| F6 Start and live cardio | `f2`, `f3` | a sport picker and a live cardio screen are a product decision (round 1's Q29); live "Belastung bisher" is **not served** | — | L, not planned |

**Size M** (F1–F5). F1 and F5 fit before 13 Dec if pulled forward. Owner decisions: round 1's Q27–Q34 stand; nothing
new. Figma moves: no Watch-start promise (`f2`), no pace (`f4`), `Trainingsbelastung` with two parts and no 30 % marker
(`f5`), `Ausdauerfitness` without expected band or watch attribution (`f6`).

### G. Sleep (`s1`–`s4`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| G1 Night card | `s1`, `s2` | `SleepDay`: share of need first (`sleep_performance`), duration supporting; the stages as discrete blocks on a clock axis with the duration bars in the same card (`HypnogramPlot` variant) | `DailyScore.sleep_performance`, `SleepDetail` segments | M |
| G2 History order | `s4` | the duration chart first | `SleepRange` | S |
| G3 Pages or modes | `s2`–`s4` | per round 1's Q21 | — | M if pages |

Not served (Figma moves): a 14-day range (`range=week|month` only), mean need on the range, midpoint spread and
earliest/latest midpoints, HRV and respiratory night tiles as drawn, a minutes-short figure; and the catalog's stage
names. **Size M.** Owner decisions: round 1's Q21–Q26 stand; C-2 (share of need vs hours) applies here too.

### H. First run (`o4`–`o9`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| H1 Goal step | `o4` | a first-run *`GoalStep`* (five icon-led rows, "Weiter", "Später"); new `FirstRunStep` case after About you, counted by `FirstRunPlan` | `User.goal`, `PATCH /v1/me` `goal` (served; send only when the last `GET /v1/me` had the key) | S–M |
| H2 About you, Health, Wear | `o5`, `o6`, `o7` | round 1's app moves: one form block for the fields, the heart inside the data list, a divided list for devices | as today | S |
| H3 Finish screen | `o9` | only if the owner wants it (H-2): three "what fills in when" rows | baselines, `training_load.*.days_with_data`, `RyftAge.locked.progress` (all served) | S |

Not built: the eight-step bar as drawn (first run counts the account's own steps, rule 2), category switches on the
notification step (`o8`, round 1's Q10). **Size M.** Owner decisions: H-1, H-2 (§4). Figma moves: skip on About you
and Wear, the Health primer before iOS's sheet, no height, neutral progress with a spoken caption.

**Changed 2026-12-08 (light mode program, ADR 0030):** Figma wins, so the progress keeps the frames' look: the active
step is the volt marker (with the 1 pt ink outline in light), done steps are ink, upcoming ones `ring`. It still counts
the account's own steps, not a fixed eight, and keeps the spoken caption ("Step 3 of 6").

### I. Insights and RYFT Age (`i1`–`i6`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| I1 Period pills | `i1` | `InsightsPage.rangePicker`: three separate pills (44 pt) instead of one segmented track; "7 Tage" where it fits | `TrendRange` | S |
| I2 Compact trends | `i1` | a *`TrendSummaryRow`* list (icon, metric, trailing figure, chevron) above or instead of the expanded `TrendCard`s; each row opens its metric | `TrendSeries.points`, `.avg` | S |
| I3 HRV detail | `i4` | the reading as the leading number and one plot when expanded; a page only if round 1's Q47 says so | `Trend` baseline and window stats (bounds and prior-window delta **not served**) | S |
| I4 Habits | `i6` | compact rows with the effect and its interval, a detail per habit per round 1's Q46/Q49 | `BehaviorImpact` (HRV in %, sleep in points, with intervals) | S–M |
| I5 RYFT Age | `i2`, `i3` | keep the later Age spec (#171); see "Other findings" for the rescore answers it drops | `RyftAge` | S |

Not built and not planned: one featured insight instead of the stack (round 1's Q45 decides), the weekly review row
(`i5`, not served). **Size M.** Figma moves: the Age frames to the #171 spec (interval band, four confidence inputs,
served what-ifs, "Aus Apple Health", catalog words: `Verlässlichkeit`, `Herzzonen-Minuten`, `Ausdauerfitness (VO₂max)`,
`So wird es berechnet`); `i4` without numeric usual bounds and device attribution; `i6` with the 90-day window, both
sample thresholds, the served units and intervals.

### J. Profile (`p1`–`p7`)

| Ticket | Frames | Change | Data | Size |
| --- | --- | --- | --- | --- |
| J1 Profile sheet | `p1` | `SheetHeader` with a trailing close (44 pt) instead of "Fertig"; leading icons on the settings rows | — | S |
| J2 Body page | `p2` | the weight row shows its measurement date | `User.weight_measured_at` | S |
| J3 Devices and sync | `p3` | Apple Health first, then trackers and sync | as today | S |
| J4 Plus row | `p1`, `p6` | the Plus page and introduction exist (`PlusProfilePage`, `PlusIntroductionView`, behind `plus.enabled`), hidden in Demo; compare on a signed-in account | `User.plus`, `RemoteConfig.plus` | — |

Owner's earlier questions stand (round 1's Q51–Q60: grouping, goal and height in Profile, the help menu). **Size S–M.**
Figma moves: `Körper und Grundwerte`; the unrequested Apple Health state; the rollout state before push settings, the
four server push categories, saved quiet hours; Plus with the entitlement states the app has.

### K. Not buildable until the platform serves it

| Frame | Missing contract | Where to ask |
| --- | --- | --- |
| `c1` Coach fragen | a chat route (only the Plus key `coach.ask` exists) | platform design first (round 1) |
| `i5` Wochenrückblick | a weekly-review route (only `coach.weekly_review`) | platform design first |
| `f3` Training läuft (cardio) | live cardio recording and live strain | product decision (round 1's Q29) |
| `f9`/`f13` "Letzte Einheit", `f10` "Verteilung" | muscle → session link, load by body region | `docs/API_REQUESTS.md` if the owner wants them (A-7 style) |
| `n7` answer chips, `n2` recents | structured clarification options, a recents list | `docs/API_REQUESTS.md` (B-3, B-5) |

### Other findings (not design, but found on the way)

- **RYFT Age drops two served answers.** `RyftAgeViewModel` returns nothing for `locked`/`not_enough_data` when both
  `locked.progress` and `window` are null, which is exactly what the rescore rule (D339/D351, 2026-12-03) can serve.
  The Age card then shows nothing instead of "collecting". A fix ticket (S) for the next Age pass.
- **`DailyScore.strain_target` (D331) isn't decoded.** The served personal target could drive the strain ruler's band
  on Fitness and Today without the coach brief (F1).
- **12-hour times under German.** The brief's bedtime ("10:00 PM–10:30 PM") and the check-in sheet ("11:00 PM — 7:00
  AM") show 12-hour clocks with `de_DE` on the simulator; the frames use 24-hour. Check on the iPhone; if it shows there,
  it's a formatter bug (S).
- `today.redesign` and `physiology.card` are reserved flags that no screen reads yet.

## 3. Data: what the contract serves

Read from `../plattform/docs/API.md` and its changelog on 2026-12-08 (line numbers there), and the app's wire models.

| Need | Status | Field or route |
| --- | --- | --- |
| Muscle freshness per muscle | served (D309, 2026-11-27) | `DayDetail.muscles[]`: `muscle`, `freshness`, `state`, `last_trained_at`, `sets_7d`; `null` until the first session. API.md's Fitness section still says "not served yet" (L3524): `docs/API_REQUESTS.md` MM1 stays open until production is confirmed |
| Muscular and cardio load | served (D304 shape, D308 on 2026-11-27) | `DailyScore.training_load.{cardio,muscular}`: `acute_7d`, `chronic_28d_weekly`, `ratio`, `optimal_low`, `optimal_high`, `state` (null while building), `days_with_data`, `window_days` |
| Daily muscular load | served per day detail | `DayDetail.strain.muscular_trimp` (integer; a 7-bar chart needs 7 reads and won't sum to `acute_7d` exactly) |
| Muscular load per session | served (strength sessions only) | `SessionSummary.muscular_trimp`, `Workout.muscular_load` for an attached session |
| Muscle → session link, load by body region, run/ride muscular contribution | **not served** | — (`f9`/`f13` "Letzte Einheit", `f10` "Verteilung", "Größte Beiträge" for runs and rides) |
| Profile sex for the figure | served | `User.sex` (`female`, `male`, `unspecified`, or absent) |
| Strain target | served behind `today.recommendation` | `CoachBrief.train.strain_target.{min,max}`; also `DailyScore.strain_target` (D331), **which the app does not decode yet** |
| Remaining to target ("noch 2,8") | **not served** | — |
| Expected VO₂ max | served inside RYFT Age only | `RyftAge.components[vo2max].expected` (behind `age.enabled`; live state unclear) |
| Readiness change vs 7 days | **not served** (the app computes it today) | — |
| Meal recognition | served for the gated alpha (D370–D374, D2 2026-12-07; allow-list documented empty) | `POST /v1/nutrition/recognition/image` → `NutritionRecognitionDraft` (synchronous, one answer, no stages); `GET`, `DELETE`, `POST …/confirm` |
| Recognised item | served | `label`, `kind`, `quantity`, `unit`, `assumptions[]`, `alternatives[]` (text), `recognition_confidence`, `portion_confidence` (low/medium/high), `candidates[]` with `proposed_portion` (`kcal`, `protein_g`, `carbs_g`, `fat_g`, all optional) |
| Clarification answers (`n7` chips) | **not served** | `clarifications` is `[string]`, "hints, never a step that blocks the confirm" (L1024) |
| Draft meal totals | **not served** as a total | per-candidate `proposed_portion` values only |
| Photo provenance on a saved meal | served | `NutritionMeal.input_method` = `photo_capture` / `photo_import` |
| Recent foods as a list (`n2`, `n12`) | **not served** | only ranking (`match_basis: recent`) and `last_used_portion` / `last_used_selection` per food |
| Goal for first run (`o4`) | served (D304/D306) | `User.goal`, `PATCH /v1/me` `goal`: `health`, `endurance`, `strength`, `body_composition`, `performance`, `null` |
| Weekly review (`i5`), coach chat (`c1`) | **not served** | only the Plus feature keys `coach.weekly_review`, `coach.ask` (D362–D365) |

## 4. The owner's decisions

New in this round. Round 1's Q1–Q60 stand as accepted; where a slice depends on one, it names it.

**Order and the beta**
- **R-1** Which slices before the 13 Dec stop, if any. About three working days are left (merged by 11 Dec), with
  review. Recommended: **B0** (the photo log on your phone, Debug only, M) and **C1–C4** (Today's first screenful, dark
  behind `today.redesign`, 4 × S). Everything else after the beta, in the order D, A, B, F, E, G, H, I, J (the glass
  first, because every later screen should be built on it).
- **A-0** The muscle map right after the glass (recommended), or another slice first.

**Muscle map (A)**
- **A-1** Figure for `Sex.unspecified` or no sex: male (default), female, or a neutral outline.
- **A-2** Shoulders: Figma splits the shape into front, side and rear (recommended), or the app colours the one shape
  with the lowest freshness of the three.
- **A-3** Nacken and Schienbein: keep as grey, non-tappable shapes (default) or remove them.
- **A-4** Fitness opens with the figure above the day's strain (the frame), or strain first and the figure second
  (recommended for the beta: strain is the number people check daily).
- **A-5** A minimum strength of 0.5 for fatigued muscles (recommended).
- **A-6** Load mode: all 18 sorted by sets (recommended) or a collapsed tail ("5 weitere mit 3 bis 5 Sätzen") whose
  cut-off nobody has defined.
- **A-7** `f10` "Letzte 7 Tage": seven day reads (integer bars that won't sum to the headline), an API request for a
  daily series, or no chart (recommended until the series is served).

**Photo log (B)**
- **B-1** The system camera (today) or a RYFT camera with a framing guide (`n4`, B2).
- **B-2** Analysis: two honest steps (recommended), or ask the platform for staged results.
- **B-3** "Zuletzt gegessen" in the method sheet: request a recents list from the platform, or drop the row.
- **B-4** "Zusammen" on the review: add up the served candidate values (`kcal`, `protein_g`, `carbs_g`, `fat_g`) of the
  chosen matches on the phone with "≈" and a note when an item has no value, or ask the platform for draft totals, or
  leave the card out. (The app avoids computing figures; this is arithmetic on served values, as the diary already does
  for a meal's kcal.)
- **B-5** Clarification chips: request structured answer options, or keep hints as text (the contract today).
- **B-6** Who gets the alpha: put your own account on the `nutrition.recognition` allow-list (platform operator), so
  the real flow runs on your phone after the 2026-12-08 privacy version is published.

**Start screen (C)**
- **C-1** Today's first screenful as in the frame (compact hero, one tile row, the brief in view): yes (recommended).
- **C-2** Schlaf tile headline: hours asleep (today) or share of need (frame; served). Round 1's Q13, still open.
- **C-3** A signed-out landing and intro before the account step: no for the beta (recommended; seen once).
- **C-4** The readiness change vs 7 days is computed on the phone: drop it from the hero, or request it.
- **C-5** When a check-in is due: a "Check-in" action in the hero (C5), or today's note.

**Glass (D)**
- **D-1** The glass as the first slice after the beta (recommended), or in the beta instead of C1–C4.
- **D-2** If blur costs frames on long lists: a system material, or fill and rim without blur.

**First run (H)**
- **H-1** A goal step in first run (served; recommended after the beta), or keep the goal in the coach's setup only.
- **H-2** A finish screen (`o9`): yes or no (recommended no: first run already ends on Today with its own empty states).

**Sheets (E)**
- **E-1** The shared sheet header (title leading, close trailing, primary action as a bottom pill) for every sheet,
  including RYFT Age's method sheet, whose later spec (#171) chose a leading close: round 1 accepted "app moves" for
  the header; confirm it covers the Age sheets too.

**Insights and Profile (I, J)**
- Round 1's Q45–Q60 stand. Nothing new to decide, except fixing the RYFT Age rescore answers (Other findings): yes.

## 5. What Figma must change instead of the app

By rule (brief.md): 1 contract, 2 privacy and gates, 3 accessibility, 4 tokens, 5 catalog. Round 1's §7 list still
applies where not repeated. Hand these keys to the designer session.

| Key | Change | Rule |
| --- | --- | --- |
| all | The glass is kept on the dark page `Prototyp` (the light page `Hell · App` has solid cards and no background light, ADR 0030 §5); type sizes and muted text colours per `tokens.md`; `Erkenntnisse`; 44 pt targets; draw loading, empty, offline/stale, gated and building states | 3, 4, 5 |
| `o1`–`o3` | The catalog's words ("Konto erstellen"); Apple's own button label; the Google button as built; no fixed 8-step bar (first run counts the account's own steps) | 2, 5 |
| `o4`–`o8` | Skip on About you and Wear; the Health primer before iOS's sheet with the honest write disclosure; ~~neutral progress~~ the frames' progress (volt active step, decided 2026-12-08, §2 H) with a spoken step caption, counting the account's own steps; no height (not served) | 1, 2 |
| `t1` | `Tagesform`; "Nicht ganz gut drauf? Status setzen"; the variants without a check-in and without a brief; the sync line; what follows the brief | 1, 2, 5 |
| `t2`, `t3`, `f1` | No "noch …" (not served); the target band only from `strain_target`; no personal recovery range | 1 |
| `t5`, `t6` | Five statuses incl. "Kein Status", the catalog's words; the 1–10 scales and soreness | 1, 5 |
| `f1`, `f7`–`f13` | No anatomy toggle; ~~shoulders split into three~~ one shoulder shape per side (A-2, 2026-12-08); the catalog's muscle names; "Diese Woche · üblich" → two-part load; no "erwartet" on Fitness; no "Letzte Einheit"; no "Verteilung"; muscular load "aus protokollierten Sätzen"; contributions from strength sessions only | 1, 5 |
| `f2`–`f6` | No Watch-start promise; no pace; `Ausdauerfitness`; no expected band or watch attribution; two load parts, no 30 % marker | 1, 5 |
| `n2`–`n11` | Hints as text (no answer chips) or marked as pending a contract change; one analysis screen with honest steps; no plausibility callout; totals only from served values; the balanced consent with Anthropic (USA); the catalog's words; the declined, offline, used-up, expired and no-match states | 1, 2, 5 |
| `n12`–`n14` | No "Zuletzt"/"Eigene" scopes; `Tägliche Nährstoffziele` as an editable form; no computed breakdown | 1, 5 |
| `s1`–`s4` | Week and month only; no mean need or midpoint figures; the catalog's stage names | 1, 5 |
| `i1`–`i6` | The Age frames to the #171 spec; the catalog's Age words; `i4` without numeric bounds or device; `i6` with the 90-day window, both sample thresholds, served units and intervals; the weekly-review row marked as future | 1, 5 |
| `p1`–`p7` | `Körper und Grundwerte`; the unrequested Apple Health state; the rollout state and the four server push categories; Plus with the entitlement states and StoreKit prices; `Neuigkeiten`, `Ein Problem melden` | 1, 2, 5 |


## 6. The device draft: a Debug build on the owner's iPhone

**What exists.** A Debug build has **Profil → Geräte und Sync → Erweitert → Feature flags** (`FeatureFlagsDebugView`,
`#if DEBUG`; not in TestFlight or the App Store). Every flag the app knows has a switch. A switch you touch becomes a
*local override* (orange "Local override"): it is stored on the phone (`flags.overrides`), wins over the platform's
value at once, survives relaunches and Demo/account switches, and Release builds ignore it. "Use the platform's value"
undoes one, "Clear all overrides" all of them. **No code change is needed to switch the flags on a device.**

### Once, on the Mac

1. A clean checkout of `main`. The main checkout has uncommitted work from another session today, so use a fresh
   worktree: `git fetch && git worktree add build/wt-device origin/main`, and copy `Config/Debug.xcconfig` into it.
2. Fonts: run `make fonts` in that checkout. The main checkout's `Ryft/Resources/Fonts/` is empty, and without Satoshi
   RYFT's text falls back to SF Pro Rounded, which would make every screen look off-brand.
3. Open its `Ryft.xcodeproj` in Xcode.

### Each time

1. Scheme **Ryft**, destination **your iPhone** (cable, or the same Wi-Fi once paired). Run uses **Debug**.
2. Signing: already set in the project (Automatically manage signing, team **M77SKHKG63**, bundle id
   `dev.timkrebs.ryft`). No capability to add for this.
3. First time on this phone: Developer Mode on (Einstellungen → Datenschutz & Sicherheit → Entwicklermodus, restart),
   and "Vertrauen" when the iPhone asks about the Mac.
4. **⌘R.** The Debug build installs as the same app as TestFlight and replaces it. Before that, open the TestFlight
   build and let it finish syncing (the line under the header shows the last sync, nothing pending), so nothing waits
   in a local queue. To go back, install from TestFlight
   again.

### In the app

1. With `app.structure_v2` off, Profil is a tab; with it on, the avatar top right. Open **Profil → Geräte und Sync →
   Erweitert → Feature flags**.
2. Switch on: `app.structure_v2`, `coach.enabled`, `today.recommendation`, `today.redesign`, `today.my_day`,
   `nutrition.enabled`, `nutrition.diary_enabled`, `nutrition.recognition`, `hydration.enabled`, `plus.enabled`,
   `age.enabled`, `recovery.checkin`, `physiology.card`. Go back; if a screen hasn't changed, switch tabs or relaunch.
3. **Demodaten** (same card, Erweitert) shows mock data like the captures here. Off, you see your own account, where
   the platform's gates still apply.

Alternative: Xcode → Product → Scheme → Edit Scheme → Run → Arguments: `-RyftFlags app.structure_v2,coach.enabled,…`
(on for that launch only; it also wins over the switches) and `-demoMode YES`.

### What the switches alone will not show

| You want to see | On your phone today | Why | What would show it |
| --- | --- | --- | --- |
| Muscle map (A) | nothing new | not built | A1–A3 behind `fitness.muscle_map` |
| Today as drawn (C) | today's layout | not built; `today.redesign` and `physiology.card` are read by no screen yet | C1–C4 |
| Nutrition diary | Demodaten: "Ernährung ist nicht Teil der Demodaten" | Demo has no diary; the fixture diary is compiled for the simulator only | your account with Nutrition access, or B0 |
| Photo log (B) | hidden | Demo hides the entry and refuses capture; on your account it needs the alpha allow-list, `ai_consents.meal_photo` served, the `nutrition.photo` feature (free or Plus), a birth year 19+ years back, and your health-data and AI consent | **B0** (Debug draft mode, M), or the operator puts your account on the allow-list once the 2026-12-08 privacy version is live (B-6) |
| Coach brief, RYFT Age, status | Demodaten: mock content | on your account: the `today.recommendation` allow-list, Age's flag and consent, status consent | Demodaten |
| Glass (D) | nothing | not built | D1 behind `app.glass` |
| `o1`–`o3` | — | signed-out screens; don't sign out of your real account for them | the captures in `shots/r2/` |

**Minimal change for a photo-log draft on the device (B0, M, Debug only):** compile the Nutrition fixture diary for
devices (today `#if DEBUG && targetEnvironment(simulator)`); add a launch argument that, inside that fixture, lifts the
two Demo refusals (picker entry and capture), routes recognition to `MockMealPhoto.API` with an upload stub and a
granted consent, and writes the confirmed meal into the fixture's meal store. With it, camera → analysing → review →
save → diary runs on the phone with the real camera and mock recognition. The "first UI draft" of A and C needs their
first tickets (A1–A3, C1–C4) built behind their flags; the switches above then show them.

## 7. How this was done

- **App.** `main` at `c584ae05` (Hydration B2), Debug build, simulator iPhone 16 (393 × 852 pt), iOS 27.2, German
  (set inside the simulator only), Demo data on, and the 13 flags of the brief on through the Debug local override
  (`-RyftFlags`, the launch form of Profile → Feature flags; `p4` also needed `notifications.reminders`, and
  `t1-scored` drops `recovery.checkin`). Captured by a throwaway XCUITest and, where Demo data can't
  reach a state, by throwaway hosted renders of the views' own previews; both were deleted after the run. Index:
  [`shots/r2/index.md`](shots/r2/index.md).
- **Figma.** Codex read every frame with the Figma MCP server (`get_screenshot`, `get_design_context`) and wrote a
  structured description per frame (structure, spacing, type and colour roles, states, copy). Figma's prototype links
  could not be read (the MCP's `use_figma` was refused), so the "opens …" destinations are inferred from the controls.
- **App code.** Codex inventoried the code behind the 26 priority frames (views, components, gates, catalog strings,
  wire fields).
- **Contract.** Codex read `../plattform/docs/API.md` and its changelog for the questions in §3 (served or not, with
  line references). The app's wire models (`Networking/Models.swift`, `Models+Coach.swift`) were the second source.
- **Comparison.** Codex compared each frame with its captures, the code and round 1, in seven batches (≈ 10 frames
  each; the 26 priority frames in full, the others briefly), under the brief's order of rules (contract, privacy and
  gates, accessibility, app tokens, string catalog, then the prototype) and `tokens.md`'s settled mappings. Sample
  numbers, names and demo content never count.
- **Spot checks by the lead** (three per batch, against the PNGs and the code; my own Figma access was refused in this
  run, so the Figma side was checked against Codex's frame description, round 1's notes and `muscle-map/ui.md`):
  listed in §8. All held unless noted there.
- Round 1's 60 questions were accepted on 2026-12-04; five were built for the beta (Q5, Q11, Q12, Q14, Q41, see
  `docs/STATUS.md`). This round names a round-1 question where it applies and does not reopen it.

## 8. Spot checks

Three entries per batch, checked by the lead against the PNGs in `shots/r2/`, the code and, for the Figma side,
Codex's frame description, round 1's §5 and `muscle-map/ui.md` (direct Figma access was refused in this run).

| Batch | Entry | Checked against | Result |
| --- | --- | --- | --- |
| Muscles | `f7`: three shoulder rows, the explanation above the cards, sets only in VoiceOver | `shots/f7.png`, `r2/f7.png`, `FitnessSectionViews.swift` | holds |
| Muscles | `f9`: a row tap opens nothing | the capture run's tap on `fitness.muscle.chest`; the row is `accessibilityElement(children: .ignore)` with no action | holds |
| Muscles | `f10`: Figma 126 with band 72–117, "Verteilung", contributions; app 118 "Unter dem optimalen Bereich" on an inline ruler | `r2/f10.png`, round 1 §5 `f10`, `muscle-map/ui.md` §5 | holds |
| Start | `o1`: the held launch shows the orbit alone in metric colours | `r2/o1.png` | holds |
| Start | `o2`: the welcome tagline "Für deine Bestleistung entwickelt." and the value lines | `r2/o2.png` | holds |
| Start | `t1`: the brief starts at the bottom edge of the first screen; no "noch …" in the frame | `r2/t1-scored.png`, the frame description | holds |
| Photo log 1 | `n3`: two equal outline buttons, decline first, Anthropic (USA), the policy link | `r2/n3.png` | holds |
| Photo log 1 | `n2`: no photo row in Demo | `r2/n2.png`, `MealPhotoPickerEntry` | holds |
| Photo log 1 | `n7`: item cards with an open candidate list, no totals, Save and Discard as equal outline pills | `r2/n7.png` | holds |
| Photo log 2 | `n8`: no recent-foods list is served | the contract check (§3) | holds |
| Photo log 2 | `n11`: `no_food` and `failed`/`unclear` are separate, both with a message | `r2/n11.png`, `r2/n11-unclear.png`, the contract | holds |
| Photo log 2 | `n13`: the meal-type row (Q41) is there | `r2/n13-2.png`, the capture index | holds |
| Today, Sleep | `t5`: five statuses incl. "Kein Status", Save disabled until a change | the capture index (read from the screen during the run) | holds |
| Today, Sleep | `t7`: "Schnell erfassen" with "Wasser hinzufügen", no meal row in Demo | the capture index | holds |
| Today, Sleep | `s4`: Week and Month only | the capture index, round 1, the contract (`range=week\|month`) | holds |
| Fitness | `f5`: the app's section is "Trainingsbelastung" | `r2/f5.png` | holds (the capture index said "Trainingslast"; corrected there) |
| Fitness | `f6`: "Ausdauerfitness", VO₂ max and heart-rate recovery inline | `r2/f10.png` | holds |
| Fitness | `f4`: pace isn't served | round 1 §5 `f4`, the contract | holds |
| First run | `o4`: no goal step; `User.goal` is served | `FirstRunPlan.swift`, the contract (§3) | holds |
| First run | `o6`, `o8`: renders, not reachable in Demo | the capture index | holds |
| First run | `o7`: two-column tiles, skip present | round 1 `o7`, `r2/o7.png` | holds |
| Insights | `i2`: the app drops `locked`/`not_enough_data` answers without `progress` and `window` | `RyftAgeViewModel.swift` lines 41–52 | holds |
| Insights | `i3`: the catalog's title "So wird es berechnet" | `r2/i3.png`, round 1 | holds |
| Insights | `i1`: one segmented track with "7 T / 30 T / 90 T" | `r2/i1.png` | holds |
| Profile | `p1`: "Fertig" trailing, labelled groups, no Plus row in Demo | `r2/p1.png`, the capture index | holds (the groups are Du, Allgemein, Daten, Ressourcen; the comparison said five) |
| Profile | `p6`: the Plus page and introduction exist, hidden in Demo (`PlusProfilePresentation.showsSlot`) | the capture index, `r2/p6.png` | holds |
| Profile | `p7`: the row opens "Ein Problem melden" directly | `r2/p7.png` | holds |

The fact check of this document's slices against the code and the contract (by Codex, before writing) corrected
about 20 statements; the main ones: the draft's candidates carry protein, carbs and fat as well as kcal; an upload
step isn't observable without transport progress; B0 is M, not S; `DailyScore.strain_target` is served and not
decoded.
