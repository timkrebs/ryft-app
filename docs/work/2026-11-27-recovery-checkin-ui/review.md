# Review — recovery check-in UI

One code-reviewer pass on the Codex draft (`3d172e2`), read-only. Verdicts by ios-lead.

| # | Finding | Severity | Decision |
|---|---|---|---|
| 1 | Editing a check-in in another time zone rebuilt its times on the device clock, moving them silently (Berlin → New York: 6 h) | blocking | **Fixed.** One clock rule (`SleepDialMath.clock(ofCheckinOffset:wakeTime:current:)`): the device zone when it had the stored offset at the wake, else the fixed offset. The sheet reads, composes and sends on it; answers alone send the stored instants. Test `editInAnotherTimeZoneKeepsTheTimes`. |
| 2 | DST night: bedtime shown/sent on the wake's offset (23:00 CEST shown as 22:00) | should | **Fixed** by the same rule (device zone when it matches), card too. Test `checkinClockFollowsTheStoredOffset`. |
| 3 | A `404` on a live save dropped the answer | should | **Fixed.** Kept in the outbox (not counted as `saved`), sent once the status answers again. Test `a404OnSaveKeepsTheAnswer`. A flag flip to off mid-request still ends the save (CancellationError): rare, the sheet stays open with its draft only if the user hasn't closed it. Follow-up. |
| 4 | The consent copy changes with the flag off | should | **Kept, by the brief.** The brief asks the consent text to cover what the user types *before* the flag goes on, with nothing bumped server-side; platform #252 (R12) asks the same and bumps the policy version itself. Copy is neutral ("Where it's available to you…"). |
| 5 | Consent-held answer said "sent when you're online" while online | should | **Fixed.** `CardState.waitingForConsent` with its own line (en + de). |
| 6 | Device zone ≠ account zone: the sheet uses `status.date` (the account's today) on the device clock | should | **Follow-up.** The contract defines `date` as the account's today and `{date}` as the wake time's local date; they differ only while the account timezone lags a trip. Recorded in STATUS open items. |
| 7 | A load started while consent was missing is joined by the gate-opened load, so the retry waits for the next trigger | nit | Follow-up (the next scene-active or Today appearance sends it). |
| 8 | UI test depended on the wall clock (drag before 06:55) | nit | **Fixed.** The wake pre-fill never starts in the future (ios-lead change, `prefilledWake`, tested), so the test needs no drag. |
| 9 | Demo Train never sets `workout_id`, so the summary's RPE row can't show in Demo | nit | Accepted: the row shows only with a real `workout_id`; covered by `SessionRPEModelTests`, device checklist item. |
| 10 | CLAUDE.md on main vs the main checkout disagree on German | nit | `origin/main`'s CLAUDE.md requires English + German; followed. |

## Round 2 — Codex adversarial review of `0b489ea` (2026-11-29)

Read-only Codex review, findings verified by ios-lead (a failing test or a reason) before any fix; the fixes then went
through a code-reviewer pass (one blocker, three should-fix, all taken). Tests: `RecoveryReviewRegressionTests`.

| # | Finding | Verdict | Fix |
|---|---|---|---|
| C1 | Recovery writes bypass the shared upload gate (Agree's `204` clears the refusal before `GET /v1/me` confirms; RPE asks no gate) | **Confirmed** (`checkinWaitsForTheSharedGateNotJustTheRefusal`, `sessionEffortAsksTheSharedGateBeforeItsPut`) | `UploadPath.recovery`; `AppEnvironment.recoveryGate` wired to `OnboardingCoordinator.uploadGate(for: .recovery)` (closed until wired), asked before every attempt (store and RPE); a stale policy is revalidated once first, as every outbox does; the outbox replays from `ScreenModels.gateChanged(.recovery)`, not on the 204. |
| C2 | The outbox reports "saved" without a durable commit; online answers live only in memory until a retryable error | **Confirmed** (`aRefusedOfflineCommitKeepsTheDraftOpen`, `anOnlineSaveIsOnDiskBeforeThePutAndLeavesWithTheAnswer`) | `persistPending` returns the store's commit; a refused one throws `notStored` and the draft stays open. Online saves stage before the PUT; a rejection the draft shows restores the previous queued answer; a refused stage leaves memory as the disk has it. |
| C3 | Quick log seeds the sheet from yesterday's cached status; a reopened sheet seeds from the server copy, not the queued edit | **Confirmed** (in ios-lead's A4 wiring; Today's card shared the queued-edit half) | `RecoveryCheckinStore.sheetStatus`: the wake day's status only (or a day-named one for a queued answer); Today and Quick log open from it, Quick log falls back to manual otherwise. `CheckinSheetModel` seeds from `pendingAnswer(for:)` first. |
| C4 | Travel: account's day + phone's clock names the wrong night | **Confirmed** (was round 1's #6 follow-up) | A new answer while the phone's date isn't the account's is refused with the reason (`otherDayNotice`), the draft stays; edits keep their own instants and clock. Saving for the phone's day instead was tried and dropped: the store, card and outbox know one wake day (code-reviewer finding 2). |
| C5 | DST: moving one handle recomposes the other endpoint (repeated hour), a skipped 02:30 saves as 03:00 | **Confirmed** | An endpoint the dial didn't move keeps its stored instant; a skipped time is refused (`.skippedTime`). A new pick in a repeated hour still takes the first occurrence (documented; choosing the second needs UI). |
| C6 | Support diagnostics include the check-in's date | ~~Rejected~~ **Reversed in round 3** (head-architect: platform #265 treats a dated check-in as a health record and dropped those dates from its access log) | `redactedPath` templates the day segments of `/v1/recovery/*` as `{day}` (`PUT /v1/recovery/checkins/{day}`) in Sync details, Copy diagnostics and the Report a problem payload; other routes keep their day. `noHealthValuesInTheDiagnostics` now asserts the date is absent. |
| C7 | A remote off arriving as a pending answer doesn't re-render what `newest` gates | **Confirmed** (`aPendingOffAnswerInvalidatesNewestReaders`) | `FlagStore.newestRevision` (observed), read by `newest`, bumped when a pending answer arrives; Today's and Quick log's sheets close via `offersSheet`/`sheetStatus`, the RPE row hides via `isVisible`. |

Open (nits): right after Agree, until `GET /v1/me` confirms, the sheet and card say consent is needed (the gate's own
word); a stale policy that can't be revalidated online shows the card's offline line.

Invariants the reviewer confirmed: flag off sends nothing and shows nothing (store, env, APIClient re-check, Train summary,
app hooks); wearable wins; queue never double-sends, is per account, expires at 14 days; `consent_required` reported once;
analytics carries tokens only; every new string has German; no diagnostic words.

## Round 3: Codex's second pass at `ac3ff66` (2026-11-29)

Each finding verified with a test that fails on `ac3ff66` (`RecoveryReviewRound3Tests`, plus
`aRefusedOnlineCommitSendsNothingAndKeepsTheEarlierQueue`), then fixed in the product. The mock mirrors APIClient's
dispatch check (`recoveryRequestAllowed`) and has hooks to hold the status read and the PUT.

| # | Finding | Verdict | Fix |
|---|---|---|---|
| R1 | Recovery uploads can leave after the gate closes: the dispatch check asked ownership and the flag only | **Confirmed** (`aGateClosingAtDispatchKeepsTheCheckinQueued`, `sessionEffortChecksTheGateAtDispatch`) | The dispatch closure asks the shared gate too, at every attempt (a 401 refresh or App Attest retry included): `heldBy == nil` for check-ins, `recoveryGate(.data/.erasure)` for RPE, so the erasure rule stays. A check-in stopped there stays queued (`.consentRequired`/`.waiting`); RPE shows the gate's message. |
| R2 | A refused outbox commit still let the live PUT go | **Confirmed** (`aRefusedOnlineCommitSendsNothingAndKeepsTheEarlierQueue`) | No commit, no PUT: memory goes back to the previous queue and `notStored` keeps the draft open. |
| R3 | A replay after relaunch can overwrite a newer check-in | **Confirmed** (`aReplayAfterRelaunchNeverOverwritesAnotherDevicesAnswer`, `aQueuedEditOfAnOlderAnswerGivesWay`; `aQueuedEditOfTheCurrentAnswerReplays`, `aLandedPutIsNotSentAgain` guard the other cases) | Client-only. `Pending.basis` = the `updated_at` of the server answer the edit began from (nil for a new one; old queues decode as nil). Before a replay, `GET /v1/recovery/checkins/{date}`: same body → accepted, nothing sent; still the basis (or none) → sent; newer (or deleted since) → dropped with the "couldn't be saved" notice. The read-to-PUT window stays open: `API_REQUESTS.md` RC1 asks for a conditional PUT. No op ID: the server has none to compare, and the body match covers a landed PUT. |
| R4 | An open sheet can save the previous wake day | **Confirmed** (`anOpenSheetNeverSavesAPreviousWakeDay`) | Today's sheet closes when `sheetStatus?.date` stops matching its `wakeDay` (Quick log's already did). The interactive save (`save(interactive: true)`) checks it after the gate's revalidation and throws `dayChanged` (new en + de string). |
| R5 | A gate-open or reconnect during a load is lost | **Confirmed** (`aGateOpeningDuringALoadStillDrainsTheQueue`; was round 1's #7 nit) | A `load()` that joins a running one marks `loadAgain`; the owner runs one more pass when the queue isn't empty. |
| R6 | Travel deletes queued answers on the phone's date | **Confirmed** (`thePhonesDateAloneNeverDiscardsAQueuedAnswer`, `anAnswerPastTheAccountsWindowGoesWithANotice`) | Expiry runs only after a fresh status, on the account's day (status date − 14), each with the notice; offline nothing expires; a `422` on replay stays the definitive rejection. |

## Round 4: Codex's pass at `bc11b36` (2026-11-29), the last one

Both highs in round 3's replay basis, each with a test that fails on `bc11b36` (`RecoveryReviewRegressionTests`, R7).

| # | Finding | Verdict | Fix |
|---|---|---|---|
| R7a | The basis was read at save time, so a refresh while the sheet was open made another device's newer answer the basis, and the save (or its replay) overwrote it | **Confirmed** (`anOpenSheetNeverSavesOverAnEditFromAnotherDevice`, `aQueuedSaveCarriesTheBasisTheSheetOpenedOn`) | `CheckinSheetModel` captures `store.origin(for:)` when it opens (RYFT's revision then, plus this phone's queued bodies) and passes it to `save(from:)`; the outbox carries it. With an origin, an online save first reads `GET /v1/recovery/checkins/{date}` and sends only while RYFT still has the basis, one of this phone's bodies, or none; otherwise nothing is sent, the outbox keeps what it had and the draft stays open with `newerElsewhere` (new en + de string). A replay makes the same check (newer: dropped with the notice, as before). |
| R7b | A PUT whose response was lost landed on RYFT; a later offline correction then met "newer elsewhere" and was dropped | **Confirmed** (`aCorrectionAfterALostResponseReplays`; `aLostResponseThenAnotherDevicesAnswerStillGivesWay` guards the other side) | `Pending.dispatched`: the bodies this phone sent (or queued) whose outcome isn't known, on disk next to the draft before each PUT (old queues decode as nil, at most 3). A GET that matches one of them makes its revision the correction's basis, so the correction replays; only an answer matching neither the basis nor these is newer elsewhere. Each confirmed read resets the basis to RYFT's revision and leaves only the body being sent open. |

Still open by design: the request-long window between the read and the PUT, closed by `API_REQUESTS.md` RC1 (conditional PUT, platform).
