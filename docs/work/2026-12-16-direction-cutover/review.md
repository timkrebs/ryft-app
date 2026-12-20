# Review: Package X, the Direction cutover

Owner device test 2026-12-17 ~07:30 (bundle 8): "passt" — the fresh install opened Direction's welcome; the kill
switch followed the server flag at the next cold launch (on; off without quitting stays; off after relaunch; airplane
mode → cache).

## Codex review 1 (classes 7, 3, 10; diff c1d981ff..190afdb7): no blockers

Fixed here: none needed (blockers only, per the brief). Follow-ups, not in this PR:

| # | Severity | Where | Finding | Decision |
|---|---|---|---|---|
| 1 | SHOULD | FeatureFlags.swift (resolve) | A non-Boolean `app.design_direction` fails the whole config decode, so the cached value decides. | Contract types flags as Boolean (API.md); a non-Boolean is a server bug and the cache fallback is the documented failure path. Follow-up: per-key tolerant flag decoding, platform-wide. |
| 2 | SHOULD | FeatureFlags.swift (Debug fallback) | Debug only: a cached config without the key, offline, falls to the branch default (on) instead of off. | Debug-only; Release is off. Follow-up with the branch default's removal after G2. |
| 3 | SHOULD | ScreenModels.swift (config fetch) | A launch read queued for a request slot across a sign-in could be sent with the new account's bearer; the answer is discarded by the binding check. | Nothing is shown or cached across accounts (class 3 holds); the send itself is the shared transport's request-slot behaviour, pre-existing. Follow-up for the APIClient owner. |
| 4 | SHOULD | FeatureFlags.swift (last-known) | A phone upgraded to 1.1.0 that launches offline, then signs out before any fetch, has no device value: signed out → Direction. | Narrow (needs no successful config read in the whole session). Follow-up: seed the device value from the verified account cache when unset. |
| 5 | SHOULD | LaunchHost.swift (wait view) | The ≤ 1.5 s Cloud wait is hidden from VoiceOver and has no loading label or focus hand-off. | Matches the system launch screen, which is also silent; follow-up with the launch sequence's VoiceOver work. |
