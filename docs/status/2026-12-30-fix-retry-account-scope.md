# Keep sync retry messages with their request and account

Branch `fix/retry-account-scope` from `ab78a395`

## Done

- P0 account isolation and P1 sync feedback. Reproduced three failures in the original transport. Two simultaneous HTTP 503 waits overwrote each other, even across sign-out. Ending the earlier request cleared the newer notice. A recovery save stopped after consent withdrawal left a retry notice despite making no second attempt.
- Associate each notice with its wait and the request's account epoch. Show the most recent active wait, restore an earlier one if still pending and remove all notices on sign-out. Recheck recovery and profile permissions after the shared launch controls. Retry limits, delays, tokens, sync anchors and payloads are unchanged.
- Checked the API changelog, errors and recovery section at `e0adee68`. A generic HTTP 503 wait is independent of the Garmin delivery history or a measurement date. This fix does not establish why a particular receipt is old.
- Xcode 27.2, iOS 27.3 Simulator. 725 tests passed across 65 suites with coverage and two optional captures were skipped. Includes both completion orders, account changes, cancellation, a rejected stale wait, withdrawal before retry, launch controls and Garmin status. The persistence failure test deliberately refuses deletes. Lint and the 173-exercise check passed. No compiler warnings.

- Five UI tests passed on the same simulator with local fixtures. Provider management and disconnect, the English and German no-device flows, HRV navigation and German settings search with return. No view or layout changes.

## Open

- Repeat the network interruption and account change on a signed candidate. Keep physical checks separate from the simulated HTTP responses. The internal build `20261229.075641` predates the fix.

## Blocked on Apple, Supabase or the owner

- Real-device acceptance needs two approved test accounts. No production request, personal device check, new distribution or platform change.
