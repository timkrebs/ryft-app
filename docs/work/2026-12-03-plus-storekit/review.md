# RFT-144 · reviews

## Step 1 (feat/plus-store), on fd45f3e0

Reviewers: code-reviewer, security-privacy-reviewer. No blocking finding from either.

| # | Finding | From | Decision | Where |
|---|---|---|---|---|
| CR1 | A Plus `200` superseded an in-flight `GET /v1/me` and nothing re-read: its fresh fields were lost | code | Fixed: a superseded read schedules a follow-up read; supersede only with a cached user | 8f24a3cf |
| CR2 | Buying again after a failed POST showed nothing (StoreKit returns the owned transaction) | code | Fixed: the last failure per transaction shows again | 8f24a3cf |
| CR3 | A `.silent` answer (App Attest, gate, cancel) used up the once-per-launch send | code | Fixed: sent only once an attempt leaves | 8f24a3cf |
| CR4 | A `404` without a code on the POST should be "could not activate" | code | **Rejected**: API.md says that `404` means the flag is off or the server older: keep unfinished, no purchase surface | — |
| CR5 | Listener and sweep deliveries set the user's state and analytics (a renewal tracked `activated`) | code | Fixed: only purchase, restore or a pending Ask to Buy are user-initiated | 8f24a3cf |
| CR6 | Closed enums `source`/`environment` failed the whole `Plus` | code | Fixed: an unknown value reads as nil, `active` kept | 8f24a3cf |
| CR7 | A cancelled Restore showed "store unavailable" | code | Fixed | 8f24a3cf |
| CR8 | Test gaps (attempt check in the mock, gate timeout, background policy) | code | Fixed | 8f24a3cf |
| SP1 | Don't send a transaction whose app account token is another account's | security | **Rejected**: the brief's case "a purchase that belongs to another account: say so, offer to sign in" needs the server's `409 plus_other_account`; the server already holds both accounts' purchases. Noted for the owner (privacy text) | — |
| SP2 | `rawCode` is any server string, logged `.public` and in diagnostics | security | Fixed: only `^[a-z0-9_]{1,64}$`, else `other` | 8f24a3cf |
| SP-owner | Privacy manifest and App Privacy: Purchase History; privacy policy text | security | Needs you (owner) | — |

Test stabilisation (test-engineer, 86c9b850): `SKTestSession`'s expire changes only the session's record until
`AppStore.sync()`; transactions from an earlier test outlive `clearTransactions()`, so setup drains them.

## Step 2 (feat/plus-intro), on 52d955a2

Reviewers: code-reviewer, ui-validator (dark, AX3, German). No blocking finding. All fixed in 0ee19f93.

| # | Finding | From | Decision |
|---|---|---|---|
| CR1 | A Restore that found nothing, or was cancelled, read the same | code | Fixed: `PlusRestoreOutcome` (found, nothing found, failed, cancelled); a cancel says nothing |
| CR2 | A failed product load replaced Ask to Buy's pending panel on reopen | code | Fixed: it only overrides idle or the same failure |
| CR3 | "RYFT Plus is on" after a Restore | code | Fixed: "RYFT Plus restored." |
| CR4 | Features set to `false` must not appear | code | Fixed, tested |
| CR5 | The pending panel was not announced | code | Fixed |
| CR6 | The plan card took the whole product list | code | Fixed: `displayName(forProduct:)` |
| CR7 | Test gaps (product error, account switch, restore outcomes) | code | Fixed |
| UV1 | AX3 shots showed seams from the stitched scroll | ui | Fixed in the shot helper (`coveredTop`) |
| UV2 | Teaser preview sat on a real-looking brief | ui | Fixed: a neutral "A usual day" card |
| UV3 | German hyphenated the example and feature rows | ui | Fixed. Terms/Privacy links keep hyphenation: "Nutzungsbedingungen" is wider than an AX3 line |
| UV4 | Example label too bright; Details looked like a button | ui | Fixed: `textSecondary`; Details is an underlined link |

## Step 3 (feat/plus-profile), on d70b0692

Reviewers: code-reviewer, ui-validator (dark, AX3, German). No blocking finding. Fixed in 46087be6.

| # | Finding | From | Decision |
|---|---|---|---|
| CR1 | A failed Restore hid a stale Plus | code | Fixed: the failure, then the stale notice, the plan, Manage and Restore; the row keeps "as of" |
| CR2 | "Nothing to restore" guessed from the state | code | Fixed: from `PlusRestoreOutcome`; a cancel shows nothing |
| CR3 | Demo lost the deletion warning | code | Fixed: Demo always shows the note and the general paragraph with Manage (never claims a renewing subscription) |
| CR4 | Manage sheet anchor without a stable identity; two `Fmt.date` overloads; preview-only parameter in release | code | Fixed |
| UV1 | Delete alert not captured | ui | Fixed: en, de, en-AX3, de-AX3, signed in and Demo |
| UV2 | Slots composite looked dimmed | ui | Fixed: full brightness |
| UV3 | Dates and the AX3 link gap | ui | Fixed: no break inside a date at AX3 |

## CI

- #188: the strict-warnings build failed on Apple's `SKTestTransaction.h` (deprecated `SKPaymentTransactionState`) when building the StoreKitTest module. Fixed in `Production.xcconfig` for RyftTests only (clang deprecations stay warnings).
- #189: two string-key lines over SwiftLint's 280-character limit; `swiftlint:disable:next line_length`, as elsewhere in the app.

## CI: StoreKit session tests on a fresh simulator

- **Seen:** on #188, `buy()` hung for 120 s. The task-group `withDeadline` could not return before StoreKit did, so its 10 s and 30 s deadlines never fired.
- **Fixed:** `StoreKitDeadline.swift` races an unstructured task, so the deadlines are real. The warm-up makes one throwaway purchase.
- **Root cause of the hang:** a screenshot during the hang shows the system's "Sign in to Apple Account" prompt. The first purchase on a never-used simulator raises it despite `disableDialogs`. No purchase in that process answers, and a unit test cannot dismiss the prompt. In the next process on the same simulator, all 9 pass in 3.7 s. CI creates a new simulator for every job.
- **Decision (lead):** when the first purchase gets no answer at all, the suite records a known issue ("StoreKit on this simulator isn't primed") instead of failing. Products that are never served, or a purchase that StoreKit answers with an error, still fail. The suite is verified on primed simulators: 3 fresh processes and 10 iterations, all green.
- **Superseded (Codex r1, finding 6):** a known issue let a green check stand for nine scenarios that never ran. Now:
  - The suite runs only where `RYFT_STOREKIT_SESSION_TESTS=1`. `TestPlans/Full` sets it, so the suite runs in the nightly and in manual `plans=full` runs. In the Unit plan (the required PR job) it is reported as skipped, not passed.
  - Where it runs, an unprimed simulator records a **failure** in every test.
  - The Full job first makes one throwaway run of the suite ("Prime StoreKit", result ignored) to get past the prompt, since the next process's purchases answer. Not yet seen on CI: if the prompt outlives the process there, the nightly is red until priming is solved.
- **Open:** the required PR job has no live StoreKit coverage. Only the mock-based `PlusStoreTests` run there.

## Codex r2 (last round)

Every finding held: each new test failed on the old head before its fix.

| # | Finding | Test | Fix | PR |
|---|---|---|---|---|
| 1 | No Restore entry without a shipped benefit | `aReturningSubscriberCanRestoreWithoutTheOffer`, `restoreDoesntWaitForSomethingToBuy` | Free slot shows when the offer can open or `PlusStore.usesStoreKit`; page Restore follows `usesStoreKit` | #190 |
| 2 | Uncoded 404 strands a delivery across re-enable | `aDeliveryKeptByAMissingRouteIsSentAgainOnceTheRouteRecovers` | `routeLocked` deliveries leave `attempted` when the route lock clears | #188 |
| 3 | Reconciliation GET joins a pre-POST flight | `theReadAfterAnAmbiguousPostAnswerStartsAfterItAndAnOlderReadIsNotStored` | Supersede `.me`, read `.changed(since:)` | #188 |
| 4 | Purchase 200 finishes a same-ID revocation | `anEarlierPurchaseConfirmedLeavesARevocationOfTheSameIDUnfinished`, `LatestTransactionsTests` | `finish(PlusTransactionVersion)`; live adapter finishes only the newest version (`LatestTransactions`) | #188 |
| 5 | Request leaves after kill switch | `aPostHeldAtItsAttemptCheckDoesNotLeaveOncePlusTurnsOff`, `aTokenRequestHeld…` | `checkRequest` requires `usesStoreKit` (silent) | #188 |
| 6 | StoreKit while disabled | `turningPlusOffEndsTheUpdatesSubscriptionAndOnSubscribesAgain`; `flagOffSubscriberSeesTheStatusWithoutRestoreOrOffer` | Off cancels the updates listener (#188); `appear()` gated on `usesStoreKit` (#190) | #188, #190 |
| 7 | Blanket clang deprecation downgrade; `! grep` never fails | `make check-ci-warnings` (in `lint`): SDK-only log exits 0, repository-header log exits 1 | `-Xcc --system-header-prefix=StoreKitTest/` (local strict build: no `SKTestTransaction.h` line; without any exception it is an error); `scripts/ci-warnings.sh` | #188 |

Decision: F4's revocation answer is a `422`, which `PlusDelivery` keeps (not finishes), as Codex proposed. Known edge: a route-locked delivery that later gets a keeping failure is sent once more on the next flag/config/account change; confirmed deliveries never are.
