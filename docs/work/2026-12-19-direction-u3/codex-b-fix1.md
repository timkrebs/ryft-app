# Ticket B-fix1: the slice B review's blockers

Read `codex-common.md` first (same folder). Its rules apply. Slice A is staged, and B1 and B2 are unstaged; leave what
these fixes don't need. Fix only these, each with a test that fails without the fix.

1. **Erasure warning from a stale grant (classes 2, 1).** `ProfileViewModel.withdrawalConsequences` decides the text
   from a cached grant. **Decision (the safe side, because erasure can't be undone):** show the erasure text when *any*
   version this phone knows for the account is `2026-12-22` or later: the stored user's consent, a pending or unsettled
   agreement, or the policy in force (`ConsentState`'s latest policy version). Show the old text only when all of the
   known ones are older. Don't add a network call. Tests: a cached `2026-12-17` grant with policy in force `2026-12-22` →
   erasure text; an unsettled `2026-12-22` agreement → erasure text; all `2026-12-17` → old text.
2. **A failed journal deletion must not be forgotten (class 6).** Persist an account-keyed "journal deletion owed" mark
   (defaults, like the other wipe obligations) before deleting, and clear it only after the removal succeeds. Retry it on
   launch and before the journal is next read for that account. While it's owed, the journal for that account reads
   empty and isn't written. Test: removal fails → relaunch → the retry removes it; the same account signing in meanwhile
   reads empty.
3. **Pending Apple Health undos at sign-out (class 6).** Before the journal is removed on sign-out or deletion, run the
   journal's outstanding delete intents through `HealthKitHydrationSync`'s existing deletion path, bounded by a short
   timeout. Then remove the journal whatever the result, as the owner decided. A late HealthKit save completion after
   the removal must neither recreate the journal nor touch another account's samples. Restore the
   `HealthKitHydrationSyncTests` expectation that an undone drink's samples are deleted, now for the sign-out path.
4. **Remote sticker lookup under an unresolved policy (class 1).** `HydrationStore.tagForScan`: a *remote* lookup
   (`api.hydrationTag`) requires the data gate to be open (`hydrationWriteHold(.data) == nil`), checked at the request
   boundary. A *local* tag still resolves and its drink still queues offline under `policyUnknown`, as now. An unknown
   tag that can't be looked up shows the existing "Couldn't read" notice (`configUnavailable`'s Direction view), not
   "Set up sticker". A consent refusal is honoured even when an invite gate also applies. Tests for each case.
5. **A signed-out sticker scan lost during sign-in (classes 6, 1).** Keep the pending sticker link until the account's
   first consent answer is known; then consume it once, or drop it on refusal, account change or hydration off. Test:
   an enabled config arriving before the user read.
6. **Export pagination bound (class 6).** `DataExport`'s hydration pages: reject a non-final page that makes no progress
   (no new rows), and cap pages and items the way the meal export does. A bound that is hit gives the existing
   `"hydration": {"status": "not_included", "reason": "failed"}`. Tests: rotating cursors with empty pages, and a cap.

The other findings are pre-existing and reported by the lead (late sign-out wiping the incoming account, the NFC write
after consent closes, stale scan prompt snapshots). Don't change them.

You can't run xcodebuild: type-check, `make lint` and `make style`, then list the classes I must run. Answer under 300
words.
