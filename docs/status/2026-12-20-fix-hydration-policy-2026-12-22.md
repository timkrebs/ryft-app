## C1: analytics events follow the privacy texts (2026-12-20)

PR: see the branch `fix/hydration-policy-2026-12-22`. Merge: the owner's word (post-train; not part of 0.1).

- **Done:** `hydration_action` → 2026-12-22 only; `meal_photo` and `coach_action` → no version (always dropped); the
  four food-logging events gated to 2026-11-26 … 2026-12-08. `PolicyNamingTableTests` checks every policy list
  (analytics events, crash reports, sex and weight) against the published texts. It was red on `origin/main` (21 issues)
  and is green with the fix. Simulator only; nothing visible changes.
- **Open:** U3 adds 2026-12-22 to the other lists and empties `pendingFor20261222`. Two pre-existing gate findings from
  the review are in `docs/work/2026-12-20-c1-policy-lists/review.md`: analytics consent read from the mutable user, and
  a deferred token after a failed sink start.
- **Blocked on the owner:** the merge.
