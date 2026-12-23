## 2026-12-22 · HS6a · Apple Health access after the first sync

PR: draft, branch `fix/sync-late-access-no-anchor`. Plan, design and review:
`docs/work/2026-12-22-sync-late-access/`.

- Done. Empty anchored reads before a stream first returns records no longer skip its history. Each account checks
  each stream once, including streams enabled later, and clears anchors with no evidence from anchored reads.
  Interrupted late imports stay scheduled across relaunches. After the Health prompt, returning to the app retries
  when sleep alone is missing or no vitals have arrived. The wait doubles from 30 seconds up to five minutes.
  Verification so far is Simulator-only. The tests use a mock because the Simulator cannot reproduce HealthKit's
  behaviour without read access.
- Open.
  - Device cases 1 and 2 on the owner's iPhone.
  - HS6b covers how Profile and Today show a late import.
- Blocked on Apple/Supabase/owner. None.
