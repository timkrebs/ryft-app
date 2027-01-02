# Activities · A2 transport and change feed
PR #401 · `feat/activity-transport-a2`

## Done

- Verified #387 on main at `88912d43`. Compared all 15 fixtures and ran the contract check against platform #526 at `a5ba0b78`.
- Prepared the shared APIClient for availability, gated summary writes, revision deletes, conflict lookup, inclusive history and changes. Recheck access after credential renewal. Commit the account mirror and cursor together. A reset preserves pending writes.
- Added available metadata to the local unconfirmed activity export. No new view, GPS permission request, pilot change, production probe, activity upload or manual sleep upload.
- Simulator only, using intercepted HTTP and synthetic data. 556 tests passed across 50 selected suites, 0 failures, 1 opt-in real-time yoga test skipped. All 16 new transport tests passed. No compiler warnings. `make lint` passed.
- After review, moved full mirror encoding and decoding off the main actor and added persisted read recovery for a missing conflict copy. Verified timeout, relaunch and read-only recovery on top of #394.

## Open

- Integrate the uploader scheduler, repository day refresh, conflict choices and sign-out flow. Test real server behavior, two devices, erasure and paginated export after P2. Device acceptance remains separate.
- Platform #526 still conflicts with main and has an unresolved Swift mirror review. No P2 implementation PR or matching remote branch was visible. See [the platform brief](../work/2026-12-28-training-delivery/Plattformauftrag.md).

## Blocked on Apple, Supabase or the owner

- Owner decisions on the recording build floor, pilot transition and consent version precede any rollout. No Apple or Supabase change requested.
