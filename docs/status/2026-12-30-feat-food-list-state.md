# Food lists and App Attest test synchronization

PR #354

## Done

- Integrated main through `47bc6746`, including the diary actions, sync lifecycle and treadmill changes. On the combined app code, 569 selected simulator tests and 10 UI tests passed. The separate GPS background test was skipped.
- Two CI attempts failed at the end of the expired-token test. The test clock could expire before the mock server had parked its response. Reproduced the timeout locally. Wait for one parked reply before releasing it, retaining the existing timeout, token and completion checks. No change to production authentication.
- Each of the four App Attest refresh tests passed 100 repetitions on the iPhone 18 Pro simulator after the test fix.

## Open

- Verify CI on the integrated revision and the food picker on the new internal build.

## Blocked on Apple, Supabase or the owner

- Live account food lists still require the platform contract and rollout.
