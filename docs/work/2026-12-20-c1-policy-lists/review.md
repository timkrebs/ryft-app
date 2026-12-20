# C1 review (ios-lead, 2026-12-20)

## Decisions (head architect, 20 Dec, after the stop in `report.md`)
1. `meal_photo`, `coach_action`: named in no published version → `[]` (always dropped).
2. `hydration_action`: `["2026-12-22"]`.
3. The four food-logging events are gated with the versions whose §7 names food logging: 2026-11-26, 11-28, 12-01, 12-08.
4. 2026-12-22 is checked one way only; what it names that the lists don't carry yet is in `pendingFor20261222` (U3 empties it).
5. No compiled current version; every version in any list must be a row; the rows are the published files under
   `web/content/legal/en/privacy/` on platform `main` (plus 12-22 from `legal/publish-2026-12-22`). A new published
   version nobody adds fails the review, not the test.

## Red before, green after (simulator `RYFT C1`, iOS 27.2)
- Red on `origin/main` 815033ef + the new test: `PolicyNamingTableTests.eachListMatchesThePoliciesNamingItsPurpose`,
  21 issues (the key set; hydration_action, meal_photo, coach_action extra for 12-17; hydration_action missing 12-22;
  each nutrition event missing 11-26, 11-28, 12-01, 12-08). `everyListedVersionHasAPolicyRow` passed.
- Green with the fix: both tests, and 39 classes (touched, using, scans) passed.

## Reachability of the food-logging events (Codex trace, lead spot-checked)
Direction cannot reach them. Fuel is "Coming soon" (`DirectionLiveRoot.swift:14–28,147–159`,
`DirectionAppShell.swift:612–618`), and Quick add's meal and barcode tiles are inert (`DirectionQuickAdd.swift:59–65`).
The old root can still reach them while the kill switch shows it, behind the nutrition flags (default off), signed in,
not in demo: `NutritionView` → `NutritionMealEditor.swift:96` / `NutritionFoodPicker.swift:450` /
`NutritionLogContext.swift:18,56`. They are gated in both cases now.

## Codex adversarial review (working tree): needs-attention, 2 findings, both pre-existing, outside the diff
- **High (pre-existing, class 1/2): analytics reads consent from the mutable cached user** (`AppState.swift:177–180`),
  not `confirmedConsent`. A late PATCH answer could write back a grant after a GET recorded a withdrawal made on
  another device. It applies to every gated event today, sync and Quick log included. Not fixed here: changing the
  source touches `App/` and `Environment/` (ios-architect first), and it could stop events that a text in force names,
  which C1 must not do. **Follow-up for the head architect.**
- **Medium (pre-existing, class 7): `deferredPeriod` checks `sink.canSend`, not `running`** (`Analytics.swift:306`).
  After a failed sink start, a deferred token issued under 12-22 can outlive a 12-22 → 12-17 → 12-22 round trip.
  `deliver()` still checks the policy in force at send time, so nothing leaves under a text that doesn't name it.
  Residual.
- No test assertion was weakened. Static checks rejected all 144 single-membership mutations, the nine pending
  additions included.

## Queue on upgrade (lead-verified)
`queueCovers` is persisted (`Analytics.swift:104,126`). Under 12-17 the old queue covered hydration, meal photo and
coach, so it loses coverage and is dropped at the first `reevaluate()`. `PostHogSink.start` also drops every earlier
build's queue (`queueBuildKey`), which covers the formerly ungated nutrition events.

## Review classes
- 1 Consent and withdrawal: tested (`rollingBackFromDecember22DropsQueuedAndDeferredDrinks`,
  `december17KeepsSyncQuickLogAndTheFourBetaEvents`).
- 7 Flags and config: tested (an unknown or absent version drops a gated event: `anythingElseDropsThemBeforeTheSinkButKeepsTheRest`).
- 9 Policy versions: tested (`PolicyNamingTableTests`); versions only from the head architect's decisions.
- 2–6, 8, 10: not applicable (no state, queue, account, once-only, log or copy change).
