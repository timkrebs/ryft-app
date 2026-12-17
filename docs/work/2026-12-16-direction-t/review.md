# Package T: review (2026-12-17)

Scoped Codex review of `origin/main...5caba166` against review classes 2, 3, 5, 6, 7, 8 and 10
(`docs/work/ci-quality/review-classes.md`). Codex reported seven blockers; the lead's triage:

| # | Finding | Decision |
|---|---|---|
| 1 | `DirectionLiveDayPresentation.resolve`: a changed briefing sentence during Updating replaced the visible page with a partial read and dropped the night | **Fixed** (the line is gone; `DirectionLiveRefreshTests.aChangedBriefingDuringUpdatingKeepsTheVisibleNight`). A kept page keeps its own Recovery and sentence. |
| 2 | Morning check-in and Add sleep open the unwired placeholder on the live Today | Residual: package C (#252) wires both screens and merges after T (brief: C owns the check-in screens). `recovery.checkin` stays off until the privacy text of 2026-12-17 is in force. |
| 3 | Share sync log sends the install UUID and HealthKit sample times | Residual: decided by the head architect (D9, 2026-12-16); the text is Copy diagnostics' (`SyncDetailsModel.diagnostics`), user-initiated. Security review of the diagnostics text itself is a separate ticket. |
| 4 | `RecoveryCheckinStore`: a delayed status read after a delete can restore an offer | Residual, pre-existing store logic; T adds only the read-only `todayOfferStatus`. For the store's owner (C). |
| 5 | A failed first status read or a pre-04:00 answer leaves no offer until reconnect, day change or relaunch | Residual: the tile still says "No night data" honestly. Add a status reload to Today's pull to refresh in a follow-up. |
| 6 | A fresh `no_night` score next to a cached range night keeps the old sleep duration | Residual: round 4's range-night fallback, unchanged by T. |
| 7 | An account that chose "Just my iPhone" never sees the welcome card | Residual: the brief scoped the card to the device Today; `DirectionWelcomeCard` is reusable for C's no-device Today. |

Also residual: the Strain tile opens Train · Load's placeholder until C lands its live page (D9); `MockPlatformAPI.RecoveryDemo.noNight`
compiles in Release (only a Debug default selects it).
