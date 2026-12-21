# Intro copy review · 20 December 2026

**Hold the score copy for review.** The no-device Readiness card and the wearable score have different inputs. The design also promises a learned sleep need to people who may have no recorded nights.

Evidence comes only from `git -C /Users/tim.krebs/Development/Projects/ryft/plattform show origin/main:docs/SCORING.md`, blob `2bf92ab6ca26f3833cf1dc1dfa82f43a51973f3e`. Line numbers below are one-based. L7–10 explicitly defer “The other formulas (recovery, readiness, strain, sleep need)” to “`ARCHITECTURE.md`”. An omitted coefficient, ceiling or interpretation is **not covered**, even if plausible. Examples are checked for consistency, never taken as proof of the formula. Non-scoring labels, status time, buttons and all sample strings are in [the frame transcript](strings.md).

## Readiness · 216:2164

**Two distinct checks are necessary.** For the platform's daily Readiness, L926 says “RYFT scores Recovery, and with it Readiness, from the night.” L938 says “A day without a night has **no recovery and no readiness**”. But D2 shows this page precisely on no-device Today. That card displays the check-in's `recoveryScore` (`DirectionLiveNoDevice.swift:42–47,66,83–86`), tagged as an estimate (`DirectionNoDeviceToday.swift:183–195`). L1231–32 call this an “**estimate from self-report**” and say “never written into `DailyScore.recovery`”. The check-in readiness *state* at L1271–73 (“No drop → `OPTIMAL`”) is categorical. Neither is a numeric daily Readiness blend.

| Frame claim | Verdict against SCORING.md | Evidence and limits |
|---|---|---|
| “78” | Not covered | Illustrative. Within the L1230 estimate scale, no input vector for 78. |
| “1–100” | **Contradicts** the displayed estimate. Not covered for daily Readiness. | L1230 “an estimate 0–100”, L1250 “clamped 0–100”. The lower endpoint differs. |
| “How ready you are for today’s strain.” | Not covered | L1433–35 give the strain target inputs as “D's recovery and the `training_load` of **D − 1**”. No definition of the Readiness number as a strain prescription. |
| “It brings your recovery and your sleep together.” | **Contradicts** the check-in. Matches the ordinary measured-night ingredients only. | L1250 “`0.50·wellness + 0.30·duration + 0.10·regularity + 0.10·n2r` over the parts present”. Recovery is the output here. For daily scores see L926 and L789–91 “Estimated sleep performance drops out of both Recovery and Readiness” and “including the overreach penalty”. The two-input description has exceptions. |
| “High: a good day to take on more.” | Not covered | L1271–73 classify a drop, with no numerical high band or such instruction. |
| “Low: keep it light and let your body catch up.” | Not covered | L1278–80 restrict the “protective plan” to particular states. No low-number rule. |
| “Recovery” · “60 %” | **Contradicts** the check-in. Daily weight not covered. | L1250 “`0.50·wellness + 0.30·duration + 0.10·regularity + 0.10·n2r`”. No 60 % Recovery term. L926 supports the daily input only. |
| “How your body handled last night.” | Matches for wearable Recovery | L926 “from the night”. The displayed check-in uses self-report (L1228–32). |
| “Sleep performance” · “40 %” | **Contradicts** the check-in. Daily weight not covered. | L1250 “0.30·duration” in the four-term formula above. L1247 “time in bed as reported”. L789 supports a role for measured sleep performance in daily Readiness, without a coefficient. |
| “How much of your sleep need you got.” | Not covered as the performance formula | L797–802 define need. L1247's check-in duration instead gets “100 from `L` to `L + 120`” with penalties on either side. |

## Recovery · 216:2267

This frame describes **wearable** Recovery. Keep a check-in estimate distinct. Substituting it under the four wearable weights would conflict with L1250's “0.50 / 0.30 / 0.10 / 0.10”.

| Frame claim | Verdict | Evidence and limits |
|---|---|---|
| “82” | Matches as a high example | L1444–45 “`recovery_high` ≥ 67”. No specific night is asserted. |
| “1–100” | **Contradicts** the stated Recovery input domain | L1458 “with recovery 0–100 it never binds” and “recovery 0 and `fatigued` is 2.5–6.5”. L1438–40 include wearable and check-in sources. L1250 independently says “clamped 0–100” for check-ins. The wearable-only clamp is not specified here. Confirm separately before changing that label. |
| “How your body handled last night, against your own baseline.” | Matches | L926 “from the night”, L1620 “already scored against the person's own baselines”. L999–1001 allow “a population spread” during calibration. |
| “High: your body is ready for load.” | Matches as general guidance | L1443–45 “`min = 40 + recovery`, `max = 80 + recovery`”, L1460–61 “a green day's range overlaps the app's moderate band 10–14 and reaches into high”. Status, calibration and form can change the target. |
| “Low: it is still catching up.” | Not covered | L1461 “a red day's stays light to moderate” supports a lighter target. It does not establish a physiological cause. |
| “Heart rate variability” · “45 %” | Matches | L1042 “HRV carries 0.45 of recovery”. L789–90 allow renormalisation. |
| “Overnight, against your last 30 days.” | Matches | L989 “Recovery compares each overnight signal with readings from the **last 30 calendar days** before the scored day”, L995 “an overnight HRV”. |
| “Resting heart rate” · “25 %” | Matches | L1042–43 “against resting HR's 0.25”. |
| “Lower than usual raises the score.” | Not covered as stated | L944–45 “well above it gives a large negative `rhr_z`” and “a Recovery near 1” support the inverse direction indirectly. That is an above-baseline example in the old no-night case, with no below-baseline rule given. |
| “Sleep performance” · “25 %” | Matches input, weight not covered | L789 “Estimated sleep performance drops out of both Recovery and Readiness.” No 0.25 for sleep here. The other weights cannot be inferred by subtraction. |
| “How much of your sleep need you got.” | Not covered | L787–88 mention “sleep need, debt, performance and quality”, without defining the performance ratio. |
| “Respiratory rate” · “5 %” | Matches input, weight not covered | L789–90 “Recovery renormalises over available HRV, resting HR and respiratory rate.” No 0.05 specified. |
| “Higher than usual lowers the score.” | Not covered | L984–85 “Recovery z-scores still use their existing means and standard deviations.” No sign or transformation for breathing rate. |

## Sleep · 216:2390

Read as sleep **performance**, consistent with `DirectionLiveMeasurements.swift:183`. Quality has a different formula (L807 “`quality = round(0.6 · performance + 0.2 · efficiency + 0.2 · restorative)`”). Consistency's clamp at L815 is also a different measure.

| Frame claim | Verdict | Evidence and limits |
|---|---|---|
| “91” | Not covered | L810 “the API example 91 is 87 / 95 / 100” is quality, not evidence for this performance sample. |
| “0–100 %” | Not covered | L967 “Sleep performance and strain also accept zero.” No performance ceiling stated. |
| “How much of the sleep you needed you got.” | Not covered | L802 defines need, L787–88 mention performance, no ratio given. |
| “High: you got the sleep you needed.” | Not covered | No threshold for meeting need. L848 “100, 85 and 70 %” are planner targets. |
| “Low: you fell short of your need.” | Not covered | No low-performance interpretation or threshold. Same distinction at L848. |
| “Time asleep” · “What you slept, without the time awake.” | Matches for measured sleep | L22 “asleep minutes (deep + core + REM + asleep)”. L787 “A night recorded only as time in bed estimates asleep minutes at 90 % of that time.” Preserve estimate semantics. |
| “Your sleep need” | Matches as a computed quantity | L802 “`sleep_need_min = base + strain + debt − nap credit`”. Its exact use in performance is not covered. |
| “Learned from your own nights.” | **Contradicts** an unconditional claim about need | L802 “`sleep_need_min = base + strain + debt − nap credit`”. Only the base can be learned. L827–30 require “at least **14** measured nights and **7** qualifying ones”, with “`sleep_base_source = manual`, which wins”. L842 “the estimate, or to 460 without one”. |

## Strain · 216:2493

| Frame claim | Verdict | Evidence and limits |
|---|---|---|
| “12.4” | Matches as a possible example | L738 continuous scale, L743–45 examples “3.1”, “14.9”, “20.5” at one decimal. No specific workout is asserted. |
| “0–21” | Matches | L738 “`21 × (1 − exp(−TRIMP / 80))`”, L742 “0.0”. 21 is the asymptote, not a promise of reaching 21 unrounded. |
| “How much load your heart carried today.” | **Contradicts** the scope of total Strain | L387–89 “a day with only a logged session has a strain”, L455 “`strain = strain(heart-rate TRIMP + Σ muscular_trimp)`”. A muscular-only score requires no heart-rate reading. |
| “It builds through the day as your heart works.” | Matches for the heart-rate component | L721–22 “Each minute at that intensity adds `i × a × exp(b × i)` to TRIMP”. L742 “Sitting below 25 % HRR” adds zero. |
| “Higher means a harder day for your body.” | Matches as load interpretation | L388–89 “a day with both gets more than either alone”. L738 rises with load. L743–45 illustrate increasing duration/intensity. |
| “Heart-rate reserve” · “Counted minute by minute.” | Matches | L721–22 “`i = max(0, HRR − 0.25) / 0.75`. Each minute at that intensity adds” load. L1145 spells out “heart-rate reserve”. |
| “Strength sessions” · “Logged sets add load.” | Matches for completed sets | L392 “completed sets only”, L425 “`muscular_trimp = Σ set load × 0.6`”, L455 adds it to the day. Draft sets do not count. |

**Separate copy dependency.** Welcome (216:2110) says “Four scores, every morning.” D2 gives a device account three score pages plus Welcome. Even on the five-page path L938 allows no scores for Recovery and Readiness. Request an approved variant and a decision on the no-device score before translation sign-off.
