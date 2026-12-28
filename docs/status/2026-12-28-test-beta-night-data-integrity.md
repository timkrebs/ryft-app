# Beta night checks for offline account and date boundaries

PR #314

## Done

- Added an offline training regression with a disk-backed store and scripted requests. A finish during a lost connection survives expiry. The next account can neither read nor replay the session. The original owner still waits for consent. After a further restart and consent, one PUT and one completion preserve the original end and weight. Another restart sends nothing.
- Added a diary regression for local midnight in Berlin. Yesterday's cached total disappears from Today at midnight, even offline. Opening yesterday explicitly restores its meal and leaves Today empty.
- On the iPhone 17e simulator running iOS 27.3, 456 tests across 34 suites passed, including startup, credentials, consent, account changes, cache, reminder time zones and wake days. Lint with all 173 exercises passed. Style reported pre-existing class-method advisories in URL protocol stubs.

## Open

- Verify offline relaunch, session expiry and the next sync in the signed app. The test clock, account and transport fixtures do not cover actual HealthKit or production authentication.

## Blocked on Apple, Supabase or the owner

- Signed device and test accounts. The previous PR build stopped before tests with 25 GB free on the runner. No runner settings changed.
