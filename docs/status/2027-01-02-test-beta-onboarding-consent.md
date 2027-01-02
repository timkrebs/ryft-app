# Capture the optional consent step after the birth year
Branch `test/beta-onboarding-consent`

## Done

- Reproduced the timeout for the sex and weight consent screenshot on unchanged main at `be07e1a0` and on the beta branch at `9cb7b482`. The control for a prefilled year can be enabled before the selection is ready for its action.
- Reused the existing page readiness check for the birth year and the actual consent step. Asserted that reaching the page posts neither consent nor a profile edit. The opt-in capture uses a synthetic account. No production code, policy or permissions changed.
- Captured all 20 pages in the iOS Simulator. Compared the year and consent pages with the Direction flow and the original About you frame 132:850, which groups the fields on one screen. The current flow keeps the optional fields behind a separate permission. `make lint` and the exercise snapshot check passed.
- The combined simulator run passed 159 tests across five suites with optional screenshots enabled. The existing navigation diagnostics also appeared on main. The profile snapshot still shows two English category labels in the German test environment. Check the actual language on device.

## Open

- On the internal build, verify the optional step on a new test account, including declining it. The screenshot test is opt-in.

## Blocked on Apple, Supabase or the owner

- Real Apple Health and notification prompts need device testing. No new access is required for this test change.
