# Confirm late scores on the open Today tab

PR #411 · `fix/beta-sync-score-status`

## Done

- Integrated `main` at `eab8f47f` on 2027-01-02. Verified that the merged catalog retains all 4,032 existing entries and adds exactly the six English and German sync status strings. The catalog test still checks the exact keys and counts, including the additions from #409 and #402.
- Reproduced a pending indicator after a foreground silent push interrupted the bounded checks. A successful standalone foreground push for the current account now checks once after the cache interval if the score still needs confirmation. Stop on account change, background or a new run.
- Added a status-only action on the delayed panel. It uses the existing GET /v1/me/sync path and the verified Today reload. Keep the last reading on pending or failure. No second upload, HealthKit read, new API or continuous polling.
- Simulated a delayed score past the last scheduled check. Activated the header and action on the open Today tab and verified the confirmed chip without a restart. Also exercised offline, duplicate taps, ownership, failure and cancellation. The pull announcement test waits for the visited Health page to mount before returning.
- The combined run caught a stale catalog count. The test now requires all six new status keys and the exact totals. Full plan filtered to sixteen suites on iPhone 17 simulator, iOS 27.3. 254 passed, two optional captures skipped. No compiler warnings in our code. Lint and SwiftFormat passed. Compared the Today header and expanded panel to Direction components, with German and English captures including large text.

## Open

- Verify a real delayed score in the foreground on the signed build, then repeat across background and foreground. Check the last confirmed time, a single status-only tap, VoiceOver and the visible Today data. The simulated interruption is one possible explanation for the device report.

## Blocked on Apple, Supabase or the owner

- A signed build and physical device are needed to verify real HealthKit and APNs delivery.
