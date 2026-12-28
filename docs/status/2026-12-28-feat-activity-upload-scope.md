## 2026-12-28 · Independent activity and sleep contracts

Branch `feat/activity-upload-scope`

### Done

- Started the contract-independent part of [A2](../work/2026-12-28-training-delivery/README.md) after #322. Activity and manual sleep uploads check separate endpoint availability before queue selection, again after consent revalidation, and for retries, deletes and status. An unavailable route holds only its own rows. Both capabilities stay off in APIClient.
- Keep the data-loss warning for both kinds of pending changes. Check for an eligible request before offering Send first and recount after a partial flush. Activity reads and export already use the activity contract alone.
- Added synthetic mixed-queue tests for both directions of partial publication, route failures, retained deletes, logout and export. No new wire models, production requests, remote flags or database changes.
- Simulator verification passed with 260 tests in 39 suites. Project lint and SwiftFormat passed. SwiftLint reports existing style warnings in unchanged lines.

### Open

- P1 is still required. The platform API last changed in 622196e6 and has no published activity or manual sleep write contract. Keep live support disabled pending fixtures, independent rollout decisions and a rule for pre-existing rows. No staging, physical device, HealthKit or scoring acceptance in this change.
- Follow the [platform handoff](../work/2026-12-28-training-delivery/Plattformauftrag.md) for the offline Padel case and later watch import. A-08 has synthetic app coverage only.

### Blocked on Apple, Supabase or the owner

- None for the separation in the app. Platform decisions remain open as above.
