## 2026-12-30 · B4 timer recovery and C1 GPS preparation

Branch `feat/timer-gps-safety`

### Done

- Integrated the local-only upload protections and current translations into #357. Verified 420 simulator tests and all required checks, then merged #357 as `c3dbb671`.
- Treat the recording flag as timer access. Gate the picker, onboarding, start, resume and location callbacks separately. Only an explicit, in-memory Debug preview can offer GPS for walking and running. Existing GPS checkpoints can still be saved or discarded.
- Restart the live filter after gaps over 10 seconds, omit unmeasured spans and mark partial totals. Keep them out of whole-session rates, Live Activity distance and uploads. Preserve the marker locally and in export without adding wire fields or storing a route.
- Passed 438 Swift Testing cases and six XCTest cases on the simulator, project lint, explicit simulator process termination and a separate simulated GPS background switch. Compared hosted German and English previews against Direction tokens and components. No indexed recording frame. Fixed endpoint clipping.
- An isolated, signed unit host on iPhone 16 Pro saved and reopened synthetic yoga and paused indoor running checkpoints across two launches. Active and elapsed times, 5 km treadmill input, idempotent saves and unchanged authorization passed. The installed TestFlight app was not replaced. See [acceptance notes](../work/2026-12-28-training-delivery/B4-C1.md).

### Open

- Verify the signed user flow with lock, minimize, permission dialogs, forced termination, discard and Live Activity cleanup. The iPhone test used a normal test host relaunch. Only the simulator explicitly killed the process. GPS reference walks and runs, accuracy and battery measurements remain open.
- No changes to production, TestFlight, server flags or platform code. No HealthKit or real GPS session. P1 remains undocumented in the platform API at `2d7e786c`.

### Blocked on Apple, Supabase or the owner

- Physical field acceptance and a separate platform grant are prerequisites for a GPS pilot. Activity publication remains disabled pending the [platform contract](../API_REQUESTS.md#training-delivery-open-2026-12-28).
