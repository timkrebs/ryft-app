# Codex task A1: W1, sign-in and onboarding in Direction

Read `docs/work/2026-12-14-direction-ab/codex-common.md` first; its limits, traps, review classes and gate apply.

## Context
- `app.design_direction` (Debug default on) makes `RyftApp` show `DirectionLiveRoot` (`Ryft/DirectionLive/DirectionLiveRoot.swift`)
  instead of `RootView`. Both use `AppRootContent` (`Ryft/App/RyftApp.swift`, around line 680). It owns the auth gate and
  every onboarding gate, in this order: splash while restoring; signed out; `onboarding.holdsFirstRun` splash; the full-screen
  `OnboardingFlowView` for `flowStep` (invite, consent, about you, wear/trackers); then `firstRunScreen` = analytics,
  crash reports, health, notifications, tracker setup; then the tabs, where later gates are sheets (`afterFirstRunSheet`) and
  the account hint is a sheet.
- Today, under the flag, those gates still render the **old** views (`OnboardingFlowView`, `AnalyticsOptInStepView`,
  `CrashReportsOptInStepView`, `HealthPermissionView`, `NotificationPrimer`, `TrackerSetupStepView`, `WelcomeView`, the
  after-first-run sheets). The signed-out screen is `DirectionSignedOut`, which opens the old `WelcomeView` as a sheet.
- `Ryft/Direction/Screens/Onboarding/` holds Direction's own onboarding prototype (`DirectionOnboarding`,
  `DirectionOnboardingFlow` with its own `DirectionOnboardingFlow` state, `DirectionOnboardingChoices`, `DirectionOnboardingActions`,
  `DirectionOnboardingWelcome`, `DirectionWelcomePicture`, `DirectionOnboardingIllustrations`, previews). Its state machine is a
  **mock** and is replaced, not wired: keep and reuse its page components (headings, choice rows, buttons, illustrations,
  welcome pictures), drop its own flow state and fixtures where they would decide anything.
- The data map is `docs/work/2026-12-12-direction-ui/data-map.md`: §1 Onboarding, §2 Writes, §4.2 and §5 Risks.
- There are no Figma frames for these flows. The owner's rule: rebuild the **current** flows (their order, their copy,
  their choices) from Direction components (`Ryft/Direction/Design`, `Ryft/Direction/Components`, and the onboarding page
  components above).

## Do
1. **An injection point in `AppRootContent`** for the gate views, so `RootView` keeps today's views and `DirectionLiveRoot`
   passes Direction ones. One switch keeps deciding which gate shows (do not duplicate the gate logic): e.g. a small
   protocol or struct of `@ViewBuilder` closures, one per gate (signedOut is already one), with the current views as the
   default. The `onChange`/analytics/`stepShown`/`firstRunScreenShown` modifiers stay exactly as they are and run for both.
2. **Sign-in in Direction:** the signed-out page offers Sign in with Apple and Google (whatever `AuthService.authEntry`
   enables; email auth is off in this build, but if `authEntry.emailEnabled` is true, show the existing email route rather
   than hiding it). The buttons call the same `AuthService` methods the current `WelcomeView` calls, with the same error
   handling and messages (sign-in failure, cancelled, offline). Keep `signOutNotice` and the 401 request ID that
   `DirectionSignedOut` shows today. Keep the welcome pictures only as illustrations (no account data before sign-in).
3. **One Direction view per gate**, each calling exactly what today's view calls:
   - invite code (`OnboardingCoordinator` invite methods and its error copy),
   - consent (the policy version and link from the coordinator, `agree`, the failure/retry paths, the "earlier consent"
     case; Agree's timing rules in `AgreeTiming.swift` stay in force),
   - about you (birth year, sex, weight, goal and baselines through the same coordinator/`BodyDetailsFields` logic;
     **sex and weight need the named Art. 9 consent exactly as today**: reuse the same gate, never send them otherwise),
   - wear / tracker picker and tracker setup, including Garmin direct (show it exactly when today's flow shows it,
     otherwise the Apple Health fallback) and "Just my iPhone",
   - analytics and crash reports opt-in (the coordinator's `answerAnalytics`/`answerCrashReports` with `AccountBinding`),
   - Apple Health (`healthIntroAnswered(true/false)`; **"Not now" works** and leads on exactly as today),
   - notifications (`PushRegistrar` accept / not now, as `NotificationPrimer` does),
   - the account hint sheet ("This is a new RYFT account": keep / use another account) and the after-first-run gate sheets
     (`afterFirstRunSheet`) in Direction styling, still ending with `presentedRoot()`.
   Back buttons and progress use the coordinator's `firstRunBackAction(from:)` and `progress(for:)`.
4. **Remove the mock:** Direction's own onboarding state machine, its fixtures where only the mock used them, and any trace of
   `direction.onboarded` (also the comment in `RyftTests/Direction/DirectionScenarioTests.swift` and any scenario that starts
   onboarding from `DirectionDefaults`). Debug scenario previews may keep sample data via preview producers.
5. **Strings:** reuse the current flow's copy. Where a Direction view needs the same text, prefer reading the existing
   `Localizable` key (pass the resolved `String` from `DirectionLive/` into the view input) over copying it. New strings: EN + DE.

## Tests (each must fail without the change it covers)
- Flag off: `AppRootContent` built with the default gate views renders today's views (e.g. a type check on the injected
  default, or a hosted test). Flag on: `DirectionLiveRoot` injects the Direction views.
- Class 1: from the Direction consent view the only write is the coordinator's `agree`; withdrawal during onboarding (if the
  current flow offers it) and a sign-out + sign-in keep the withdrawal; the about-you view does not send sex/weight without
  the named consent (use the existing coordinator test doubles in `RyftTests/`).
- Class 3: switching account A → B while a Direction gate is on screen shows B's gate state only (inputs derived; nothing in
  `DirectionLive/` caches A).
- Class 7: absent `app.design_direction` → current views.
- Class 8: no new log/breadcrumb/analytics with an account ID or a health route (grep your diff; add an assertion only if a
  new event is added — preferably add none).
- Class 10: German strings complete; the Direction buttons and links have 44 pt hit areas (a layout test like the existing
  Direction ones).
- Update `DirectionIsolationTests` / DebugOnly allowlists only if a moved file requires it, and say why.
