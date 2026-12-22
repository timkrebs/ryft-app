## 2026-12-22 · HS6a · Apple Health access after the first sync

PR: (draft, to be opened)

- Done. Empty reads before a stream first returns data no longer skip its history. A one-time migration clears
  affected anchors per account. After the Health prompt, returning to the app more than 30 seconds after a sync
  triggers another attempt if sleep and vitals are still missing. Verification so far is Simulator-only for all
  changes. The tests use a mock because the Simulator cannot reproduce HealthKit's behaviour without read access.
- Open.
  - Device cases 1 and 2 on the owner's iPhone.
  - HS6b covers how Profile and Today show a late import.
- Blocked on Apple/Supabase/owner. None.
