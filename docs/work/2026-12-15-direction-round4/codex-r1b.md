# R1b · Consent (`132:749`) exactly the frame

Rule: 1:1 with the frame. Saved read: `docs/work/2026-12-12-direction-ui/figma/frames/132-749.{tsx,md,png}`. Re-read the
frame with `get_design_context`, `get_screenshot` and `get_interaction_context` and log the calls.

The page is: Back; progress; title and subtitle; the two cards ("Process my health data", "Share anonymous usage data");
the footnote **"You can withdraw either one in Profile → Privacy and data."**; "Agree and continue"; then "Read the privacy
policy". In `Ryft/Direction/Screens/Onboarding/DirectionConsentGate.swift` (and its live mapping in `Ryft/DirectionLive/`):
- **Remove the age line** (`consent_minimum_age`) from the footnote. Remove the key from the catalog only if nothing else
  uses it (grep first).
- The only allowed difference (exception 1, the law): both boxes start **unticked**; "Agree and continue" is enabled
  once the health box is ticked (and the policy version has loaded). Keep the existing reset on a version change.
- Anything else the page shows in the normal flow that the frame doesn't draw goes. Check each:
  - `crashChoice` / `offersCrashChoice`: if crash reports are asked on their own step in the normal Direction flow
    (see `docs/work/2026-12-15-direction-round3/back-buttons.md` and `DirectionOnboardingFlow.swift`), remove the crash
    choice from Consent and make sure the separate step still asks it; if it can only be asked here, keep it and report
    why (don't break the crash-report opt-in, class 1).
  - `earlierConsent` note: keep only if it shows solely in a rare case (a re-consent after a policy change); otherwise
    remove. Report which.
  - Error, policy failure and retry stay (exception 2: errors).
- Match the frame's card sizes, gaps, type, the footnote's style and position, and the buttons.

Tests (each must fail without the change): Agree disabled with both boxes unticked, enabled after the health box only;
the footnote is the single withdraw line (no age line); class 1: Agree with analytics unticked records no analytics
opt-in. Extend the existing Consent gate tests (`grep -rl consent.agree RyftTests`).

Capture Consent in the simulator to `docs/work/2026-12-15-direction-round4/captures/r1b-consent.png`, compare with
`132-749.png`, and fix what differs.
