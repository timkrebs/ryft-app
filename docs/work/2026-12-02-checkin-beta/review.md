# Review: check-in beta (`feat/checkin-beta`)

Draft by Codex, behaviour review by ios-lead, then code-reviewer and security-privacy-reviewer in parallel on the
committed draft (read-only). Fixes by ios-lead (small, targeted), re-verified by code-reviewer.

## Blocking → fixed
- **PUT with the flag off** (both reviewers). `send(…, finishingSave: true)` relaxed the flag at dispatch, so a flag
  that flipped during the token fetch, a 401 retry or an App Attest renewal still sent the check-in. Against the
  contract ("only reads and DELETE with the flag off"). `finishingSave` is gone. A save stopped at dispatch is already
  staged and returns `.waiting`, and the outbox sends it once the flag is on again (D6 still holds: a PUT that has
  left is never cancelled). Tests: `flagOffAtDispatchStopsThePutAndKeepsTheAnswerForReplay`, and
  `flagOffAfterDispatchDoesNotCancelThePutOrReplayALandedAnswer` (flip after dispatch, with and without the response).

## Should-fix → fixed
- **Ring across days** (code-reviewer). Today's row is keyed by the phone's day, the check-in by the account's. After
  travel, a wearable score on the row could lose to an estimate for the neighbouring day. Now
  `RecoveryRing.resolve(…, shownDay:)`: the row's own wearable score always wins, and an estimate fills only a row for
  the same day. Tested.
- **Delete left the cached status** (privacy). Deleting an older check-in (flag off, or no load today) left the full
  check-in in the cached status. Now any cached status carrying the deleted date is removed. Test:
  `deletingAnOlderCheckinClearsTheCachedStatusThatHoldsIt`.
- **Row C while a night is scoring** (code-reviewer). The estimate replaced "Scoring your night" for a night that may be
  a wearable one. Now row C switches only when the scoring state isn't `.pending`. Test:
  `rowCKeepsScoringYourNightWhileANightIsPending`.
- **Identifiers** (code-reviewer). The tile was renamed `today.tile.recovery.estimated` on estimate days, which broke
  six tests' lookups, and the caption identifiers were never exposed. The tile keeps `today.tile.recovery`; the UI test
  checks its value.

## Open (nits, not in this PR)
- Delete needs a connection even for an answer only in the local outbox.
- Edit-sheet delete during a background replay says "Try again when you're online".
- If the status refresh after deleting today fails, the card stays hidden until the next scene change.
- `offersHistory` decodes three documents per Profile render.
- Demo data with the flag on drops today's wearable score before any check-in (testers only, intended for the demo).
- Nutrition detail line repeats the first "Readiness context" row on a check-in drop.

## Not run
- performance-profiler: no sync, launch or chart change; the new list holds at most 30 rows.
