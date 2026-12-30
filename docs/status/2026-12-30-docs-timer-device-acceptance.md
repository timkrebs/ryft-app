## 2026-12-30 · B4 and C1 device acceptance, P1 handoff

Branch `docs/timer-device-acceptance`

### Done

- Merged #363 after required checks passed at `783350b5`. Verified merge commit `2f951c1e` and built its signed device tests.
- On iPhone 16 Pro, iOS 27.2.1, the isolated signed host restored both synthetic checkpoints after a forced process kill. The timer continued over a real lock. Walking obtained live location updates in the background while locked. The test did not save an activity. The regular TestFlight installation remained separate.
- Passed 97 automated recorder, pipeline, location, upload and Live Activity tests, six onboarding tests and the live recording integration suite. See the [device report](../work/2026-12-28-training-delivery/B4-C1.md) for two unstable UI tests and limitations.
- Updated the [P1 platform brief](../work/2026-12-28-training-delivery/Plattformauftrag.md) against platform `2d7e786c`, including compatibility for existing pilot builds and typed contract fixtures for App A2. No platform edits, rollout or deployment.

### Open

- Verify foreground return on the merged build, six GPS reference trials, denied and reduced accuracy, actual Live Activity cleanup, and the complete timed user flows. Keep the two intermittent UI test failures open. The separate field report lacks a verified build and measured reference.

### Blocked on Apple, Supabase or the owner

- iOS refused the development test host on the final repeat after earlier successful launches. Local signature verification passed. Resolve the device trust issue before further signed test runs. The temporary host was removed. Field trials require a participant. P1 still needs the platform contract PR.
