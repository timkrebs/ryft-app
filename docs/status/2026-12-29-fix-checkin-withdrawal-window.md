# Morning check-in across consent changes

Branch `fix/checkin-withdrawal-window` from `a61536b4`

## Done

- P0 account and consent. The initial simulator test recorded six failed assertions. A suspended check-in could reach the mock server after withdrawal and a new agreement, both during an interactive save and when replaying offline work. A legacy draft left on disk after recording the withdrawal could also be replayed.
- Bound saves and retries to the original withdrawal revision and to the lifetime of the draft queue. A late comparison cannot reinsert a discarded answer. The dispatch check verifies the queued entry and its grant. Legacy drafts can resume only on the original grant. Account history and deletion remain independent of consent as required by the platform contract (`docs/API.md` blob `e0adee68`, recovery check-ins).
- Regression paths cover the onboarding withdrawal and agreement flow at comparison and dispatch, a new explicit save, a separate consent refusal, an interrupted withdrawal and legacy recovery with and without a withdrawal. Synthetic accounts and answers only.
- Two capture tests initially tapped Skip instead of the second rating. A simulator screenshot showed the discard confirmation. The test now scrolls outside the sleep dial and verifies all three selections above the fixed actions before saving. Compared German and English captures with Direction 139:1318 and 139:1468. The live layout includes the editable sleep dial and Today panorama. The fixture shows a different estimated recovery and omits the sample range. No view changes. Xcode Canvas was not exercised.

- Final Xcode 27.2 run on iOS 27.3 Simulator passed 1,034 tests in 99 suites and three UI tests, with no build warnings. Core Data I/O diagnostics came from the two intentional failed-merge cases in `duplicateRowsSurviveFailedMergeAndKeepNewestAnswers`. `make lint` passed including 173 exercises.

## Open

- The signed candidate 20261229.062118 predates this change. Repeat offline relaunch, withdrawal and a fresh save on authorized hardware after a future distribution. A request already delivered to the service cannot be recalled here. The existing conditional-write request RC1 remains open.

## Blocked on Apple, Supabase or the owner

- Physical device and real account checks remain with the owner. No platform, entitlement, signing or production changes.
