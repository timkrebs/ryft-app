## 2026-12-23 · Direction week integration

Branch `feat/direction-week-integrated` on 4f26640f

### Done

- Integrated #276 at 06f3ef17. The combined simulator run reported 348 tests across 30 suites, including two skipped opt-in captures. The first-week preview, German Effort and Train and History UI tests passed on iPhone 18 Pro. Lint passed. The consolidated changelog and status match the base branch.

- Integrated the frozen week snapshot, outdoor recording work, onboarding, device routing and motion. Preserved all 1,066 existing Direction entries and verified the 1,193-key English and German catalog.
- Captured 38 revised About You screens and 48 Wear screens on the PR simulator, each with its accessibility tree.
- Swift Testing reported 655 tests in 42 suites with three opt-in captures skipped. Five XCTest cases passed. The two targeted UI tests walked Welcome to sign-in and opened Effort from a single accessible button on Today.
- The strict simulator and signed Debug builds passed. The iPhone 16 Pro launched the signed build. The simulator used synthetic credentials and loopback endpoints. The exercise catalog matches all 173 platform entries. The project lint checks passed.
- The owner approved the installed build for a PR on 23 December. This covers the interactive check and does not attest to every provider or permission state.

### Open

- See the [integration notes](../work/2026-12-23-week-integrated/review.md) and [device checklist](../work/2026-12-23-direction-week/device-checklist.md).
- The GPS explanation appears when recording is available. iOS asks for location on a deliberate GPS start. The current save path persists the summary only. The route archive and trimming tests do not establish end-to-end route retention.

### Blocked on Apple, Supabase or the owner

- Real sign-in, HealthKit, notifications and lock-screen behavior require device checks. Background GPS depends on enabling the location mode in Xcode. Direct connections require an offer from the service. No production flag changed.
