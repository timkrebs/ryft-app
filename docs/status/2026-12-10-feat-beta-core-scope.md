## 2026-12-10 · The beta ships the core (RFT-220)

PR: `feat/beta-core-scope` (number in the PR).

- Done. Compiled defaults: the coach (`today.recommendation`, `coach.enabled`), `nutrition.diary_enabled`,
  `hydration.enabled`, `activities.manual`, `activities.recording`, `activity.live_hr` and `train.import` are now off;
  the pilot, the photo log, Plus, glass, push and Ryft light stay off. Demo data follows the beta.
- Done. The strain target (range, needle; reasons on Strain) shows whenever `score.strain_target` is served, without
  the coach. The platform serves it with `today.recommendation` only until D433 (`today.strain_target`) is deployed.
- Done. Every entry point of an off feature is gone. A link to one lands on Today. A request gate in `APIClient`
  (`FeatureRoute`) refuses an off feature's writes and reads.
- Done. Queued writes wait on the phone and go out when the flag returns. Erasures, withdrawals and the account export
  always go through.
- Done. The nightly UI tests `CoachRowsUITests.testNoRowWithoutStructureV2` and
  `DirectConnectionsUITests.testProviderStatusAndExplicitDisconnect` follow the beta flags. The second was also an app
  bug: the pushed provider page kept a snapshot of the model, so Connect stayed disabled after a disconnect until the
  page was reopened. The page now reads the model itself (simulator only, 6 of 6 runs; 2 of 4 before).
- Device-tested by the owner on 2026-12-10 (`838c63b9` merged with `main` `b565098a`). Not tested on the device: the
  first-run Health sheet (needs the app deleted) and the allow-listed nutrition account (moot, the flag is off for all).
- Code and security reviews: two rounds each, in `docs/work/2026-12-10-beta-scope/review.md`.
- Done (2026-12-11, fix round r1, the head architect's Codex review, 12 findings). Removal-only controls with the flag
  off (saved meals, recovery profile, Apple Health water writes, a conflicted sticker deletion; Delete in My Day and
  activity detail). Every send of a hidden feature rechecks account, consent, rollout and "still pending" right
  before each attempt; queued meals and imports are bound to their grant. A rollout teardown no longer deletes a
  photo draft. The Garmin page keeps the disconnect result (the open item from 2026-12-10). Simulator only; device
  check pending.
- Done (2026-12-11, fix round r2, the last). A sticker lookup's 404 never confirms an erasure, only the DELETE does; a
  weigh-in leaves only with an unchanged grant and no withdrawal in flight; a per-account withdrawal generation keeps
  meals and imports from before a withdrawal unsendable across a relaunch; a discard that fails is shown with Retry
  and the draft is never sent; the sign-out sync test delivers its 422. Simulator only; device check pending.
- Open for the platform: deleting a sticker and reading it for that deletion must work while hydration is off for
  the account (see the review log).
- Open. Platform D433 for the strain target. Ryft light (#229) rebases on this in `TodayView.swift`, `TodayTiles.swift`
  and the strings catalog.
