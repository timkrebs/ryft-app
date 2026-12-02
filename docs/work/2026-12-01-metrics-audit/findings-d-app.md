# Metrics audit, part D: the app's own numbers and what it claims

RFT-173 · 1 December 2026 · app `15f153f` (origin/main), platform docs as of `main` the same day
(`API.md`, `SCORING.md`, `ARCHITECTURE.md`, `RYFT_AGE.md`, nutrition docs 09 and 10, `scoring/changelog.json`).
Read-only: no behaviour and no string changed. Plan: `../docs/work/2026-12-01-metrics-audit/plan.md` (root repo).

## Summary

| Severity | Count | Meaning |
|---|---|---|
| S1 | 7 | A user sees a wrong number |
| S2 | 11 | The code deviates from its contract, its documented formula or its own documented rule |
| S3 | 21 | A text or label claims more than (or other than) the computation carries |
| S4 | 9 | A constant without a source, a metric without a pinned test, or a contract question to settle first |
| S5 | 34 | A note |

- The app computes no score: recovery, readiness, strain, sleep, RYFT Age and nutrition totals are shown as served.
  What it does compute is listed in the register (section 2): formatting, deltas, chart scales, recorded-activity
  distance/pace/splits, e1RM in a live session, a volume before scoring, serving previews, the check-in's times, a
  few sleep fallbacks.
- The most common defect is **two rounding rules for one number**: `FormatStyle` (`Fmt.integer`, `MetricSpec`) rounds
  an exact half to even, `Double.rounded()` rounds it away from zero. A value served with one decimal that ends in .5
  can show as two different whole numbers on two screens (F-01).
- The most consequential contract gaps are on the way **into** the platform: HealthKit ids and deletions are never
  sent (F-08), body mass is not gated by `sync.fitness_types` (F-09), assisted sets are imported as unassisted
  (F-10). F-08 and F-10 move stored numbers when fixed.
- The claims are mostly honest: no user-facing text calls a number validated, accurate, clinical or a diagnosis, and
  the wellness disclaimer is in place in English and German. The problems are causal wording for an observational
  journal effect, one false purpose statement ("nothing else") and "unchanged" parameters for RYFT Age while the
  check against the paper is still open (section 4).
- The demo data behind the App Store screenshots contradicts itself in two visible places (section 5).
- Verified on a device: **nothing**. Every number here was checked by unit test on the simulator or by reading code.

## 1. Method

- **Six read-only auditors** (formatting and charts; sleep; recorded activities; Train, check-in and Nutrition;
  HealthKit into the platform; claims, RYFT Age and mock data), each with the plan's five checks and three hand-worked
  vectors per computation.
- **Tests that pass today** pin the correct behaviour: `RyftTests/AuditD/` adds 149 tests in six suites (section 6).
  Six `withKnownIssue` blocks state the correct value for a mock contradiction (section 5) and will report when the
  mock is fixed.
- **Every candidate S1/S2 and every Codex hit was reproduced** before it counted: a scratch suite per area (not
  committed) asserted today's actual, wrong value, and a pass proved the defect. 64 reproduction tests passed; the
  hits that did not reproduce, or could not be forced in a unit test, are marked so below.
- **Codex, blind recomputation** (one round each): `spec.md` + `vectors.json` written from the docs, not the code,
  for pace and splits, serving to nutrients, the delta label, the check-in's sleep dial and stage percentages. The
  production functions were run on the same vectors (`ScratchReproLead`).

| Calculation | Vectors | Codex vs app |
|---|---|---|
| Pace and splits | 4 recordings, 7 pace texts | All agree (incl. the 49 m remainder: no partial split, "6:37"). Pinned. |
| Serving to nutrients | 7 | All agree (94.64, 77.48, 47.32, 52, 110.58 kcal; fat `null`; no preview for ml without density or quantity 0). Pinned. |
| Delta label vs 7-day mean | 8 | 6 agree. D2 (1.8 %): the app says "Steady", the style guide says "—" (F-63). D8 (+2.5 ms): the app writes "+2 ms" (half to even), Codex "+3 ms" (F-01). |
| Check-in sleep dial | 9 incl. both 2026 DST nights | All agree, including the repeated hour (both take the first 02:30, F-56). Pinned. |
| Stage percentages | 6 | 3 agree. Where `pct` is missing the app's fallback uses one denominator for all four stages, the contract uses staged sleep for three and time in bed for awake (F-25). |

- **Codex, adversarial read** of the files in the brief, read-only, one round: 38 hits. 20 overlapped the auditors'
  (several with a new vector), 14 were new and reproduced (marked "Codex" in the findings), 4 did not reproduce or
  are by design.
- **Limits.** Codex ran from the worktree root (the companion picks the git root, not the blind folder); its log
  shows it read only the two blind files. `/tmp` was not writable in this session, so the blind folders were
  untracked folders in the worktree. `make config`/`make fonts` were refused; the xcconfigs were copied by hand.

## 2. Register: every place the app computes, converts, rounds or aggregates a number

Class: the app's own computations are arithmetic or display rules (no P/A/H class); a row that recomputes a served
number names the served field. "Pinned" names the test; `AuditD/…` is new in this PR.

### 2.1 Formatting, deltas, charts

| # | Number | Where | Computation | Served field | Pinned |
|---|---|---|---|---|---|
| R1 | Durations "7h 48m" | `App/Formatting.swift:41,49` | m/60, m%60, U+2212; from seconds `Int((s/60).rounded())` (half up) | `*_min`, workout start/end | FormattingTests; AuditD `durationBoundaries`, `durationFromSeconds` |
| R2 | Clock "7:48" | `Formatting.swift:56` | H:MM, nil → "–" | sleep minutes | AuditD `clockEdges` |
| R3 | Strain, load | `Formatting.swift:74`, `Train/TrainMath.swift:70` | FormatStyle, 1 dp, locale | `strain`, `muscular_trimp` | AuditD `strainFollowsTheLocale` |
| R4 | Percent | `Formatting.swift:79,84` | `"\(v)%"` (not locale-aware); `Int(v.rounded())` | scores, `pct` | AuditD `percentRounds` |
| R5 | Integer, decimal | `Formatting.swift:88,93` | FormatStyle 0/1 dp, **ties to even**, grouping | steps, kcal, HR, TRIMP | AuditD `integerAndDecimalUseTheUsersMark` |
| R6 | Time, day strings | `Formatting.swift:6,101` | device time zone (`.autoupdatingCurrent`) | timestamps, `day` | FormattingTests; AuditD `timesFollowTheGivenZone` |
| R7 | Distance | `Formatting.swift:113` | road unit, 1 dp; ≤0/nil → "–" | `distance_m` | AuditD `distanceRoadUnits` |
| R8 | Metric text per spec | `Design/MetricSpec.swift:37-50` | FormatStyle per metric's decimals (ties to even) | trend metrics | AuditD `metricTextPerSpec` |
| R9 | Score and strain bands | `MetricSpec.swift:67,79`, `Theme.swift:53`, `TodayTiles.swift:70` | ≥67/≥34; 10/14/18 | readiness, recovery, strain | AuditD `scoreBandsAgreeAcrossScreens`, `strainBands` |
| R10 | Threshold lines | `MetricSpec.swift:91,94` | [33, 67] | — | ChartStyleTests (F-47) |
| R11 | Delta and percent | `MetricSpec.swift:168-197`, `DeltaLabel.swift:89-133` | (cur−ref)/\|ref\|·100; nil at ref 0; flat < 2 %; newest valued day vs mean of the 6 days before; size via spec (ties to even), % via `rounded()` (half up) | trend points | ChartStyleTests; AuditD `deltaPercentFormula`, `flatBoundaryIsUnderTwoPercent`, `deltaTextPerMetric`, `sevenDayMeanSkipsAMissingNewestDay`; Codex blind |
| R12 | Y scales | `Design/ChartStyle.swift:33-65` | fixed scale or data ±12 % to 1/2/2.5/5 steps | — | ChartStyleTests; AuditD `freeScalesNeverClip`, `aLoneZeroGetsARange`, `fixedScalesHoldTheServedRange` |
| R13 | Chart window | `ChartStyle.swift:136` | ≤8 d week, ≤31 month | — | AuditD `windowBoundaries` |
| R14 | Trend header, scrub delta | `Design/TrendChart.swift:67,134,145,162` | last valued point vs 7-day mean; scrub vs baseline or window mean | `baseline` | — (F-30, F-31) |
| R15 | Insights value, Avg/Min/Max | `Features/Insights/TrendCardContent.swift:174-197`, `TrendCard.swift:144` | spec text; durations rounded then clock | `avg`/`min`/`max` (1 dp) | InsightsDataTests; AuditD `durationCardValues` |
| R16 | Usual range | `TrendCardContent.swift:145` | mean ± population SD, ≥7 values before the newest | 30 d points | AuditD `usualRangeByHand` |
| R17 | Today HRV sentence | `Features/Today/TodayTiles.swift:145` | `Int(rounded)` (half up) | `hrv_ms` | TodayNocturneTests (F-01) |
| R18 | Today sleep dots | `TodayTiles.swift:28` | actual·10 ≥ need·9 | `sleep_actual_min`, `sleep_need_min` | AuditD `sleepNightIsEnoughAtNinetyPercent` |
| R19 | Orbit fractions, spoken % | `Shared/OrbitGaugeModel.swift:36-46`, `OrbitGauge.swift:473` | /100, /21, clamped | recovery, sleep perf., strain | AuditD `orbitFractionsAreClamped`; OrbitGaugeBandTests |
| R20 | Strain hero, chip | `Features/Strain/StrainBoard.swift:33`, `Design/DateStrip.swift:19` | 1 dp; chip whole number | `strain` | AuditD `strainHeroNumeralFollowsTheLocale`, `dateStripChip` |
| R21 | Zone rows and total | `StrainBoard.swift:134,140` | each row rounded; total = round(sum) | `zone_min` | StrainDataTests |
| R22 | Cardio/strength split | `Features/Strain/StrainViewModel.swift:83-96` | strain × share of load, 1 dp | `trimp`, `muscular_trimp` | StrainBreakdownTests (F-32) |
| R23 | Workout HR scale, tiles, head | `Features/Strain/WorkoutDetailViewModel.swift:110-145,194`, `WorkoutDetailView.swift:264` | 3 round ticks; tile `Fmt.integer`, head `Int(rounded)`; scrub `Int(bpm)` | `avg_hr`, `max_hr`, `hr[]` | StrainDataTests; AuditD `heartRateScaleCovers`, `heartRateScaleByHand` (F-01) |
| R24 | VO₂ max change, HRR, load band | `Features/Strain/FitnessSections.swift:65-153` | change to 0.1 (ASCII minus); HRR 0 dp; ratio 2 dp | `vo2max_delta_7d`, `hrr_bpm`, `training_load` | FitnessSectionsTests |
| R25 | "What shapes your scores?" | `Features/Today/RecoveryScoreGuide.swift:11-34` | 0–1 dp; readiness with "%" | hrv, rhr, baselines, readiness, strain | — (F-29) |

### 2.2 Sleep

| # | Number | Where | Computation | Served field | Pinned |
|---|---|---|---|---|---|
| R26 | Stage shares (fallback) | `Networking/SleepMath.swift:9-27`, `Models.swift:823` | largest remainder over all four stages, only where `pct` is missing | `stages[].pct` | AuditD `largestRemainderAvoids101/99`, `servedStagePercentagesPassThrough`; Codex blind (F-25) |
| R27 | Efficiency, time in bed | `Features/Sleep/SleepTiles.swift:145`, `Models.swift:830,837` | served, else t/b·100; else `Int((end−start)/60)` (truncates) | `efficiency`, `in_bed_min` | AuditD `efficiencyTile`, `timeInBedFallsBackToTheSpan` |
| R28 | Restorative, debt change | `SleepTiles.swift:111,154` | deep+REM; \|debt − previous\|, high > 45 | `stages`, `sleep_debt_min` | AuditD `restorativeTile`, `debtTile` |
| R29 | Consistency dots, fallback | `SleepTiles.swift:76`, `SleepMath.swift` | ≥60 regular; SD of bedtimes, 3 nights | `sleep_consistency`, `avg_consistency` | AuditD `consistencyDots` (F-18) |
| R30 | Need breakdown | `Design/SleepNeedBar.swift:22-82` | terms > 0; scale max(total, base+strain+debt, 1) | `need.*` | AuditD `needBreakdown*`, `sleepNeedTerms` |
| R31 | Ruler, numeral, caption | `Features/Sleep/SleepViewModel.swift:540-579` | total/60; zone 0.9·need…need | `total_min`, `sleep_performance` | AuditD `rulerAndNumeral`, `scoredDayWithoutANightIsNotZero` |
| R32 | "% of need" | `SleepViewModel.swift:641` | round(actual / max(need,1) · 100), no cap | (recomputes `sleep_performance`) | — (F-21) |
| R33 | Hypnogram | `SleepHypnogramTile.swift:58`, `Design/HypnogramPlot.swift:15,136-195` | fractions of the night, 60 s joins, `asleep` drawn as Light | `segments`, `stages` | AuditD `hypnogram*` |
| R34 | Bedtime strip and means | `Design/BedtimeStrip.swift:107-151` | elapsed minutes from 20:00 the evening before | `bedtimes[]` | AuditD `bedtimeStrip*` (F-04) |
| R35 | Week/Month stack | `SleepViewModel.swift:732` | sum of named stages | `stages` | — (F-44) |
| R36 | Check-in dial | `Features/Recovery/SleepDialMath.swift`, `CheckinSheetModel.swift:110-131` | wall clock → instants in the zone; first of a repeated hour; 60–960 min; ≤5 min ahead | `bedtime`, `wake_time`, `tz_offset_sec` | AuditD `dialWrapAndHalfMinute`, `dialComposesDSTNightsAsElapsedTime`, `checkinDuration`, `checkinValidationBoundary`; Codex blind |
| R37 | Add sleep | `Features/Activities/AddSleepModel.swift:104-124` | 1–16 h elapsed; day key in the phone's zone | `bed`, `wake` | AuditD `addSleepLengthIsElapsed` (F-17) |
| R38 | Planner | `SleepBedtimeSection.swift:154,159`, `SleepPlannerViewModel.swift:94-898` | need·share/100; offline `wake − share·in_bed`; align by calendar day | `bedtime_*`, `need_min`, `in_bed_min` | AuditD `planner*`, `windDownRemindersAcrossDST`, `scheduleNextWakeAcrossDST` (F-05, F-06) |
| R39 | Raw night (pending) | `Environment/HealthStore.swift:65-81` | asleep stages per source summed, from 18:00 the evening before to now | — (HealthKit) | HealthUpload `rawNight*` (F-07) |

### 2.3 Recorded and manual activities (Activities are dark: `publishesActivities = false`)

| # | Number | Where | Computation | Wire | Pinned |
|---|---|---|---|---|---|
| R40 | Geodesic distance | `Activities/Recording/Geodesy.swift:27-104` | Vincenty on WGS84; haversine fallback R1 = 6371008.77 m | — | GeodesyTests; AuditD `wgs84ConstantsAndAnEquatorialStep` |
| R41 | GPS distance | `TrackPipeline.swift:502-1326` | mean filter speed × Δt; dead-band, warm-up, speed gate, gap bridging, clipped to resume | `distance_m` | fixture tests (±2 %) |
| R42 | Pedometer distance | `TrackPipeline.swift:965-1004` | cumulative deltas, **not** clipped at a pause | `distance_m` | (F-15) |
| R43 | Moving time, pace | `TrackPipeline.swift:544-599,635` | elapsed − pauses; moving/distance·1000; none under 20 m; current pace over 30 s | `moving_sec` | AuditD `aPauseIsLeftOut…`, `zeroDistance…`; Codex blind |
| R44 | Splits | `TrackPipeline.swift:245,740,1048-1062,1319-1337` | interpolated km crossings; partial last split ≥ 50 m | `splits[]` | AuditD `aSplitExactly…`, `aSplitInsideAStep…`, `aRemainderUnderFiftyMetres…`; Codex blind |
| R45 | Elevation | `ElevationFusion.swift:19-183` | hysteresis 2 m baro / 5 m GPS, inclusive; nil until counted | `ascent_m`, `descent_m` | AuditD `barometricHysteresis…`, `gpsHysteresis…` |
| R46 | Pace, speed, elevation text | `Features/Activities/ActivityFormat.swift:19-59` | round to whole s, m:ss, nil ≥ 3600 s after rounding; km/h or mph 1 dp; m or ft | — | AuditD `paceRounds…`, `paceAndSpeedFollow…`; Codex blind |
| R47 | Splits table | `SplitsTable.swift:31-50,105` | per-km pace per split; Fastest on whole s / tenths | `splits` | AuditD `aPartialSplitsPace…` (F-60) |
| R48 | Detail tiles | `ActivityDetailViewModel.swift:145-193` | `moving_sec` to the minute; distance 1 dp | `moving_sec`, `distance_m`, `ascent_m` | AuditD `theTileSplitsPaceFromItsUnit` |
| R49 | Manual entry | `AddActivityModel.swift:26,96,134-191`, `ActivityStore.swift:125-152` | moving = end − start; typed km/mi → m; 10 m–1000 km; ≤24 h | `moving_sec`, `distance_m` | AuditD `manualTimesAcrossMidnight…`, `aTypedDistanceIsMetres` (F-14) |
| R50 | PUT body | `Models.swift:3243-3274`, `APIClient.swift:411-415` | snake_case, nulls kept, end = start + moving if missing; whole seconds | all | AuditD `thePutBody…`, `theRowsWireDocument…` |

### 2.4 Train, check-in, session rating

| # | Number | Where | Computation | Wire | Pinned |
|---|---|---|---|---|---|
| R51 | e1RM, 10RM | `Train/TrainMath.swift:10-27` | Epley w·(1+min(r,12)/30); 10RM = e1RM·30/40; display rounding to 0.5 kg | served `e1rm[]` (0.1) | TrainMathTests; AuditD `epley*`, `halfKiloRounding` (F-11) |
| R52 | e1RM change | `Features/Train/TrainViewModels.swift:256-268`, `History/ExerciseDetailView.swift:42-83` | last − first, last − previous of served points, to 0.1; no percentage | served `e1rm[].value` | AuditD `change*`, `heroNumberLocale`; Codex blind spec (b) |
| R53 | Recent-sets best | `TrainViewModels.swift:305-317` | E1RM.best of working sets, 0.1 | computed on the phone | TrainHistoryTests (F-03, F-36) |
| R54 | Volume before scoring | `TrainMath.swift:32-60`, `SessionSummarySheet.swift:92-107`, `SessionDetailView.swift:120` | Σ reps × weightKg; tonnes from 10 t | `volume_kg` once scored | AuditD `volume*`, `volumeTile` (F-02) |
| R55 | Plates | `TrainMath.swift:94-111` | greedy, at or below target, 20 kg bar | — | PlateCalculatorTests |
| R56 | Keypads | `Features/Train/Session/SessionController.swift:391-461` | kg ≤500, ≤2 dp; RPE ≤10, ≤1 dp (no lower bound) | `weight_kg`, `rpe` | AuditD `setKgKeypad`, `setRPEKeypad` (F-13) |
| R57 | lb → kg on import | `Train/Import/…/ImportScanners.swift:110`, `ImportBundle.swift:85` | ×0.45359237, to 0.01 kg | `weight_kg` | AuditD `poundConstant`, `pounds*` |
| R58 | Assisted import | `Train/Import/Builder/ImportSessionAssembly.swift:165-167` | load dropped, reps kept | `assist_kg` never sent | (F-10) |
| R59 | 409 merge | `Train/SessionMerge.swift:15-17` | local ?? server for scores | — | (F-12) |
| R60 | Check-in body and words | `CheckinSheetModel.swift:125-186` | ints 1–10; bands of 2 | `PUT …/checkins/{date}` | AuditD `checkinWire`, `checkinWords` |
| R61 | Session RPE | `SessionRPEModel.swift:47-85` | whole numbers 1–10 | `session_rpe` | AuditD `sessionRPEWire` |
| R62 | Session load (demo API only) | `Environment/PlatformAPI.swift:866` | round(round(min)·RPE) = API.md | `session_rpe_load` (never shown) | — |

### 2.5 Nutrition

| # | Number | Where | Computation | Wire | Pinned |
|---|---|---|---|---|---|
| R63 | Serving preview | `Features/Nutrition/NutritionServingPreview.swift:154-195` | amount × measure / reference; portion grams; density g↔ml; nil when unknown | preview only (server computes the item) | AuditD `serving*`, `servingDensity`; Codex blind |
| R64 | Selection summary | `NutritionServingPreview.swift:31-43` | served grams and kcal, ≤1 dp | `FoodPortionSelection` | AuditD `selectionSummary` |
| R65 | Editor grams per unit | `NutritionDiaryModel.swift:138-144`, `NutritionMealEditor.swift:184-196` | weight/qty; qty × per-unit | — | AuditD `draftGramsPerUnit` |
| R66 | Meal and section kcal | `NutritionDayLayout.swift:21-51` | Σ unrounded item `energy_kcal`; Partial when any lacks it | item snapshots | AuditD `mealEnergy*`, `sectionEnergyBoundary` |
| R67 | Day totals | `NutritionDayLayout.swift:99-103`, `NutritionView.swift:361-365` | served `known_subtotal`; Partial; Unknown | `nutrients.*` | AuditD `dayTotal*` |
| R68 | Typed numbers | `NutritionDiaryModel.swift:55-64` | locale decimal separator only | — | AuditD `typedNumbers` |
| R69 | Custom food | `NutritionFoodPicker.swift:891-894` | per 100 g; unit from `NutritionNutrient.unit` | nutrients | (F-45) |

### 2.6 RYFT Age (formatting only; the app derives nothing)

| # | Number | Where | Computation | Wire | Pinned |
|---|---|---|---|---|---|
| R70 | Years, gap, trend, range | `Features/RyftAge/RyftAgeCopy.swift:29-76` | wire tenths printed as given; sign → younger/older; 0 → "no change" | `age`, `delta`, `years`, `interval`, `trend` | AuditD `copyPrintsWireTenthsAsGiven`, `copySignAndZero…` |
| R71 | Weeks to full, confidence counts | `RyftAgeCopy.swift:98-143` | max(0, 5 − valid); counts | `valid_weeks`, `confidence` | AuditD `demoAnswersKeepTheContractArithmetic` |
| R72 | Input values | `RyftAgeCopy.swift:182-224` | min → h/min (truncates), steps 0 dp | component `value` | AuditD (`wholeMinutes`) |
| R73 | Bounds | `RyftAgeViewModel.swift:21-139` | sanity ranges, incl. VO₂ max 5…100 on `value` **and** `expected` | all | (F-16) |
| R74 | Range bar | `Design/AgeRangeBar.swift` | padding max(0.5, 0.12·span) | `interval` | — |

### 2.7 Units into the platform (`POST /v1/sync`)

All timestamps are UTC with `Z`, whole seconds (`APIClient.swift:414`); samples and sleep carry no zone; the platform
assigns days with `users.tz`, which the app PATCHes to the phone's zone on each onboarding check (`try?`,
`OnboardingCoordinator.swift:581-610`). Every record carries `source` and `source_bundle_id`.

| HealthKit type | Unit requested (`HealthKitManager.swift`) | Sent | API.md | Match |
|---|---|---|---|---|
| heartRate | count/min (:51) | `heart_rate`, bpm | bpm | yes |
| heartRateVariabilitySDNN | ms (:52) | `hrv_sdnn`, ms | SDNN ms; RMSSD only from Connections | yes |
| restingHeartRate | count/min (:53) | `resting_hr` | bpm | yes |
| respiratoryRate | count/min (:54) | `respiratory_rate` | breaths/min | yes |
| oxygenSaturation | percent ×100 (:55) | `spo2`, 0.97 → 97 | 0–100 | yes |
| vo2Max | ml/kg·min (:56) | `vo2max` | ml/kg/min, unit ≤32 bytes | yes |
| activeEnergyBurned | kcal (:57) | `active_energy` | kcal | yes |
| stepCount | count (:58) | `steps` | count | yes |
| bodyMass | kg (:59) | `body_mass`, screened 25–350 | kg, **only while `sync.fitness_types`** | units yes, gate no (F-09) |
| sleepAnalysis | category (:249-259) | inbed/asleep/core/deep/rem/awake | same six | yes |
| workout | HR avg/max, kcal, m (:261-282) | `avg_hr`, `max_hr`, `energy_kcal`, `distance_m`, `tz_offset_sec` from `HKMetadataKeyTimeZone`; nil never 0 | same | yes (distance for 4 families only, F-62) |
| basal energy, HR recovery | not read | — | D304, not served yet | — |
| bloodGlucose (Nutrition) | mg/dL (`NutritionHealthKit.swift:15`) | `glucose_mg_dl`, floored to the second | mg/dL | yes |

Pinned by AuditD `HealthUploadAuditTests` (17 tests: units, scales, sleep mapping, Berlin DST encoding, omitted
nils, body-mass screen).

## 3. Findings

Format: what the doc or source says · what the code does · evidence (reproduced unless marked) · fix · moves stored
numbers? "Codex" marks a hit from the adversarial read.

### S1 · a user sees a wrong number

**F-01 · One served value, two whole numbers (ties).** Contract: one decimal convention per metric; the platform
rounds halves away from zero (`API.md:2981`, `SCORING.md:551`). Code: `Fmt.integer` and `MetricSpec.number` use
`FormatStyle`, which rounds a tie to even; other paths use `Int(x.rounded())` (half away from zero).
Evidence: HRV 52.5 → Insights "52 ms" (`MetricSpec.swift:38`), Today's VoiceOver "53 milliseconds"
(`TodayTiles.swift:145`), the scores page "52.5 ms". Workout `avg_hr` 148.5 → tile "148", chart head "avg 149 bpm"
(`WorkoutDetailViewModel.swift:118` vs `:145,:232`); `avg_hr` 156.5 → list row "157" (`StrainBoard.swift:379`),
tile "156" (Codex). `hrr_bpm` 18.5 → "18". Delta size +2.5 ms → "+2 ms" next to "+3 %" (Codex blind D8). Hits one
one-decimal value in twenty. Fix: one rule, `.rounded(rule: .toNearestOrAwayFromZero)` in `Fmt.integer` and
`MetricSpec`. No stored number moves.

**F-02 · Volume before scoring ignores body weight and per-side reps.** `SCORING.md:368-372` and Strength: moved weight
= body weight × factor + added load (− assist), unilateral ×2. Code: `Volume` = Σ reps × `weightKg`
(`TrainMath.swift:32-35`), shown by the session summary, session detail and import preview until the server's
`volume_kg` arrives. Evidence: 3×8 unloaded pull-ups at 80 kg → "0 kg" (expected 1,920); unilateral 3×10 at 20 kg →
600 (expected 1,200). Fix: show "–" until scored, or compute as SCORING.md does. No stored number moves.

**F-03 · Recent Sets best counts a set that was never done (Codex).** `SCORING.md:360`: only completed working sets
count. Code: `E1RM.best` filters warm-ups, not `completed_at` (`TrainMath.swift:21`, `TrainViewModels.swift:310`).
Evidence: completed 60×5 + unticked 100×5 in a completed session → "116.7" (expected 70.0). Fix: filter
`completedAt != nil`. No stored number moves.

**F-04 · Bedtime strip one hour off on clock-change nights.** Code places times by elapsed minutes from
`startOfDay(wake) − 4 h` but labels the axis as wall clock (`BedtimeStrip.swift:110-113,148`). Evidence: Berlin
23:00 → 07:00 on 2026-03-29 draws wake at "06:00", on 2026-10-25 at "08:00"; a one-night mean is spoken the same way.
Codex blind and the dial agree the night is 7 h and 9 h. Fix: wall-clock minutes from calendar components. No
stored number moves.

**F-05 · Planner shows a bedtime for another wake when the phone's zone ≠ the account's (Codex).** API.md
`GET /v1/sleep/plan`: `wake` is a wall-clock time resolved in `users.tz`. Code sends the phone's wall clock
(`SleepPlannerViewModel.swift:94`); the reply for 07:00 Berlin is 01:00 on a New York phone; `align` refuses it,
then the Bedtime tab falls back to the unaligned plan (`?? fresh`, `:209`) and shows it without an error. Window:
until `users.tz` follows the phone (F-34). Fix: one clock for picker, request, reply and reminders (the account's).
No stored number moves.

**F-06 · Offline planner keeps a plan for the old wake and stamps it "as of" now (Codex).** Code: moving the picker
offline sends nothing and keeps the 07:00 plan, its "as of" set to the current time (`SleepPlannerViewModel.swift:87,
175,192`). Fix: stamp the fetch time; show a cached plan only for its own wake and night. No stored number moves.

**F-07 · "Last night" before scoring adds a late-morning nap (Codex).** `SCORING.md:666`: the night window is D−1 20:00
to D 13:00 and a nap is separate. Code: `RawNight` sums every asleep segment from 18:00 the evening before to now
(`HealthStore.swift:65-81`), shown "as Apple Health has it". Evidence (code-traced): 23:00–07:00 plus a 10:00–11:00
nap → "9h", wake 11:00. Overlapping segments of one source are also summed. Fix: take the main block, or say it is
all sleep since 18:00. No stored number moves.

### S2 · the code deviates from its contract, formula or documented rule

**F-08 · HealthKit ids and deletions are never sent.** API.md `POST /v1/sync`: `Sample.id`, `SleepSegment.id`,
`deleted[]` "as the app sends it from 2026-10-31"; no flag gates them. Code: the shapes have no `id` and no `deleted`
(`Models.swift:31-88`); deletions are collected per stream and parked (`SyncService.swift:653-674,940-943`) waiting
for a `sync.deletions` flag that API.md does not list (`docs/API_REQUESTS.md:259`). Evidence: encoded `SyncRequest`
keys are exactly `device_id, samples, sleep, workouts`. Effect: a value rewritten by its source keeps the old value
on the server; anything deleted in Apple Health (a wrong weigh-in, a removed app's night, an HR spike) stays in the
scores. Fix: agree the gate with the platform, then send ids and `deleted`. **Moves stored numbers** (rescoring).

**F-09 · `body_mass` is not gated by `sync.fitness_types`.** API.md:897-910: send `body_mass` and advance its anchor
only while the flag is true. Code: sent and anchored whenever the account's `sharesBodyMass` switch is on; the app
has no `sync.fitness_types` (`HealthStore.swift:260,282`). Effect: outside the pilot the server ignores them and the
anchor moves on, so those weigh-ins are lost. Fix: gate stream and anchor on the flag. No stored number moves.

**F-10 · Imported assisted sets lose their assistance.** API.md T4 (`assist_kg`, 0–200, bodyweight sets) and
`SCORING.md:487`. Code: "-30" is parsed as assistance, then dropped with the stale comment "Assistance can't be
stored (T4)" (`ImportSessionAssembly.swift:165-167`); `SessionSet.assistKg` exists. Evidence: set comes out reps 8,
`weightKg` nil, `assistKg` nil (the user sees an "assisted load" note). Effect: 3×8 pull-ups with 30 kg support at
80 kg → server volume 1,920 instead of 1,200, a `max_reps` record that should not exist. Fix: send `assist_kg`.
**Moves stored numbers** (re-import).

**F-11 · Live e1RM column rounds to 0.5 kg.** API.md:3550 and the exercise page: one decimal. Code: `E1RM.rounded`
→ nearest 0.5 (`TrainMath.swift:27`, `SetColumn.swift:55-56`). Evidence: 80×5 → "93.5" live, "93.3" in history;
83.5×5 → 97.5 vs 97.4 (Codex). Fix: 0.1 everywhere (or label the live column as rounded). No stored number moves.

**F-12 · 409 merge keeps local scores over the server's.** The doc comment says session fields stay local "except
the scores only the server computes" (`SessionMerge.swift:8-9`). Code: `local ?? server` for `muscularTrimp`,
`strain`, `volumeKg` (`:15-17`). Evidence: local 1,000, server 1,500 → 1,000. Fix: `server ?? local`. No stored number
moves (display until the next fetch).

**F-13 · Set RPE accepts 0 and 0.1–0.9.** API.md:3728 clamps `rpe` to 1–10. Code checks ≤10 only
(`SessionController.swift:456-460`). Evidence: "0" and "0.5" accepted; the phone shows 0, the server stores 1. Fix:
refuse below 1. No stored number moves.

**F-14 · Editing only the notes of a manual activity can change its distance** (dark: Activities unpublished). Code:
the field is pre-filled with ≤2 decimals in the locale's unit and re-parsed on save (`AddActivityModel.swift:96,158`,
`ActivityFormat.swift:125`, `ActivityStore.swift:152`). Evidence: en_US 5,000 m → "3.11" → 5,005.06 m; de_DE
5,234 m → "5,23" → 5,230 m; revision +1 and a re-upload (Codex found it too). Fix: keep the metres unless the text
changed. **Moves stored numbers** once Activities ship.

**F-15 · Pedometer distance walked during a pause counts after Resume** (latent: the pipeline is not wired, F-57).
Design §3.5: deltas while paused are left out; the GPS path clips, the pedometer path does not
(`TrackPipeline.swift:980` vs `:1302`). Evidence: 500 m at the pause (200 s), resume 260 s, reading 700 m at 270 s →
700 m (expected ≤ 528.6). Needs a device to see whether readings arrive while paused. Fix: clip pedometer steps.
Moves stored numbers once recording ships.

**F-16 · RYFT Age is dropped when the expected VO₂ max is below 5 (Codex).** RYFT_AGE.md: expected = 79.9 − 0.39·age −
13.7·female − 0.127·weight_lb; API.md sets no range for `expected`. Code checks `expected` against 5…100 and rejects the
whole answer (`RyftAgeViewModel.swift:85-95,123-127`). Evidence: woman, 65, 140 kg → expected 1.65 → no age, no rows,
no history; 5.0 shows. Fix: bound only the measured value. No stored number moves. (Note for part B: the formula
falls below zero for heavier, older users.)

**F-17 · Add sleep files the night on the phone's day, without an offset** (dark). API days use `users.tz`
(`API.md:78`); `PUT /v1/sleep/manual/{day}` is not in API.md. Code: day from `DayFormat` (phone zone), body
`{bed, wake}` in UTC (`AddSleepModel.swift:106`, `Models.swift:3277`). Evidence: Berlin account, Tokyo phone, wake
07:00 JST on Nov 26 = 23:00 CET Nov 25 → filed under Nov 26 (traced; the zone cannot be injected in a test). The
check-in refuses this case, Add sleep does not. Fix: document the route, send `tz_offset_sec`, refuse a different
day. **Moves a stored night** to another day.

**F-18 · Local consistency fallback is another metric.** `SCORING.md:700`: σ bedtime + σ wake, ≥5 nights, account's
clock. Code, when `avg_consistency` is null: population SD of bedtimes only, phone's calendar, from 3 nights
(`SleepMath.swift`). The app shows a consistency where the platform deliberately has none. Fix: show "–". No stored
number moves.

### S3 · a text or label claims more than the computation carries

- **F-19 · Journal effect worded as cause.** SCORING Journal: mean(yes) − mean(no), bootstrap interval; nutrition-09
  "observational". App Store `APP_STORE_METADATA.md:70,107`, caption 6 (`:145`), journal empty states: "how each one
  changes your recovery", "See what changes your recovery"; the English says more than the German ("zeigen"). Fix
  EN "how your recovery differs the morning after days with each habit" / DE "wie sich deine Erholung am Morgen nach
  Tagen mit und ohne die Gewohnheit unterscheidet".
- **F-20 · "Nothing else" is false.** `Features/Onboarding/BodyDetailsFields.swift:84`: sex is asked "To compare your
  cardio fitness with people of your age and sex, nothing else." API.md:1185: `sex` and `weight_kg` also feed the
  resting-energy estimate; `BodyDetailsPrompt.swift:11` says so. A purpose statement for personal data, so also a
  privacy point. Fix EN "…and to estimate the energy you burn at rest." / DE "…und deinen Ruheumsatz zu schätzen."
- **F-21 · Two "of your need" on one screen.** The caption shows the served `sleep_performance` (capped at 100,
  `ARCHITECTURE.md:394`); the details card computes its own uncapped ratio (`SleepViewModel.swift:641`): 540/498 →
  "108% of need" under "100 % of your need"; 45/480 → "9% of need" where performance is null. Need 0 → "54.000% of
  need" (only on a malformed day). Fix: show `sleep_performance`, or label the card "Actual ÷ need".
- **F-22 · RYFT Age "published parameters unchanged".** `AgeMethodSheet.swift:153-159` (EN/DE "unverändert");
  RYFT_AGE.md:10-13: the check of the constants against the paper's PDF is still open. Fix EN "RYFT uses the
  parameters as the paper publishes them; they were not fitted to RYFT users." / DE "RYFT verwendet die Parameter so,
  wie das Paper sie veröffentlicht; sie wurden nicht an RYFT-Nutzern angepasst."
- **F-23 · "Strain … measured against your own baseline"** (`TESTFLIGHT_NOTES.md:109,134`); SCORING.md:619: no strain
  baseline. Fix "recovery against your own baseline, strain on a 0–21 scale, sleep against your need" (DE analog).
- **F-24 · Sleep copy claims a causal effect.** "Going to bed within the same half hour helps recovery." /
  "unterstützt deine Erholung" (`SleepViewModel.swift:748-749`; catalog "A steadier rhythm helps recovery"):
  consistency is not a recovery input. "A nap lowers tonight's sleep need." is right only on the nap's own day
  (API.md:2204: it lowers the following night's need). Fix EN "helps keep your sleep regular" / DE "hilft, deinen
  Schlaf regelmäßig zu halten".
- **F-25 · Stage fallback uses another denominator.** API.md:2665: deep/light/REM are shares of staged sleep and sum
  to 100, awake of `in_bed_min`. `SleepMath.shares` puts all four over one total; used only where `pct` is missing
  (the contract always serves it). Evidence (Codex blind): 112/261/95/10, 492 in bed → app 23/55/20/2, contract
  24/56/20/2; 60/240/60/60 → 15/57/14/14 vs 17/67/16/13. Rated S3 because it is unreachable with a conforming
  server; fix with the contract's denominators.
- **F-26 · Zero shown as missing.** A staged night with 0 min of a stage: hypnogram "REM –", VoiceOver "REM No data";
  Restorative "–" (`SleepHypnogramTile.swift:51-62`, `SleepTiles.swift:154`). A measured 0 is a value.
- **F-27 · "Time asleep" labels time in bed** in Add sleep (`AddSleepSheet.swift:190,203`) (dark).
- **F-28 · Recorded activity: one "Duration", two numbers** (dark): detail shows moving time, Edit shows end − start
  (`ActivityDetailViewModel.swift:145,166`, `AddActivityModel.swift:135`); ui.md wants "Elapsed" when they differ.
  Codex found it too.
- **F-29 · "What shapes your scores?" page.** Readiness as "84%" (a 1–100 score), strain "12 / 21" with 0–1 dp, HRV
  0–1 dp, unlike every other screen; it always reads today even when the tiles show another day
  (`RecoveryScoreGuide.swift:20-34`). VoiceOver "Recovery %@ percent" likewise.
- **F-30 · Today's trend card header shows a delta the hero hides.** `TrendChart` always builds the header from the
  last point and `vsSevenDayMean` (`TrendChart.swift:67`, `TodayView.swift:593`); the hero hides it while
  calibrating, pending or borrowing (`TodayViewModel.swift:1289`): "Not scored yet" above "Readiness 78 ▲ +x vs 7 d"
  with no day named. Traced, not captured.
- **F-31 · Bare minutes on an hours axis (Codex).** The sleep trend's newest-value marker shows "468"
  (`TrendChart.swift:134`) while the scrub shows "7h 48m" and the card "7:48 h".
- **F-32 · "Cardio 9.1 · Strength 9.1" are not the strain of each part.** Strain is 21·(1 − e^(−TRIMP/80)); the app
  splits the day's strain by load share (`StrainViewModel.swift:83-96`); 80 + 80 → 18.2 → 9.1/9.1, while 80 alone is
  13.3. Show shares, or document the split.
- **F-33 · Insights averages lose their decimal (Codex).** `avg` is served with one decimal (`API.md:2872`); recovery
  80.5 → "80 %" (ties to even, F-01).
- **F-34 · Day boundaries follow the phone.** `users.tz` "defines every day boundary" (API.md:1097); the app PATCHes it
  to the phone's zone on each check and ignores a failure; samples carry no zone; `DayFormat` and every time use the
  phone's zone (`Formatting.swift:5-13`). For a traveller, a past day rescored later is cut in the new zone, Today
  keys to the phone's date, and nights from Berlin show as 17:00–01:00 in New York (Codex). Contract limit → API
  request for a per-record offset. **Moves stored numbers** for travellers. Device check needed.
- **F-35 · Journal empty states, App Store and TestFlight wording** (smaller): "30-day baseline" should be "your last
  30 scored days" (`APP_STORE_METADATA.md:58`); TestFlight "sharpen" vs "genauer" and "readiness waits for it"
  (`TESTFLIGHT_NOTES.md:121-122,146`); "Strain becomes more precise when heart rate arrives" / "…genauer" → "Strain
  uses heart rate once it arrives" / "Sobald Herzfrequenz vorliegt, rechnet die Belastung damit."
- **F-36 · Recent Sets date from the timestamp, not the served `date` (Codex).** `TrainViewModels.swift:214`: served
  day 2026-12-01 with `started_at` 23:30Z prints Nov 30 west of UTC; the e1RM point uses the served day. Partly
  reproduced (the zone cannot be injected).
- **F-37 · Manual distance error text** says "above 0" where the rule is 10 m–1000 km (`AddActivityModel.swift:26,215`).
- **F-38 · Mock: active energy below the day's workouts.** Today 612 kcal against 540 + 140 kcal of workouts on the
  same demo day (`MockData.swift:419-423`).
- **F-39 · Mock: Insights text contradicts the demo days.** "…while recovery stayed under 60%" (all seven days ≥ 60);
  "consistency is 54 over the last 7 nights" (today shows 86) (`MockData.swift:206-219`).

### S4 · unsourced constant, unpinned metric, or a contract question first

- **F-40 · HRV label is always "SDNN"** (`TrendCardContent.swift:174`); `coverage.hrv_metric` is not decoded. Latent
  until Connections serve RMSSD (API.md:2209: "never compare values of different metrics"); Today's sparkline would
  then join both (Codex).
- **F-41 · Assisted/loaded bodyweight e1RM.** Recent Sets and the live column use the added load only; SCORING.md
  uses body weight × factor + load. Which weight the served chart point uses is not in API.md → API request.
- **F-42 · Sleep constants without a source:** debt "high" > 45 (`SleepTiles.swift:49`), need zone from 0.9·need
  (`SleepViewModel.swift:569`), "steady" at consistency ≥ 80 (`:707`), fallback SD bands < 30/< 60 and 3 nights.
- **F-43 · Recording constants without an external source:** 20 m / 10 s pace minimum, 50 m partial split, 2 m / 5 m
  hysteresis (documented in the design, not sourced).
- **F-44 · Unknown-stage minutes (Codex).** A night with 60 min `asleep` + 420 staged: the Week/Month stack sums 420
  while the row says "8h 00m" (`SleepViewModel.swift:732`), if the platform leaves unknown minutes out of `stages`
  (not in API.md) → contract question.
- **F-45 · EPA/DHA labelled and sent in g** (`NutritionDiaryModel.swift:186-192`); nutrition-09 uses mg. The unit
  contract (04) was not among the audit copies; unconfirmed.
- **F-46 · A week-summary day without a response is a complete 0 kcal** (`NutritionDayLayout.swift:99-102,428`;
  Codex): right only if `/v1/nutrition/summary` leaves out days without meals, which the docs don't say.
- **F-47 · Threshold lines at [33, 67]** while the bands are < 34 / ≥ 67 (`MetricSpec.swift:91,94`); the lower line
  sits on the last low value.
- **F-48 · `Fmt.kcal` and `Fmt.decimal` are unused** in production; `Fmt.kcal` would print without grouping.

### S5 · notes

- F-49 Two notations for minutes ("8:18" and "8h 18m") on Sleep and Insights; consistency "86 %" on Day, "72 out
  of 100" on Week.
- F-50 Time in bed from start/end truncates (480.98 → 480); offline planner bedtimes not rounded to the minute
  (`SleepPlannerViewModel.swift:803,898`); `Fmt.time(hour:minute:calendar:)` mixes zones
  (`SleepModesLayout.swift:88-91`).
- F-51 Today's raw-night window 18:00 vs scoring's 20:00 (see F-07).
- F-52 Whole-second timestamps: a sleep segment 01:00:00.2–01:00:00.8 encodes end = start and is dropped before
  upload (`APIClient.swift:414`, `SyncScreen.swift:90`); two same-second samples collide (Codex, HealthKit auditor).
- F-53 SpO₂ has no plausibility range on either side (97 in a percent unit would go up as 9,700).
- F-54 `SyncEngine.days(of:)` mixes its calendar with `DayFormat`'s zone (Sync details only).
- F-55 Week-strip chip rounds strain to a whole number while its VoiceOver says one decimal.
- F-56 The check-in dial cannot express the second 02:30 of a fall-back night (both Codex blind and the app take the
  first); a stored check-in keeps its time.
- F-57 The recording pipeline is not called by production code and Activities are unpublished: recorded distance,
  pace and splits reach no row yet; checked at pipeline level only.
- F-58 Sub-second precision lost on the activity wire; `moving_sec` keeps fractions.
- F-59 An unknown split climb is omitted rather than `null` (contract to confirm).
- F-60 Fastest split: cycling 576 s and 578 s both show "6.2 km/h", only the first is marked (tie rules, Codex);
  a short partial split can be "Fastest"; 999–999.99 m labelled as a whole km; per-km splits under a per-mile average.
- F-61 Pace cutoff applies after rounding as designed; exactly 60:00 is excluded by `<`.
- F-62 Workout distance only for walking/running, cycling, swimming, wheelchair; `crossTraining` sent as "crossfit";
  `energy_kcal` is active energy (API.md doesn't say which).
- F-63 The style guide says a change under 2 % reads "—"; the app says "Steady" (Codex blind D2). Align the doc.
- F-64 Scrub readout can say "−0 ms"; HR scrub cuts decimals and is not localised (`WorkoutDetailView.swift:264`).
- F-65 Percent typography not locale-aware ("82%" vs German "82 %"); two minus signs (ASCII in `signedChange`).
- F-66 Session RPE takes whole numbers (API allows halves); a stored 7.5 shows no selection; `session_rpe_load` never
  shown.
- F-67 Nutrition: kJ-only items make a meal Partial (nutrition-09 converts kJ/4.184); kcal shows one decimal while
  `intake_kcal` is whole; displayed rows can sum 0.1 off their total (94.6 + 94.6 vs 189.3); 0.04 servings shows "0"
  (Codex); a payload with both `carbohydrates` and `carbohydrates_total` keeps the first (Codex); some formatters use
  `.current` rather than the view's locale.
- F-68 The serving preview recomputes what the server computes on save (API.md:565,579); single-source foods match
  (Codex blind), no diverging vector found.
- F-69 Volume 9,999.5–9,999.99 kg shows "10,000 kg", not "10.0 t".
- F-70 RYFT Age footer "Together they add up to the total" is false if the platform adds an input this build hides
  (rows −0.5, unknown +0.3, Together −0.2) (Codex).
- F-71 RYFT Age wording: "%lld days up to" → "counted days"; "This year minus your birth year" → the year of the
  window's last day; the trend text says "total" where it compares the delta; "Bereich" vs "Spanne"; German "Schwankt
  um" reads as "fluctuates around" for an SD.
- F-72 The acute:chronic band is called "Optimal" (a RYFT display heuristic after Gabbett 2016): fine while it is never
  cited as a published optimum.
- F-73 `APP_STORE_METADATA.md:20` says English is the only language while German texts exist; several catalog strings
  lack `de` (e.g. "%lld activities or nights haven't reached RYFT yet…").
- F-74 Mock RYFT Age week 2026-11-08 and API.md's example: delta −1.8 / age 27.2 where the formula gives −1.713 →
  −1.7 / 27.3; the limited-heart-zones week assumes a rounded expected VO₂ max. Fix the mock and API.md together.
- F-75 Mock formula drift (invisible on screen): readiness 84 where the formula gives 87; sleep quality 91 vs 95;
  need terms (debt 41 vs ≈9, strain from today not yesterday, efficiency fixed 90); TRIMP = strain × 9 (112 for 12.4,
  the formula gives ≈71); HRV baseline arithmetic not geometric; a walk's strain 3.1 vs ≈1.3.
- F-76 Mock plausibility: 9,412 steps against 11 km on foot; RYFT Age demo (29, male, 75 kg, RHR 60) vs the demo
  profile (no birth year, 78.2 kg, RHR 48–56); VO₂ max 47.6 vs the tile's 47.5; workouts from "Garmin Connect" while
  the sources are Apple Watch and iPhone; a 12:15 walk can lie in the future on a morning screenshot. No value is
  physiologically impossible.
- F-77 The bedtime-strip, check-in and planner DST cases are unit-tested only; reminders across the clock change need a
  device.
- F-78 MetricSpec flatness uses percent for point scores: readiness 80 vs 79 is "Steady", 49 vs 48 is "▲ +1" (as
  documented).
- F-79 The usual-range band can leave a fixed 0–100 scale (mean 92, SD 10); clipping needs a Preview capture.
- F-80 VO₂ max change written with an ASCII minus, pinned by `FitnessSectionsTests:73`.
- F-81 Glucose import floors timestamps to the second and keeps one reading per second.
- F-82 A HealthKit source writing kJ or SpO₂ as a fraction is converted by HealthKit; which units third-party sources
  really write needs a device.

### Not reproduced, or not a defect

- Codex: "a `null` `total_min` draws an unlit 0:00" (`SleepViewModel.swift:539`): needs a Preview capture; not counted.
- Codex: "59:59.6/km disappears": by design (cutoff after rounding), see F-61.
- Codex: "1,040 m drops 40 m from the splits": by design (partial split from 50 m), pinned and agreed by Codex blind.
- Codex: "macros Unknown although the selection serves them": reproduced only with API.md's abbreviated example, whose
  `nutrients` lists energy only; a real catalog food carries its macros. Kept as F-68.
- Reviewer (Train): the Recent Sets date in New York could not be forced (the zone is not injectable); kept as F-36.

## 4. Claims checked (English and German)

| Where | Claim | Against | Verdict |
|---|---|---|---|
| `APP_STORE.md:79`, onboarding | "RYFT is a wellness tool, not a medical device…" / "…ohne medizinische Zweckbestimmung…" | — | OK |
| All user-facing strings | "validated", "accurate"/"genau" (as a property), "clinical", "diagnose", "biological age", "scientifically proven" | plan §2.5 | none found |
| `AgeMethodSheet` | formula, inputs, window, confidence, preprint not peer reviewed, "not fitted to or tested on RYFT users" | RYFT_AGE.md §3 | OK, except "unchanged" (F-22) |
| `ReadinessCopy`, `RecoveryScoreGuide` | readiness from the signals that reached RYFT; recovery footer | ARCHITECTURE Scoring, SCORING.md | OK; formatting F-29 |
| Sleep explain texts | quality and need formula text | SCORING.md | OK; causal sentence F-24 |
| Journal, App Store | "changes your recovery" | SCORING Journal | F-19 |
| Onboarding body details | "nothing else" | API.md:1185 | F-20 |
| TestFlight notes | "measured against your own baseline" | SCORING.md:619 | F-23 |
| Fitness load band | "Optimal" | SCORING (display heuristic) | OK as "a training guide" (F-72) |
| Nutrition coaching | no causal or medical wording found | nutrition-09, -10 | OK |
| `scoring/changelog.json` | not shown by this app version | — | not in scope here |

## 5. Mock data behind previews and screenshots

No value is outside what a real person can have. Two contradictions are visible on screen (F-38, F-39); the rest
is formula drift a user cannot see (F-74 to F-76). `ClaimsAgeMockAuditTests` checks the demo nights (stages add up,
hypnogram covers the night, need terms within caps, average HR < max HR ≤ 190, pace and speed plausible) and states
the six contradictions as `withKnownIssue` with the correct value.

## 6. Tests added (pass today)

`RyftTests/AuditD/`, 149 tests, run on the simulator (iPhone 17 Pro, iOS 27.2):

| Suite | Tests | Pins |
|---|---|---|
| `FormattingAuditTests` | 27 | durations, clocks, locale numbers, deltas, bands, chart scales, Insights values |
| `SleepAuditTests` | 31 | largest remainder, efficiency, debt, need, hypnogram, bedtime strip, dial across both DST nights, planner |
| `ActivityRecordingAuditTests` | 14 | WGS84, splits (incl. Codex blind R1–R4), pauses, hysteresis, pace text, units, manual entry, PUT body |
| `TrainNutritionAuditTests` | 39 | Epley, change, volume, lb→kg, keypads, check-in, session RPE, serving (incl. Codex blind S1–S7), totals |
| `HealthUploadAuditTests` | 17 | HealthKit units and scales, sleep mapping, Berlin DST encoding, omitted nils, body-mass screen |
| `ClaimsAgeMockAuditTests` | 21 | RYFT_AGE.md §11 vectors, demo answers, copy, mock plausibility (6 known issues) |

## 7. Needs a device

- Travel and DST end to end: `users.tz` PATCH timing, day keys, the planner's clock, reminders across the clock
  change (F-05, F-34, F-77).
- Units third-party sources write (kJ, SpO₂ as a fraction), Garmin workouts' `HKMetadataKeyTimeZone` and statistics,
  how Apple Watch resting HR and HRV samples span their day (F-62, F-82).
- GPS distance against a measured course, splits on a real run, barometer drift, pedometer readings during a pause
  (F-15, F-57).
- Sub-second same-source collisions (F-52).
