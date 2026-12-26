# Direction menu-coach · 24 December 2026

Branch `feat/direction-menu-coach` on `feat/direction-plus-coach` (#291)

## Done

- Built on #291 (877d83a5). Read the package and exercised all five local WebKit journeys. Run the Debug scheme with `-demoMode YES -RyftDirection 1 -DirectionScenario normal -SummitPreview`. Scroll to Plan meals in Plus, enter from meal ideas or a sample race session in week 2 or the race week. Long-press the coach name to simulate an error. Reopening retains the menu until the example session ends.
- Single in-memory conversation, four steps, typed local suggestions, preview differences for both weeks, immutable confirmed snapshot until successful confirmation, isolated checkmarks with increased-usage review and undo. The same optional example companion follows the selection in Plus. The planner uses the two supplied example weeks. It asks before using a separate sample when the race template does not match.
- No account reads, profile writes, enrollment, meal logging, HealthKit changes, purchases, telemetry, AI or uploads from the planner. Existing StoreKit and diary paths are unchanged. Rechecked the API through D464, including the D381 conditional goal profile and daily briefing. Gaps are in docs/API_REQUESTS.md.
- Debug iOS 27.3. iPhone 18 Pro simulator passed 160 tests in 23 suites, including the hosted accessibility layout (375 × 812, AX3, quiet motion, no figure), isolation and localization. Fixture tests compared 15 recipes, 210 meal slots and 166 shopping rows. iPhone 17e completed both German and English UI journeys. Compared simulator captures against the supplied reference images, then adjusted the large type controls and the proposal scroll anchor. The final repeat passed both end-to-end example routes and the existing Plus goal and editable photo scan UI regression. Lint, exercise validation (173) and style checks passed.

- PR #292 follow-up on #291 at 9ea12883: reviewed the exact menu index sets, adopted Direction previews and keyed transitions to the latest message or proposal. Reran 206 checks in 15 suites plus both UI journeys in German and English. All passed. Xcode skipped AppIntents metadata extraction because the dependency is absent.

## Open

Test interactive VoiceOver, interrupted gestures, backgrounding, very large sizes and real keyboard on device. No frame-by-frame animation timing measurement. The planner deliberately has no live dietary advice, arbitrary calendar, quantities or allergy assurance. The separate Fuel tab work in #287 must be reconciled at integration. See [acceptance matrix](../work/2026-12-24-direction-menu-coach/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

A live feature requires purpose-specific access, confirmed profile companion, scheduled event and training references, versioned menus, approved conversations, shopping and conflict recovery. No new API fields, release switches, signing or platform edits. Owner handles device acceptance and merge.
