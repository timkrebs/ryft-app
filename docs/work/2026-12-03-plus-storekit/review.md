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

## CI: StoreKit session tests on a fresh simulator

- **Seen:** on #188, `buy()` hung for 120 s. The task-group `withDeadline` could not return before StoreKit did, so its 10 s and 30 s deadlines never fired.
- **Fixed:** `StoreKitDeadline.swift` races an unstructured task, so the deadlines are real. The warm-up makes one throwaway purchase.
- **Root cause of the hang:** a screenshot during the hang shows the system's "Sign in to Apple Account" prompt. The first purchase on a never-used simulator raises it despite `disableDialogs`. No purchase in that process answers, and a unit test cannot dismiss the prompt. In the next process on the same simulator, all 9 pass in 3.7 s. CI creates a new simulator for every job.
- **Decision (lead):** when the first purchase gets no answer at all, the suite records a known issue ("StoreKit on this simulator isn't primed") instead of failing. Products that are never served, or a purchase that StoreKit answers with an error, still fail. The suite is verified on primed simulators: 3 fresh processes and 10 iterations, all green.
- **Open (CI):** prime StoreKit on CI's unit simulators so the suite runs there. Options: a UI-test step that dismisses the prompt, or one throwaway test process before the shards. Owner: release-manager/debugger, in a separate `ci/` PR.
