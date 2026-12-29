# Journal writes across consent changes

Branch `fix/journal-withdrawal-window` from `02b6bb97`

## Done

- Reproduced three consent races using synthetic requests. Journal saves, habit creation and toggles could reach a stub after a blocked token lookup and a withdrawal followed by a new grant. A delayed ID conflict could start a second POST. An interrupted withdrawal could leave queued edits eligible under the next grant.
- Bound journal owners and offline drafts, answers and habit edits to the account's existing withdrawal revision. A legacy queue can resume at revision zero. The normal withdrawal hook still clears the queue. A leftover copy cannot be replayed after the revision changes. The transport checks the original grant and account before dispatch and retry on the three protected routes. The conflict retry checks again before trying the new ID. Confirmed history remains readable per D464. No new wire fields, changes to DELETE or GET, or platform edits.
- Xcode 27.2, iOS 27.3 Simulator. Before the fix, seven assertions failed in the targeted run. The final run passed 593 tests across 72 suites plus both German and English Direction journal UI tests, including choosing a different day and saving. The URL protocol stub saw no stale writes and admitted a fresh user action. Lint passed with 173 exercises. Reviewed captures against Direction 178:1985 and 178:2064. Same screen structure, localized content and fixture-dependent row counts. No layout changes.

## Open

- Verify offline relaunch, consent changes and a fresh user save on an authorized signed candidate. No actual user requests or identity-provider calls were used. This change cannot recall a request already sent. The platform enforces consent at commit. Xcode Canvas was not exercised.

## Blocked on Apple, Supabase or the owner

- Signed-account and device acceptance remains with the owner. No production or signing changes.
