# Package R review log

## Round 1 (code-reviewer on the data path, lead on the views), 2026-12-16

| # | Severity | Where | Finding | Fix |
|---|---|---|---|---|
| 1 | blocking | `Repository.swift` `noteUserChange(at: change.startedAt)` | An overlapping `GET /v1/me` asked after the PATCH began but served before it commits is accepted after the PATCH answer and reverts `goal_detail`/`focus_metrics`. | Use `noteUserChange()` (answer time) like every other change. |
| 2 | should fix | `Repository.swift` early `.dropped` when `lastFetchedUserAt >= change.startedAt` | Same flaw in the other order: the PATCH answer is dropped silently, nothing re-reads; onboarding marks the goal saved. | Remove the rule; let `began`/`fetched` and the field merge decide, or fall through to `refreshUser(mode: .changed(since:))`. |
| 3 | should fix | `Repository.store` | `guard isCurrent(change)` moved above `loseBodyFields()` regresses #170 (a previous account's legacy answer no longer clears the server word). | Restore the original order. |
| 4 | nit → fix | `DirectionLiveProfileSettings`, `ProfileAccountSettings.goal` | With K1 the Profile radio ignores the draft while saving/after a failure. | Read the draft's `goalDetail` first. |
| 5 | nit | `AppState` | `servesGoalDetail` from a cached user of a previous launch; a rolled-back server answers 400 once. | Accepted (harmless, no data change); noted. |
| 6 | nit | `Models.swift` `try?` on `drivers` | One malformed element drops the whole array → older-server fallback. | Accepted (safe fallback). |
| 7 | nit | `followDirectionImport` | Offline polls every 10 s while visible. | Accepted. |
| L1 | should fix (lead) | `DirectionLiveMeasurements.pages` `focusDay` | A page built from `DailyScore.empty` only because a focus reading exists changes Today's empty/loading states (flag-on parity of states). | Remove `focusDay`; focus shows only on a day page that exists. |
| L3 | blocking (lead, shots) | `DirectionDetailMetric.respiration` | "Stable" never drawn: the tile shows state text only via `delta`; the test checked `.state`. | Fixed: the word goes into `delta`; the test checks the visible text. |
| S1 | should fix (privacy) | `OnboardingCoordinator.answerDirectionGoal` | `patchUser`'s `false` ignored → step marked answered though nothing was stored. | Fixed: not stored → not answered. |
| S2 | nit (privacy) | `followDirectionImport` | No backoff on repeated 5xx while Connected is open. | Accepted, bounded to the page; noted in status. |
| S3 | nit (privacy) | `DailyScore.drivers` in the day cache | Same kind of value as `hrv_ms`/`rhr`/`resp_rate`, not a D336-stripped field. | No change. |

Status after round 1: items 1–4, L1, L2 fixed by Codex (follow-up 1); L3 and S1 fixed by the lead; gate green.

| L2 | should fix (lead) | `DirectionUsualRangeRuler` | Literal sizes (6, 18, 4, 130, 20, 0.32) instead of metrics tokens. | Move to `DirectionInstrumentMetrics`/`DirectionDetailMetrics`, values from frame 133:841's read. |

## PR review (Codex, adversarial, classes 2, 3, 6, 7, 10), 2026-12-16, on the merge with round 4

No blocker. The owner passed both device bundles; every item below changes what the iPhone shows (except C5) and needs
a device round, so the lead files them as one follow-up ticket instead of a fix round in this PR (stop rule).

| # | Class | Severity | Where | Finding |
|---|---|---|---|---|
| C1 | 2 | should fix | `Repository.swift:1023` | A late goal PATCH answer is applied after a newer `GET /v1/me` (another phone saved a goal in between). |
| C2 | 2 | should fix | `OnboardingCoordinator.swift:961` | A recheck's older status can put Connected back to "so far" after the poll saw `complete`; the next poll heals it. |
| C3 | 2 | should fix | `DirectionLiveMeasurements.swift:88` | Cached detail drivers win over a newer list score after rescoring (mixed versions on Recovery). |
| C4 | 2, 6 | should fix | `OnboardingCoordinator.swift:203` | A GET with a saved goal (other phone) removes the Goal step after this phone's PATCH failed, with its retry. |
| C5 | 3 | should fix | `OnboardingCoordinator.swift:267` | A poll queued in the read scheduler can still send after Continue or while sign-out runs (no data shown). |
| C6 | 6 | should fix | `OnboardingCoordinator.swift:267` | Poll errors are swallowed: a permanent 403/404 keeps "Still importing" while the page is open; no 5xx limit (S2). |
| C7 | 7 | should fix | `DirectionRecoveryDetail.swift:30` | The respiration tile is hidden when the rate is missing; before R it showed a dash with a missing value. |
| C8 | 10 | should fix | Connected lead (Figma copy) | "Here is what RYFT found on your iPhone." for account-wide counts: on a replacement phone the old phone's imports read as found here. |
| C9 | 10 | nit | `DirectionDetailFormat.swift:11`, `DirectionHealthData.swift:72` | Formatting follows the screen locale, string lookup the bundle; differs only when the two differ. |

Tests in place: `goalPatchWinsOverAnOverlappingOldReadInEitherResponseOrder` (2), `aLateGoalAnswerNeverReplacesTheNextAccountsGoalOrFocus`
(3), `goalDetailDraftRemainsSelectedDuringSaveAndAfterFailure` (6), `flagOffTodayAndRecoveryGuideIgnoreDrivers` and
`connectedCountsAreLocalisedAndOnlyPartialCountsSaySoFar` (7, 10), `focusRowSpeaksTheReadingAndOpensItsHealthMetric` (10, 44 pt).
