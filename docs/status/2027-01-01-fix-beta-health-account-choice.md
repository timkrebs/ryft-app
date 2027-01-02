# Apple Health on an installation with an earlier system request

Branch `fix/beta-health-account-choice` from `44d03d79`

## Done

- A previous iOS request no longer skips the new account's Direction choice. An interrupted explicit request can still resume. The bilingual explanation allows for an iOS sheet that does not reappear.
- Pause HealthKit uploads, backfill, full resync and local weight prefill until the choice is complete. A deferred connection stays paused. A late reply cannot reconnect a different session.
- The regression cases reproduced the skipped choice, early read and late reconnect with synthetic data before the fixes. No production data was inspected.
- Full plan filtered to 46 related suites on iPhone 17 simulator, iOS 27.3. 650 passed, four unrelated optional capture tests skipped, zero failures or compiler warnings in our code. Lint and SwiftFormat passed. SwiftLint findings on untouched lines only.
- Compared English and large German Apple Health captures to Direction 132:1088. The local choice can be deferred. The explanatory text wraps and the page scrolls to the actions at accessibility sizes.

### 2 January follow-up on PR #409

- Reproduced a deferred account showing Connected and incoming HealthKit streams from historical sources. Profile now shows Paused and preserves source history. The explicit connection checks the account and consent again after iOS answers. A failed request can be retried.
- Rechecked the wider profile and sync selection on the iPhone 17 simulator, iOS 27.3. 791 passed across 57 suites, six optional captures skipped. No failures or compiler warnings in app code. Lint and SwiftFormat passed. SwiftLint had no findings on changed lines.
- Compared the Apple Health profile page to Direction frame 138:1576 with synthetic sources, English and German, including large German text. The new card appears only for a pending choice with access to connect. The existing Health settings link and the separate write control remain accessible by scrolling.

## Open

- Verify install, upgrade, account switch, defer, reconnect and denied or partial access on a dedicated iPhone with controlled test data. HealthKit does not disclose read grants. The onboarding redesign is a separate proposal.

## Blocked on Apple, Supabase or the owner

- Owner review and a signed build for the device check. No HealthKit device result or public rollout claimed.
