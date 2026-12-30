# Keep tracker authorization and status checks current

Branch `fix/connection-authorization-scope` from `0ebb6e0a`

## Done

- P0 accounts and consent. The in-app provider flow could confirm a callback after a withdrawal hold was lifted. With synthetic HTTP 503 replies both start and confirmation could retry after sharing had closed. Reproduced these paths before the change.
- Bind the Direction onboarding and profile flows to the original account, consent record, policy and withdrawal revision. Use the existing API client's before-attempt hook for both writes. A later agreement requires a new user action. Status reads and explicit disconnect remain available independently of consent.
- P1 devices and sync. Reproduced a replacement read being lost while a cancelled request was finishing. Allow a new lifecycle or source update to supersede the old read. Only the current request can publish its reply, hide a provider after a 404 or clear the loading indicator. Manual refresh retains the existing overlap guard.
- Checked the API changelog and Connections at `e0adee68`. A status read cannot trigger Garmin delivery. A missed refresh could leave an older status on screen, but the reported 14-hour difference cannot be attributed to this race without pilot evidence.
- Xcode 27.2 and iOS 27.3 Simulator. 865 tests passed across 71 suites with coverage and two optional captures were skipped. Includes switching away and back while credentials are pending, withdrawal during the browser step, replacement reads and 404s, provider offer and consent checks, disconnect, Garmin delivery states and return paths. Lint and the 173-exercise check passed without compiler warnings.

- Seven simulator UI tests passed using local fixtures. These covered provider sign-in and fallback, explicit disconnect, both languages without a device, HRV navigation and German profile search. No layout or copy changes.

## Open

- On a new signed build, compare an evening watch sync and the following morning's receipt, processing state and daily result. Verify the provider return path and reconnection on a dedicated test account.

## Blocked on Apple, Supabase or the owner

- Production provider behavior requires an authorized pilot. No personal device interaction, account changes, provider requests, production changes or TestFlight upload.
