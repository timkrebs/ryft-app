# Journal edits across a reconnect

Branch `fix/journal-reconnect-draft` from `e2416379`

## Done

- Reproduced a full-day replacement after opening cached answers offline, reconnecting before Save and confirming after another device had saved. Restored drafts and an editor that missed the network interruption were affected too. Identical answers were sent again. The initial simulator run recorded 13 failed assertions in two parameterized tests.
- Bind the displayed answers to the connection on which they were opened. On reconnect or draft restoration, explicit Save queues the displayed revision for the existing account-bound comparison. A newer remote version stays intact for review. A matching answer needs no write. Unconfirmed drafts never enter replay. The existing uninterrupted online save and consent checks remain in place.

- Xcode 27.2 on the iOS 27.3 Simulator passed 780 tests across 84 suites, including the seven new reconnect scenarios and a timeout followed by a competing save. Both German and English Direction journal UI tests passed. No warnings in the final build log. `make lint` passed, including 173 exercises. Compared captures with Direction 178:1985 and 178:2064. The test catalog has more rows to scroll above the fixed Save button and fewer impact cards. No view changes. Xcode Canvas was not exercised.

## Open

- A concurrent change between the comparison GET and the replacement PUT still requires an atomic server check. Requested in `docs/API_REQUESTS.md`. The journal contract in platform API.md at blob `e0adee68` has no such precondition. No wire changes.
- Confirm with a signed candidate on two authorized devices, including an offline restart and an interrupted comparison. No personal device, production data or signing changes.

## Blocked on Apple, Supabase or the owner

- Device acceptance remains with the owner. The earlier internal TestFlight upload predates this fix.
