## 2026-12-29 · B2 live workout flow

Branch `feat/recording-flow` on B1 (#334)

### Done

- Connected preparation, optional time goal, sensor-free timer, manual laps, pause, minimize and return, confirmation, retry and saved summary to the same recorder. A Live Activity link can reopen only its matching recording and preserves a pause. Strength keeps its session path.
- Reuse the local recovery draft for the goal and lap boundaries. Checkpoint each lap. No account or location data in the return URL and no new wire fields. Show active, paused and total time and measured distance when available. A failed save keeps the frozen result for retry.
- All 343 tests in 30 simulator suites passed. Includes synthetic Yoga with 10 minutes active, 3 paused and 5 more active, goal progress, lap boundaries, recovery and stale or malformed links. Project lint passed, SwiftFormat was clean and SwiftLint reported no new findings. Checked English and German hosted SwiftUI captures at 393 × 852 against Direction components and tokens. No dedicated B2 frame was indexed.

### Open

- Land #334 before B2 and verify the combined branch against main. Keep the existing recording gate. No pilot or platform rollout.
- [Device checks B-01, B-02 and B-04](../work/2026-12-28-training-delivery/Abnahme.md) still need a signed iPhone for lock, background suspension, forced termination, permission changes and real Live Activities. Simulator checks used synthetic data. No live GPS, HealthKit or server verification.
- Goals and laps are local through the summary. No durable lap history, treadmill distance input, derived rate over gaps or new sync payload. These depend on follow-up contracts and GPS quality checks.

### Blocked on Apple, Supabase or the owner

- None for this implementation. Device acceptance and platform contracts remain rollout prerequisites.
