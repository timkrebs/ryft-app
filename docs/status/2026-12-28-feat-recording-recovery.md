## 2026-12-28 · B1 recording recovery

Branch `feat/recording-recovery`

### Done

- Added local recovery behind the existing recording gate. On a durable store, write at start, pause and resume, every 30 seconds while running, and when minimizing or entering the background. Warn when the store is temporary or a checkpoint write fails. A paused draft retains its pause boundary.
- The existing LocalActivity holds revision zero and a coordinate-free TrackPipeline resume state. Scope recovery to the same account, grant and withdrawal generation. A fresh recorder opens paused without location, a route or a Live Activity. No new schema, permission, flag or platform payload.
- Followed [§3.9](../work/2026-10-22-my-day-activities/design.md#39-checkpoints-and-resume) for foreground recovery. Offer Resume for gaps under six hours on the same local day within the 24-hour session limit. Saving a partial ends at the checkpoint. Discard requires confirmation and leaves no tombstone. Only a successful save promotes the same ID to revision one.
- All 243 tests in 19 simulator suites passed, along with project lint, SwiftFormat and SwiftLint. Tests cover reopening the file in a new app graph, partial save and replay, timed writes while minimized, GPS restart, consent and account bounds, refused writes and discard. Verified German and English hosted captures at 393 × 852 against Direction components and tokens. No dedicated recovery frame was indexed.

### Open

- Physical device acceptance for [B-01, B-02 and B-04](../work/2026-12-28-training-delivery/Abnahme.md) remains open. Test force-quit during running and paused timers, screen lock and suspension, actual GPS permissions and Live Activity cleanup. iOS can suspend the timer. Progress after the last successful checkpoint can be lost.
- Synthetic data only. No staging, real HealthKit, GPS trace or second-device verification. Keep the existing rollout gates closed until platform and device acceptance. B2 and the P1-dependent wire contract remain separate.

### Blocked on Apple, Supabase or the owner

- None for local recovery. Hardware verification and the platform contract are still needed for rollout.
