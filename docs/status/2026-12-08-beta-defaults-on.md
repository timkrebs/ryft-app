## 2026-12-08 · Public beta defaults and audit follow-up

PR #216 (`beta/defaults-on`).

- Done. Compiled flags default on except the Nutrition pilot, meal photo recognition, Plus and push. The app still honors explicit remote values.
  RYFT Age shows a collecting state when progress is unavailable. Today and Fitness use the served strain target, with
  the same day's brief taking priority when it is at least as recent as the score. The check-in dial uses the locale's short time (24-hour under German); the
  coach brief's clock already did, and a `de_DE`/`en_US` test now pins both.
- Done. Sentry recognizes both the current privacy version and the 2026-12-17 draft. Re-consent preserves each account's
  crash-report choice. A confirmed grant change restarts the SDK with a fresh queue for opted-in accounts.
- Done. A missing Nutrition diary route shows the account-unavailable message and disables logging from the diary until
  a successful read.
- Done in PR #216 round 1. Age consent refusals stay within Age and trigger an account recheck. Held readings use the
  committed week's dates. Glucose requires an explicit pilot capability and a current grant for each batch.
  Hydration preserves queued drinks when the service is unavailable and continues eligible erasures. Fitness reads
  the target from its newest day score when it has no brief for that day.
- Done in PR #216 round 2. Glucose needs a consent read accepted after the batch check began (a superseded read is
  retried once, then the batch stops). A failed Hydration feed probe still lets erasures out. Demo mode shows a scored
  wearable night again (the check-in demo is `-RyftDemoWithoutWearable YES`), and UI tests follow the v2 structure.
- Done. Synced with `main` after #217: the demo API keeps #216's `recoveryDemo` and #217's recognition memory. The
  glucose guard keeps its own accepted-read check; it can move onto #217's account-bound read-back later.
- Residual (head architect). One missing Hydration write route stalls the healthy write routes; every route ships
  together, so a partial rollout is not a beta case.
- Open. The live Activities client still holds manual entries locally. Production route availability and any duplicate
  workouts from connected trackers need a platform check.
- Verified in the simulator only (iOS 27.2, one worker): the build has no warnings in our code, and round 1's suites pass
  (152 tests in 8 suites). Before the beta: the server's flags at 100 %,
  privacy version 2026-12-17 published, and the device-only NFC, notification, HealthKit and StoreKit paths.
