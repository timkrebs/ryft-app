# Codex task C1-c: the fix (head architect's decisions, 20 Dec)

Worktree `/Users/tim.krebs/Development/Projects/ryft/app/build/wt-c1-policy`. Don't commit, push or stash. Don't run
xcodebuild (your sandbox has no CoreSimulator; the lead runs every build and test and sends failures back). Scratch in
`build/scratch/`. Don't edit `RyftTests/Analytics/PolicyNamingTableTests.swift` (the table; it is red on origin/main with
exactly the 21 issues the fix must clear).

## The fix: `Ryft/Analytics/AnalyticsCatalog.swift`, `namingPolicyVersions` only
1. `"meal_photo": []` and `"coach_action": []`: named in no published version, so always dropped. Keep the event
   definitions, the allow-list and every call site.
2. `"hydration_action": ["2026-12-22"]`.
3. Gate the four food-logging events with exactly the versions whose §7 names food logging:
   `"nutrition_search_completed"`, `"nutrition_food_opened"`, `"nutrition_food_logged"`, `"nutrition_diary_reopened"`:
   each `["2026-11-26", "2026-11-28", "2026-12-01", "2026-12-08"]`.
4. Don't add 2026-12-22 to any other list (`CrashReportingPolicy`, `ConsentState.profileBodyVersions`, or another event).
5. Rewrite the doc comment above the table: per version what §7 names (food logging 11-26 to 12-08; sync and
   Quick log 11-28 to 12-17; notifications, check-in, Plus, onboarding results 12-17; drinks 12-22 only; meal photo and
   coach in no published version, so an empty set and always dropped), and that `PolicyNamingTableTests` holds the
   table every list must match.
6. Read `Ryft/Analytics/Analytics.swift` around line 185–200 and confirm that an empty set drops the event under every
   consent and policy, nil included, and that the check runs when the event leaves the phone (queued and deferred
   events included), not only at `track`. If not, say so and stop.

## Existing tests that change with it
`git grep -n -E 'hydration_action|hydrationAction|meal_photo|mealPhoto\(|coach_action|coachAction|nutrition_search_completed|nutritionSearchCompleted|nutrition_food_opened|nutritionFoodOpened|nutrition_food_logged|nutritionFoodLogged|nutrition_diary_reopened|nutritionDiaryReopened|namingPolicyVersions|policyNamedEvents' -- RyftTests`
- `RyftTests/Analytics/AnalyticsPolicyGateTests.swift`: its pinned table follows the new lists. Add tests that:
  under consent and policy 2026-12-17, `hydration_action`, `meal_photo`, `coach_action` and each nutrition event are
  dropped while the other 12-17 events still pass; under 2026-12-22 (consented and in force) `hydration_action` passes
  and `meal_photo`/`coach_action` don't; under 2026-12-08 the nutrition events pass.
- Every test that expects one of these events to **reach the sink** (not just `track` capture via a fake tracker)
  under a policy that no longer names it: change its policy to one that names it (12-22 for hydration, 12-08 for food
  logging). For meal photo and coach there is none; such a test now asserts the drop instead. Name each changed test
  and say why in your answer. Tests that only check that `track` was called with the event (a recording fake before the
  gate) stay as they are.

## Reachability (report only)
Can a user under 2026-12-17 reach a call site of the four nutrition events today? Call sites:
`Ryft/Features/Nutrition/NutritionFoodPicker.swift:450`, `NutritionLogContext.swift:18,56`,
`NutritionMealEditor.swift:96`. Trace from `RyftApp`'s root: the Direction root (flag `app.design_direction`, now the
launch default after #254?) and the old path. Is Fuel "Coming soon" in Direction? Can the old path still be shown (kill
switch)? Answer with file:line for each step. Same question, briefly, for meal photo and coach call sites.

## CI traps (app)
1 presentedRoot(); 2 Reduce Motion helpers; 3 SwiftLint/SwiftFormat on tests too (no `as!`, no extra blank lines);
4 warnings are errors; 6 contract models compile in the models-only build; 7 a test that pins a count or a list
changes with the feature: search for the old value; 8 the lead runs every test you touched; 10 no wall clock;
12 both toolchains; 14 no host time zone or locale.

## Before you finish: read your own diff against these review classes
1 Consent and withdrawal (the check runs at send, for queued and in-flight events too).
7 Flags and config (an unknown/absent policy drops a gated event; nothing reopens).
9 Policy versions come from the head architect: only those named here.
Plus: could any event a text in force names stop by mistake? (Under 12-17: the sync events, Quick log, notification
opens, check-in, Plus, onboarding step results, and every ungated event, must still pass.)

## Return
The diff summary, the changed tests with reasons, the Analytics.swift confirmation, the reachability trace, and the
list of test classes the lead must run (every class your diff touches or that references a changed name).

## Addendum (lead, after your stop at step 6)
Step 6's bar was too strict; proceed with everything. The lead verified: `queueCovers` is persisted
(`Analytics.swift:104,126`), so at the first launch of this build the old queue, which covered hydration_action /
meal_photo / coach_action under 12-17, loses coverage and `reevaluate()` drops it before any send. Batches already handed
to PostHog are the existing documented design (PostHogSink.swift:105–112) and out of scope.
One gap to assess (don't fix unless it is small and contained in Analytics.swift): the four nutrition events were
ungated, so they never were in `queueCovers`; a nutrition event queued by the old build under 12-17 is not purged by
lostCoverage after the update. Say whether that's reachable (depends on your reachability trace) and, if it is, propose
the smallest fix (e.g. persisting the gated-event set with the queue, and purging when an event name newly gated is
not covered). If the old path can't reach the nutrition call sites under Direction, report it as a residual and change
nothing there.
