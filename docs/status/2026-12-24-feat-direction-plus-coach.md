# Direction plus-coach · 24 December 2026

Branch `feat/direction-plus-coach` on `feat/direction-today-details` (#285)

## Done

- Reviewed both local HTML prototypes (four Plus journeys and the race roadmap), the project rules and the platform contract through D464. Captured simulator screens and compared the race route, landscape, calendar, weekly bars, details, conversation and result to the supplied references.
- DEBUG launch arguments: `-demoMode YES -RyftDirection 1 -DirectionScenario normal -SummitPreview`. From Training plan choose Plan a race. Long-press the roadmap title for error states. The conversation uses local rules. The photo, offers, prices, plan, dates and sample transactions are isolated in memory. Relaunch to reset. No account data, uploads, AI service, analytics or real purchases in this example.
- The active sample changes only on explicit approval, with a second decision on replacement. Compare the date, weekdays, long run, training history category, cap and preference. Cancel or discard to return to the original week. Version checks reject stale suggestions. No live plan writes or enrollment. The live adapter filters unsupported features and preserves existing entry gates.
- Xcode Debug, iOS 27.3. iPhone 18 Pro Unit reported 440 tests in 37 suites including the 266-row calendar fixture. Nine StoreKit session cases were skipped by Unit. All nine passed separately in the Full plan with local StoreKit, including restore, refund, expiration and an account change. Xcode reported a missing simctl during post-test diagnostic collection, an AppIntents metadata skip and a StoreKit updates-listener diagnostic in the test harness. The xcresult was written. iPhone 18 Pro Max reran 71 checks in eight suites after the confirmation changes. iPhone 17e ran five Plus UI tests and both German and English race journeys, followed by two replacement-cancellation reruns. Lint including 173 exercises passed. SwiftFormat and SwiftLint checked the changed sources.
- [Race matrix](../work/2026-12-24-direction-plus-coach/WETTKAMPF.csv) and [fixture](../work/2026-12-24-direction-plus-coach/Beispielplaene.csv). Simulator and model results apply to the specified test layer only.

- PR #291 CI follow-up: restored the existing heading above Coming soon, retained the closed purchase gate, reviewed exact catalog index sets and used Direction presentation in previews. All 189 selected checks in 12 suites passed on iPhone 18 Pro including both live access cases.

## Open

Verify device motion, backgrounding, accessibility sizes, interrupted gestures, privacy changes, camera and StoreKit sandbox. Check the full Plus flow in German. The sample calendar starts on January 4, 2027 and does not accept arbitrary dates. Debug screenshots use local fixtures. The existing profile test harness logged UIKit appearance and layout diagnostics during hosted tests. See [acceptance matrix](../work/2026-12-24-direction-plus-coach/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

See docs/API_REQUESTS.md for consent and conversation, weekly coverage, event calendar, revisions, atomic replacement and entitlements. Real Plus remains gated. No platform, capability, production flag or signing changes. Owner handles device acceptance and merge.
