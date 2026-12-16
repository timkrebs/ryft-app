# Round 4 · lead gate and review (2026-12-15)

Codex implemented each ticket; its sandbox can't run `xcodebuild` or the simulator, so the lead ran the gate on the
working tree after every ticket and sent failures back into the same Codex task.

## Gate on the final tree
- `make lint`: `Import fold: 1065 golden keys agree (Unicode 17.0.0).` (passes)
- `make style`: `0/1325 files require formatting, 677 files skipped.` (0 errors; SwiftLint warnings only in untouched
  `AnalyticsPromptTests`, `PlusIntroductionTests`)
- `xcodebuild build-for-testing … RYFT_STRICT_WARNINGS=YES`: `** TEST BUILD SUCCEEDED **`
- 24 classes in parallel (Direction live/hosted/profile/inputs/measurement/strings/welcome/today layout/onboarding flow/
  scenario/no-device/launch, DirectConnections, FirstRunPlan, SignedOutOnboarding, AnalyticsOnboardingStep,
  CrashReportingOnboarding, NotificationPrimer, BetaScope, DevicesSyncNocturne, LogOutSignInMethod, SessionRPEModel,
  PresentedRoot, ReduceMotionScan, DirectionPresentedRoot): `** TEST EXECUTE SUCCEEDED **`

## Fixed during the gate
- Xcode 27.2 SILGen crash on a closure inside `#expect(await …)` (R1 test): hoisted into `let staleSaved`.
- R1: a preview used `Text("Male")` without the Direction table (`everyUseNamesTheTable`).
- Hosted tests that failed only in parallel: R1 Not now (sheet detent clipped the 44 pt frames), sweep All set (combined
  accessibility label) and Back revisit (offscreen node during the transition). All test-only.
- Codex wrote `CHANGELOG.md` and `docs/STATUS.md` lines (R4a); removed, they go into fragments at commit time.
- Flaky once, passed twice since: `DirectionLiveProfileHostedTests/openAccountPageShowsOnlyTheNewAccountAfterSwitch`
  (unchanged by this round).

## Follow-up (owner, 2026-12-15): Connect pages visible with "Coming soon"
- Garmin → 7a, Suunto → Connect 1. The primary button stays where Figma draws it, disabled, with "Coming soon" /
  "Demnächst" below it. "Use Apple Health instead" (the frame's wording) → step 8.
- `connect.garmin` (API.md:1725, 1740) and `connect.suunto` (filed in `docs/API_REQUESTS.md`) are compiled off.
  Nothing is sent to Connections (no discovery, start or confirm) while a flag is off or after a 404.
- Connect 2–6 exist as views with previews (`DirectionConnectStates.swift`) and aren't reachable from the flow.
- Gate: lint, strict build and the touched classes (including `FeatureFlagsTests`) are green; captured in EN and DE.

## Not done this round
- R4c Connect flow (Connect 2–6, contract check of `DirectConnectionsModel`/`DirectConnectionLink`): prompt ready in
  `codex-r4c.md`; its own round (budget). Step 6 already routes only on `available` and treats 404 as silent.
