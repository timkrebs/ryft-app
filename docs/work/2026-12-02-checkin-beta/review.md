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

**Re-verified** by code-reviewer on the fix commit: all five correct, nothing new blocking.

## Open (nits, not in this PR)
- An answer only in the outbox (saved with the flag off or before consent) isn't listed in Past check-ins, so it can't
  be deleted there; it is sent once the flag is on again.
- Delete needs a connection even for an answer only in the local outbox.
- Edit-sheet delete during a background replay says "Try again when you're online".
- If the status refresh after deleting today fails, the card stays hidden until the next scene change.
- `offersHistory` decodes three documents per Profile render.
- Demo data with the flag on drops today's wearable score before any check-in (testers only, intended for the demo).
- Nutrition detail line repeats the first "Readiness context" row on a check-in drop.

## UI (ui-validator + ios-lead)
Captured from the Demo UI test (iOS 27.2 simulator, dark, default size; `shots/`). The licensed fonts are missing in
this checkout, so text falls back to the system face. To recapture: `mkdir build/checkin-shots`, then run
`RyftUITests/RecoveryCheckinUITests`.
- `2-today-estimated`: dashed Recovery arc in the same colour, hollow centre, tile "77 % Estimated" + "From your
  check-in", no band word, no sparkline. Matches D2/D3. The dashes read clearly at default size (the validator had
  asked).
- History rows, delete confirmation and empty state match D4. VoiceOver strings match D3 (read in code).
- Open (nits): the readiness ruler highlights "high" and the headline says "in balance" with a hollow centre (demo
  data; check on a real check-in day); Trends shows today's demo readiness; the history row surface is lighter than
  Today's cards; the empty state could say what a check-in is; the alert has no message; `spokenValue` falls back to
  "low" with no confidence (Today always passes one).
- Not checked: AX3, the edit sheet with Delete, low vs medium on screen, the Profile entry, reduced motion.

## Not run
- performance-profiler: no sync, launch or chart change; the new list holds at most 30 rows.

## Fix round 1 (Codex review of `ddbba71`; `fix-r1.md`)
Each finding first reproduced by a test that failed on `ddbba71` (`RecoveryCheckinStoreFixTests`,
`CheckinWakeDayTests`, `CheckinSheetAnalyticsTests`, `TodayNewestScoreRingTests`), then fixed.

code-reviewer + security-privacy-reviewer on the round, in parallel:
- **Blocking (privacy), fixed:** a `403 consent_required` or a consent-gate cancellation after staging left the answer
  in the outbox, sent after re-consent.
- **Should-fix, all fixed:**
  - Queued drafts survived a hold turning `consent_required`.
  - The invite gate staged a draft.
  - Open erasures were wiped on sign-out. They are now kept per account in defaults, as dates only.
  - A delete from Past check-ins skipped the server when a local draft existed.
  - A delete during a drain showed "try again when you're online".
  - Today and the widget could pick different scores.
  - A traveller's reopened sheet reported "changed on another device".
- **Re-verified:** both reviewers confirmed every fix. One new race was found and fixed: a failed save restored an
  older draft for a day erased meanwhile (`aDayErasedWhileItsSaveIsOutKeepsNoOlderDraftAfterNewerElsewhere`).
- **Accepted, open:**
  - `.policyUnknown` still stages a draft. Consent to the last-known policy is confirmed; any refusal or withdrawal
    outranks it.
  - The Today card stays on the account's day after travel.
  - ui-validator not run: the only visible change is the new inline validation line, with a `#Preview` of the refused
    state.
