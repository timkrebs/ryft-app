# Platform data status · 2026-12-08

Status reflects the platform contract and its dated changelog. Line numbers refer to [platform `API.md`](../../../../../../../plattform/docs/API.md).

## 1. Muscle freshness on the day detail

**Served** — `DayDetail.muscles` on `GET /v1/days/{day}`, D309, 2026-11-27. The implementation entry records shipment. The key is `null` until the account completes a session, then contains 18 muscles on scored and unscored days.

> `DayDetail.muscles` (`[MuscleFreshness]?`, served in D309, decode as optional for compatibility with servers before D309) — how recovered each muscle is, for the Fitness tab. (L3835–3836)
>
> Muscle freshness is not served yet. (L3524, Fitness fields)
>
> **`DayDetail.muscles` is served** (D309; implementation PR 6 of D304, branch `feat/muscle-freshness`). (L9138, changelog)

## 2. Cardio and muscular training load

- **Served** — `DailyScore.training_load.cardio` and `DailyScore.training_load.muscular` on `GET /v1/days?from&to` and `GET /v1/days/{day}` (`score.training_load`), D304/D308, 2026-11-27. Each is a `LoadPart` with `acute_7d`, `chronic_28d_weekly`, `ratio`, `optimal_low`, `optimal_high`, `state`, `days_with_data`, and `window_days`. `training_load` is `null` on the never-scored detail placeholder. “`TrainingLoad`: `{cardio: LoadPart, muscular: LoadPart}`, both always present when the object is.” (L3541, shipment at L9135)
- **Served per day** — `DayStrain.muscular_trimp` (`strain.muscular_trimp`) on `GET /v1/days/{day}`. **Not served** as a dedicated raw per-day range or Trends series. The range route returns rolling `LoadPart` values dated by day. Train/M3b shipped 2026-10-19 (no D-number in that entry). “Muscular load of the day's completed strength sessions (TRIMP-equivalent)” (L3828, range shape at L3541–3561, Trends metrics at L4021, shipment at L9185)
- **Not served** — muscular load by body region. The closest output is whole-day `DayStrain.muscular_trimp`. `DayDetail.muscles` has per-muscle freshness and set counts (D309, 2026-11-27). “**Muscular** is the stored, unrounded `muscular_trimp`, the sum of the day's completed sessions' loads.” (L3593, muscle fields at L3844–3852)
- **Served per completed session** — `Session.muscular_trimp` and `Session.strain` on `GET /v1/sessions/{id}`, also `SessionSummary.muscular_trimp` and `SessionSummary.strain` on `GET /v1/sessions?from=&to=&status=` and in `DayStrain.sessions`. `Workout.muscular_load` is available for an attached session. Train/M3b, 2026-10-19 (no D-number in that entry). “0–21, the muscular load alone on the strain scale; `null` until completed.” (L5707, see L5706, L5770–5773, L3829, L3950 and L9185)

## 3. Muscle-to-session links

**Not served** — no muscle-to-session route, `last_session` field, or per-session set count keyed by muscle. D309 (2026-11-27, amended 2026-11-30) serves `MuscleFreshness.last_trained_at` (a timestamp, up to 90 days back) and `MuscleFreshness.sets_7d` (a seven-day aggregate).

> Completed working sets that load the muscle (as a primary or a secondary muscle) in the 7 days up to the evaluation time. (L3852, see L3851 and L9122)

**Served indirectly** — `GET /v1/exercises?q=&muscle=&kind=&include_archived=` filters exercises by primary or secondary muscle. `GET /v1/exercises/{id}/history?limit=50` then returns that exercise's sessions with `session_id` and `sets`. `GET /v1/sessions/{id}` serves session exercises and their sets. Train/M3b, 2026-10-19 (no D-number in that entry).

> The user's completed sessions with this exercise, newest first (`limit` 1–200, default 50), its personal records and the best estimated 1RM per day. (L5479–5480, see L5417–5422, L5488–5489, L5718 and L5775)

## 4. Meal recognition from a photo

- **Served for the gated alpha** — D370–D374, D2 implementation on 2026-12-07, with D384/D385 and the D389 privacy update on 2026-12-08. `POST /v1/nutrition/recognition/image` creates a `NutritionRecognitionDraft`, `GET /v1/nutrition/recognition/{id}` reads it, `DELETE /v1/nutrition/recognition/{id}` discards it, and `POST /v1/nutrition/recognition/{id}/confirm` saves a `NutritionMeal`. `POST /v1/me/ai-consent` with `purpose: meal_photo` records the AI choice and `GET /v1/me` returns `ai_consents.meal_photo`. New uploads need the `nutrition.recognition` allow-list (documented as empty), diary access, the `nutrition.photo` feature and applicable Plus entitlement, age 19+, and health-data and meal-photo AI consent. Draft GET requires both consents and can work after the flag is turned off. Confirm applies the meal-write gates, and DELETE works without either consent or flag. “**Now served:** `POST /v1/nutrition/recognition/image`, `GET`/`DELETE /v1/nutrition/recognition/{id}`, `POST /v1/nutrition/recognition/{id}/confirm`, and `POST /v1/me/ai-consent` for the purpose `meal_photo`.” (L9092, see L2704, L9086, L9088 and L1335–1337)
- **Served** — `NutritionRecognitionDraft` fields are `id`, `state`, `failure_reason`, `input_method`, `consumed_at`, `timezone`, `meal_type`, `language`, `items`, `clarifications`, `generated_by`, `model`, `generated_at`, `created_at`, `expires_at`, `meal_id`. `NutritionRecognitionItem` has `id`, `label`, `kind`, `quantity`, `unit`, `assumptions`, `alternatives`, `recognition_confidence`, `portion_confidence`, `candidates`. `NutritionRecognitionCandidate` has `food_id`, `name`, `brand`, `match_confidence`, `match_basis`, `proposed_portion`. “What the model saw, in the model's order.” (L1023, field lists at L1018–1030, L1038–1047 and L1057–1062)
- **Not served** — answer options for `NutritionRecognitionDraft.clarifications`. The field is a `[string]` of up to five review hints. “**hints on the review screen, never a step that blocks the confirm**.” (L1024)
- **Not served** — meal-level energy or macro totals on `NutritionRecognitionDraft`. Candidate `proposed_portion` can include catalog-calculated nutrition. “No nutrient value appears anywhere in it except inside a candidate's `proposed_portion`, which the catalog computes with the calculator the food search uses.” (L921)
- **Not served** — staged recognition or a progress field. **Served** — `NutritionRecognitionDraft.state` reports `ready`, `no_food` or `failed` when recognition finishes, with `expired`, `confirmed` and `discarded` as later tombstones. An in-flight replay gets `503` with `Retry-After`. “Synchronous: the answer comes when the model has answered” (L930, states at L1019)
- **Served** — `NutritionMeal.input_method` records `photo_capture` or `photo_import` after confirmation, so the diary has a photo provenance value to display. `NutritionRecognitionConfirmItem.draft_item_id` is a request field and the saved meal has no per-item marker for an unedited AI amount (D374). “It becomes the saved meal's `input_method` (a provenance value; **Nutrition** above).” (L942, see L1261, L1265 and L1291)

## 5. Coach brief strain target

- **Served behind the allow-list** — `GET /v1/coach/brief[?day=YYYY-MM-DD]`, D358–D361/D376, 2026-12-03, with A3 fuel and guardrail changes in D379–D380 the same day. The allow-list stays in place until the January privacy version is live. Off-list accounts get `404` without a `code`. “The brief is behind `today.recommendation`, which stays on its allow-list.” (L4658, see L4660, L4664, L4673 and L9099–9100)
- **Served** — `CoachBrief.train.strain_target` is a nullable `CoachRange` with `min` and `max`, shifted from the base `DailyScore.strain_target` (D331, served behind the flag 2026-11-30). **Not served** — a separate “remaining to target” field. `CoachTrain` carries `strain_target` and `shift`. “`CoachRange`: `min`, `max` (numbers on the 0–21 strain scale, one decimal, `max` = `min` + 4.0 exactly).” (L4712, see L4705–4710 and L9119)

## 6. Expected VO₂ max

**Unclear in production** — `GET /v1/age` documents `RyftAgeComponent.expected` at `components[].expected` (also `history[].components[].expected`) for `input: vo2max` with a non-null reading. It is a single value in ml/kg/min based on age, sex and weight. The Fitness day contract lists `DailyScore.vo2max` and `DailyScore.vo2max_delta_7d`. D333–D336 (contract 2026-11-30) documents the `age.enabled` gate with an empty allow-list and calls the route both served behind the flag and “not served yet.” D337 (2026-12-01) records the first privacy version that names RYFT Age. The changelog gives rescore behavior on 2026-12-03 and no explicit date for the route going live.

> `vo2max` only: the VO₂ max expected for the account's age, sex and weight, in ml/kg/min, one decimal (L4178, see L35, L4101, L4166, L4188, L3661, L9116 and L9104)

## 7. App-wide goal on first run

**Served** — `User.goal` on `GET /v1/me` and `goal` in `PATCH /v1/me`, D304/D306, 2026-11-27. The response is open. PATCH accepts `health`, `endurance`, `strength`, `body_composition`, `performance`, and `null` (“decide later” or clear). First run may set it once the last `GET /v1/me` includes the `goal` key, even if its value is `null`. A goal-only PATCH needs no additional consent. A combined PATCH that sets `sex` or `weight_kg` has their consent requirements.

> **Send them only when the last `GET /v1/me` had the key `goal`:** (L1901, see L50, L1709, L1897–1907 and L9137)

## 8. Weekly review and Coach fragen

**Not served** — no weekly-review or Ask/chat route in the contract. `GET /v1/config` → `plus.features["coach.weekly_review"]` and `plus.features["coach.ask"]` are the documented feature keys (D362–D365, 2026-12-03). The `coach.enabled` section lists both after the daily note (D366–D368, 2026-12-03).

> the daily note first, the weekly review and Ask later. (L2702, see L2654, L5196 and L9101)

## 9. Changelog changes since 2026-12-03, inclusive

- **Served behind the allow-list · Today and Nutrition · 2026-12-03, D358–D361, D376, D379–D380.** `GET /v1/coach/brief` shipped under `today.recommendation`, followed by fuel signals, guardrails and plan variants. `GET /v1/coaching/daily-briefing` serves the same variant behind the flag. `GET /v1/coach/decisions` is served regardless of the flag, with consent required for writes. `MORNING_SCORE_BODY_BRIEF` and `COACH_GUARDRAIL` are behind the flag. “The daily brief serves the fuel signals, guardrails and plan variants.” (L9099, see L9100–9102)
- **Served · Nutrition · 2026-12-03, D354–D357.** `N2RScore.version` / `CoachingPlan` 1.2.0 includes meals through bedtime, including after local midnight, uses reconciled sessions and preserves measured zero workout load, covers combined race-day fueling minimums, and uses sex-neutral coaching under published policies. “N2R's bedtime caffeine subtotal and calibration include meals through bedtime, including on the next local date.” (L9103)
- **Unclear in production · Today / Profile, relevant to Fitness · 2026-12-03, D339/D351.** The `GET /v1/age` rescore rule returns the newest stored closed week when available. Otherwise it returns `locked` / `not_enough_data` with `window` and `locked.progress` both `null`. “`GET /v1/age` computes no live age” (L9104, availability in section 6 above)
- **Not served · Today / Profile · 2026-12-03–04, D362–D369, D377–D378.** `CoachBrief.plus`, `POST /v1/coach/note`, `GET /v1/coach/notes`, and the `coach` purpose of `POST /v1/me/ai-consent` remain contract work. The retention decision sets notes to 90 days. The Plus contract adds `User.plus`, `RemoteConfig.plus` and purchase routes including `POST /v1/me/plus/transactions`; the follow-ups cover purchase verification, restore and erasure. “**The coach notes are kept 90 days (the owner's decision of 2026-12-04; D366, D367; not served yet).**” (L9095, see L9096–9098, L9101 and L9092 for coach AI consent)
- **Served · Nutrition goal setup and editor · 2026-12-07, D381.** `GET`/`PUT`/`DELETE /v1/users/goal-profile` support version-aware editing via `GoalProfile.version`, `ETag` and conditional writes, with `412 precondition_failed` on a conflict. “`GoalProfile` gains `version` and `GET` and successful `PUT` with a profile send a matching `ETag`.” (L9094, see L844–854)
- **Served for the gated alpha · Nutrition · 2026-12-07, D370–D374 (D2), D384/D385.** The four recognition routes and `User.ai_consents` shipped. The follow-ups cover explicit allow-list membership, provider-specific AI consent, consent checks for draft reads and dispatch, upload and draft-store retry behavior, and quota/spend reservations. “`nutrition.recognition` requires explicit membership in the enabled flag's allow-list.” (L9088, see L9087–9093)
- **Served on merge · Onboarding and re-consent · 2026-12-08, D389.** `GET /v1/config` → `privacy_policy_version` moves to `2026-12-08`, prompting all accounts to consent again. It names meal photos via Anthropic's direct API, Sentry and RYFT Plus, and keeps naming RYFT Age and profile body data. The entry also clarifies the photo `market` input and records that the alpha list stays empty. “`GET /v1/config` → `privacy_policy_version` becomes `2026-12-08` with the merge, so every account is asked to consent again” (L9086)
- **No changelog change · Core Fitness tiles and first-run goal fields.** The 2026-12-03–08 rows list no change to `DayDetail.muscles`, `DailyScore.training_load`, the core Fitness tiles or `User.goal`. Related entries cover RYFT Age rescore behavior and the privacy version bump. “No field, route or code changes.” (L9086, see L9104 and changelog window L9086–9104)
