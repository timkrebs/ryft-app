## 2026-12-28 · Duration for manual activities

Branch `feat/activity-duration`

### Done

- After #324, took the local duration editor from [A3](../work/2026-12-28-training-delivery/README.md) forward. Manual entries accept 1 minute to 24 hours, with four presets and the same accessible hours and minutes controls as the profile. A new start keeps elapsed time. The end remains editable. Recorded and merged times stay read-only.
- Exercised the app side of A-03 in English and German. Entered Monday 18:00 Padel, 45 minutes, effort 6 and “Doppel” offline. Reopened the on-disk SwiftData store, dropped a mock reply and verified the retry used the same ID and preserved the fields. Checked the manual timing part of A-07 across midnight and both Berlin clock changes. Also tested stale account bindings and future-end validation.
- 138 tests in 10 suites passed on the iOS simulator. Project lint, SwiftFormat and SwiftLint passed. Compared hosted simulator captures at 393 × 852 with Direction 253:3094. The duration row gains a disclosure and an inline editor. No new strings or wire changes.

### Open

- The [P1 handoff](../work/2026-12-28-training-delivery/Plattformauftrag.md) still needs a published activity contract and shared fixtures. The API document last changed at 622196e6 when checked. Both live upload capabilities remain closed. Real device, second-device read, staging retry, watch matching and day attribution remain unverified.
- In parallel, B1 can connect the existing coordinate-free TrackPipeline resume state to account-scoped storage and paused recovery after relaunch. Check that the gap adds no movement and that an unfinished recording cannot upload.

### Blocked on Apple, Supabase or the owner

- None for this local editor. Platform work remains as above.
