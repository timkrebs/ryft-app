# RFT-192 reviews (round 1, 2026-12-03)

PR 1 = `feat/first-run-beta` (gaps 1, 2, 3, 8). PR 2 = `feat/first-run-beta-2` (gaps 4, 6, 7), stacked on PR 1.

## Lead pass on the Codex draft (before the reviews)
| # | PR | Finding | Status |
|---|---|---|---|
| L1 | 1 | `setupTrackers` narrowed from "not Apple built-in" to `vendorApp` only: trackers with another integration lost their setup screen | reverted to `TrackerSelectionStore.needsSetup` |
| L2 | 1 | `showsHealthHint` began to require a finished Apple Health sync, hiding "No Health data yet" where it showed before | restored; only the declined case added |
| L3 | 2 | The first-run grant stopped sending `feature_used.notifications_allowed` (a published, named event that the old import-card Allow sent) | kept sending it; the step result is tracked besides |
| L4 | 2 | `finishAboutYou` returned early when already done, skipping the saved-state reset | only the tracking is conditional |
| L5 | 1, 2 | Two tests didn't compile (removed API, a throwing `contains(where:)` in `#expect`); the count test computed its own expectation | fixed; a coordinator-driven count test for Apple Watch, Garmin and no device × invite gate on/off |

## code-reviewer
| # | Severity | PR | Finding | Status |
|---|---|---|---|---|
| C1 | should-fix | 1 | A declined install still ran Apple Health syncs through pull-to-refresh, reconnect and background tasks (no sheet, but "access needed" and failing BG tasks) | fixed (0f033c75): one check in `SyncService.run()`; `DeclinedHealthSyncTests` |
| C2 | should-fix | 1 | The declined card said "nothing to score", untrue with a direct connection; the foreground status read was skipped | fixed (0f033c75): wording, `enterForeground(eligible: healthIntroDone)` again |
| C3 | should-fix | 2 | Step results also fired for gates shown later as sheets | fixed: `trackFirstRunResult` (first run only, never demo) |
| C4 | nit | 1 | A body-details consent added after the plan was taken has no "Step N of M" | open, accepted: rare (sex/weight after consent), shows no wrong number |
| C5 | nit | 1 | `FirstRunHealthTests` didn't fail when the wiring was removed | fixed (0f033c75): drives a real sync |
| C6 | nit | 1 | "You can change them later…" lost its referent | fixed (0f033c75): "You can change what RYFT reads later…" |
| C7 | nit | 2 | Tracker setup's lead appears after an async status read (one layout change) | open, accepted |
| C8 | nit | 2 | No test proves `onboarding_step_result` is tracked (the gate drops it before any sink) | open: needs a seam on `namingPolicyVersions`; follow-up |

## security-privacy-reviewer
| # | Severity | PR | Finding | Status |
|---|---|---|---|---|
| S1 | should-fix | 1 | Same root as C1, plus: a returning install that already granted could tap Not now before `check()` resolves `.asked`, and later syncs would read HealthKit | fixed (0f033c75) by the central check |
| S2 | note | 1 | plan D1 named a non-existent `Settings.reset` | fixed: `clearPerUserState` |
| S3 | should-fix | 2 | `ANALYTICS.md` said a first-run grant uses only the new event | fixed: both fire, documented |
| S4 | note | 2 | `onboarding_step=notifications` without a later `notifications_allowed` hints at a decline | documented for the next §7 revision |
| S5 | note | 2 | `forgetAnswers` runs only when deletion reports success | accepted (booleans and dates; older push keys behave the same) |

## ui-validator (dark; English and German; default and AX3; hosted renders)
| # | Severity | PR | Finding | Status |
|---|---|---|---|---|
| U1 | blocking | 2 | The notification step's lead had no German entry | fixed: catalog entry added |
| U2 | should-fix | 1 | Step caption in `textTertiary` "3.9:1" | not a defect: 3.9:1 is on `surfaceRaised`; on `background` `textTertiary` is 4.5:1 (`Theme.swift`) |
| U3 | should-fix | 1 | German splash "geprüft …": the ellipsis wraps alone at AX3 | fixed (0f033c75): "geprüft…" |
| U4 | nit | – | German hyphenation at AX3, tracker catalog content in English | pre-existing, out of scope |
| U5 | – | 2 | The lock-screen mock's own text (`String(localized:)`) stayed English in the hosted German render | device check in German |

Shots (local, not committed, 76 MB): `build/rft192-shots/` in the worktree.

## Codex adversarial review r1 (2026-12-03)
| # | Severity | PR | Finding | Status |
|---|---|---|---|---|
| X1 | high | 1 | An in-flight sync could read and upload after Not now on Apple Health | fixed: the decline is rechecked after the policy read, before every HealthKit read and right before every send; unsent anchors stay (`DeclinedMidRunSyncTests`) |
| X2 | medium | 1 | Check sync in Garmin setup offered Allow access after Not now | fixed: while declined it reads and asks nothing and points to Today (`garminSetupAfterNotNowNeverReopensAppleHealth`). Profile's Check sync keeps its explicit Allow access |
| X3 | medium | 1+2 | The step count used a snapshot while routing read live flags | fixed: `OnboardingCoordinator.isDue` decides both; shown steps keep their slot; ui.md §1.4 updated (FirstRunPlanTests, NotificationPrimerTests) |
| X4 | medium | 2 | Health intro answers recorded first-run results for returning accounts | fixed: both actions go through `healthIntroAnswered`, which has the first-run guard (`theHealthIntroRecordsAResultOnlyOnTheFirstRun`) |
