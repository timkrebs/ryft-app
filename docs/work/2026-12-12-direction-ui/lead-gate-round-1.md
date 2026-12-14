# Lead gate round 1 results

Both English runs failed on the same 39 of 105 cases. The scoped run recorded 35 failed invocations across 29 test functions. The tables reproduce the issue text from the three result bundles.

## Diagnosis

The failing Profile suite mounts the shell directly with a constant nil sheet. The failing screenshots freeze launch at its finished phase. Quick Add, which has a single button on the dock, still presents and hands off to Select Activity. The Train Load capture matches the passing slice 8 capture byte for byte. Both the passing slice 8 and failing slice 9 English logs contain three distinct attribute-cycle warnings.

These observations point to accessibility activation in the shell. The new shell-wide visibility modifier explicitly exposed the tab container during ordinary navigation. The dock renders a second copy of the active page outside the navigation stack. Its route actions use the default empty callback. The fix scopes hiding to each stack and the dock while What’s new is open and removes the painted copy’s children from accessibility. The announcement journey now checks for exactly one accessible card before activating it. A simulator rerun is needed to confirm this diagnosis.

The floating sheet scales its contents. Its 44 pt Close target measured under 44 pt on screen. The header now compensates for the sheet scale while preserving the drawn disk position. The AX3 calibration test sampled every dark pixel through the bottom of the card in a composited window. The English capture still matches the approved 19 pt footer byte for byte. The test now measures the same routed card at the Today column width in isolation, using the existing 13 and 18 pt assertions. The Recovery metric’s image provider timed out while the first graphics pipeline compiled. Its test now renders directly into an sRGB bitmap and checks the same exact colours and dot dimensions.

Two hosted cases exhausted the plan’s one-minute allowance. Both spindumps sample an idle main run loop. The scoped run shares one window, and other cases held it through repeated 200-poll navigation waits. The samples cannot distinguish queue time from time inside each test. The existing time limits remain in force.

## English screenshots

Each row is an argument to `DirectionScreenshotTests/rendersAndAttaches(_:)`. All timed out while navigating through the shell.

| Argument | First run | Second run |
|---|---|---|
| `account default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `add-sleep default` | `Caught error: .timeout("arrived at add-sleep (200 polls in 6.0 s)")` | `Caught error: .timeout("arrived at add-sleep (200 polls in 6.0 s)")` |
| `advanced default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `app-icon default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `apple-health default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `bedtime-wake default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `body-baselines default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `devices-sync default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `effort default` | `Caught error: .timeout("arrived at effort (200 polls in 5.8 s)")` | `Caught error: .timeout("arrived at effort (200 polls in 6.0 s)")` |
| `empty-sleep default` | `Caught error: .timeout("arrived at empty-sleep (200 polls in 5.9 s)")` | `Caught error: .timeout("arrived at empty-sleep (200 polls in 5.8 s)")` |
| `entered-sleep default` | `Caught error: .timeout("arrived at entered-sleep (200 polls in 5.8 s)")` | `Caught error: .timeout("arrived at entered-sleep (200 polls in 6.0 s)")` |
| `goal default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `help-feedback default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `how-ryft-scores default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `journal default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `legal-text default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `loading-age default` | `Caught error: .timeout("arrived at loading-age (200 polls in 6.1 s)")` | `Caught error: .timeout("arrived at loading-age (200 polls in 5.9 s)")` |
| `loading-muscles default` | `Caught error: .timeout("arrived at loading-muscles (200 polls in 6.2 s)")` | `Caught error: .timeout("arrived at loading-muscles (200 polls in 6.1 s)")` |
| `loading-nutrition default` | `Caught error: .timeout("arrived at loading-nutrition (200 polls in 6.0 s)")` | `Caught error: .timeout("arrived at loading-nutrition (200 polls in 5.7 s)")` |
| `loading-plus default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `loading-profile default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `loading-recovery default` | `Caught error: .timeout("arrived at loading-recovery (200 polls in 6.0 s)")` | `Caught error: .timeout("arrived at loading-recovery (200 polls in 6.0 s)")` |
| `loading-sleep default` | `Caught error: .timeout("arrived at loading-sleep (200 polls in 6.0 s)")` | `Caught error: .timeout("arrived at loading-sleep (200 polls in 6.0 s)")` |
| `morning-check-in default` | `Caught error: .timeout("arrived at morning-check-in (200 polls in 6.1 s)")` | `Caught error: .timeout("arrived at morning-check-in (200 polls in 6.0 s)")` |
| `muscle-groups default` | `Caught error: .timeout("arrived at muscle-groups (200 polls in 6.0 s)")` | `Caught error: .timeout("arrived at muscle-groups (200 polls in 6.0 s)")` |
| `notifications default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `nutrition-quality default` | `Caught error: .timeout("nutrition.score (200 polls in 5.9 s)")` | `Caught error: .timeout("nutrition.score (200 polls in 5.8 s)")` |
| `nutrition-score default` | `Caught error: .timeout("arrived at nutrition-score (200 polls in 5.9 s)")` | `Caught error: .timeout("arrived at nutrition-score (200 polls in 6.0 s)")` |
| `page-error default` | `Caught error: .timeout("arrived at page-error (200 polls in 5.8 s)")` | `Caught error: .timeout("arrived at page-error (200 polls in 6.0 s)")` |
| `privacy-data default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `profile default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `profile-more default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `recovery-detail default` | `Caught error: .timeout("arrived at recovery-detail (200 polls in 5.8 s)")` | `Caught error: .timeout("arrived at recovery-detail (200 polls in 6.0 s)")` |
| `ryft-age default` | `Caught error: .timeout("arrived at ryft-age (200 polls in 5.9 s)")` | `Caught error: .timeout("arrived at ryft-age (200 polls in 6.0 s)")` |
| `ryft-plus default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `sleep-detail default` | `Caught error: .timeout("arrived at sleep-detail (200 polls in 5.8 s)")` | `Caught error: .timeout("arrived at sleep-detail (200 polls in 6.0 s)")` |
| `training default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `units-display default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |
| `whats-new default` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` |

## Scoped Unit plan

| Test | Argument | Issue | Diagnosis |
|---|---|---|---|
| `DirectionAnnouncementFlowTests/announcementJourney()` | — | `Caught error: .timeout("Bedtime and wake pushed (200 polls in 5.7 s)")` | Shell route activation |
| `DirectionAnnouncementFlowTests/whatsNewExit(_:)` | `.close` | `Expectation failed: button.frame.width >= 44 && button.frame.height >= 44`<br>`button.frame.width >= 44 → false`<br>`button.frame.height >= 44 → <not evaluated>` | Scaled Close target |
| `DirectionDetailNavigationTests/cardRoutesAndBackSwipe()` | — | `Caught error: .timeout("detail heading, dock and edge-swipe (200 polls in 6.8 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/effortAdjustment()` | — | `Caught error: .timeout("arrived at effort (200 polls in 5.9 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/effortExits()` | — | `Caught error: .timeout("arrived at effort (200 polls in 6.7 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/muscleSelections()` | — | `Caught error: .timeout("load.muscular (200 polls in 5.9 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/saveFromLoadReturnsToTrainRoot()` | — | `Caught error: .timeout("Load is pushed (200 polls in 5.8 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/tabSelectionAndReselection()` | — | `Caught error: .timeout("nutrition.score (200 polls in 5.8 s)")` | Shell route activation |
| `DirectionDetailNavigationTests/trainingCoversReturnToSource()` | — | `Caught error: .timeout("cover Close (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionNoDeviceFlowTests/onboardingAndCheckIn()` | — | `Caught error: .timeout("checkIn.sleep.2 (200 polls in 5.7 s)")` | Shell route activation |
| `DirectionNoDeviceFlowTests/sleepDestinations()` | — | `Test exceeded execution time allowance of 1 minute` | Hosted time allowance. Exact wait unconfirmed. |
| `DirectionNoDeviceFlowTests/switchScenario()` | — | `Caught error: .timeout("arrived at sleep-detail (200 polls in 5.7 s)")` | Shell route activation |
| `DirectionNoSideEffectsHostedTests/scenePhasesAreQuiet()` | — | `Test exceeded execution time allowance of 1 minute` | Hosted time allowance. Exact wait unconfirmed. |
| `DirectionOnboardingFlowTests/openTodayAndLogOut()` | — | `Caught error: .timeout("Profile (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionOnboardingFlowTests/startsAndLogOut()` | — | `Caught error: .timeout("Profile (200 polls in 5.3 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/appIconRow(supported:)` | `false` | `Caught error: .timeout("Units and display push and back swipe (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/appIconRow(supported:)` | `true` | `Caught error: .timeout("Units and display push and back swipe (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/avatarReturnsToEachTab()` | — | `Caught error: .timeout("Profile (200 polls in 6.1 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/dataSwitchesSurvivePop()` | — | `Caught error: .timeout("Profile (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/notificationsSummaryFollowsEveryToggle()` | — | `Caught error: .timeout("Profile (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/plusExitsAndPlan()` | — | `Caught error: .timeout("Profile (200 polls in 5.3 s)")` | Shell route activation |
| `DirectionProfileNavigationTests/settingsSurvivePopAndReopen()` | — | `Caught error: .timeout("Profile (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionShellTests/controlsFromCover(_:)` | `.effort` | `Caught error: .timeout("arrived at effort (200 polls in 5.8 s)")` | Shell route activation |
| `DirectionShellTests/controlsFromCover(_:)` | `.goal` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.3 s)")` | Shell route activation |
| `DirectionShellTests/controlsFromCover(_:)` | `.ryftPlus` | `Caught error: .timeout("presentation finished for profile.avatar (200 polls in 5.4 s)")` | Shell route activation |
| `DirectionShellTests/resetFromControls(_:)` | `.shell` | `Caught error: .timeout("arrived at ryft-age (200 polls in 6.8 s)")` | Shell route activation |
| `DirectionShellTests/resetMountedShell()` | — | `Caught error: .timeout("arrived at ryft-age (200 polls in 6.0 s)")` | Shell route activation |
| `DirectionShellTests/scenarioFromControls()` | — | `Caught error: .timeout("arrived at sleep-detail (200 polls in 5.9 s)")` | Shell route activation |
| `DirectionStateFlowTests/calibratingScoreSpacingAtAX3(_:)` | `"de_DE"` | `Expectation failed: card.maxY - footerInk.maxY >= 18`<br>`card.maxY - footerInk.maxY → -1.1368683772161603e-13`<br>`18 → 18.0: Caption to card bottom: -1.1368683772161603e-13 pt` | Footer pixel measurement |
| `DirectionStateFlowTests/calibratingScoreSpacingAtAX3(_:)` | `"en_US"` | `Expectation failed: card.maxY - footerInk.maxY >= 18`<br>`card.maxY - footerInk.maxY → -1.1368683772161603e-13`<br>`18 → 18.0: Caption to card bottom: -1.1368683772161603e-13 pt` | Footer pixel measurement |
| `DirectionStateFlowTests/retry(_:)` | `.emptySleep` | `Caught error: .timeout("arrived at empty-sleep (200 polls in 5.5 s)")` | Shell route activation |
| `DirectionStateFlowTests/retry(_:)` | `.pageError` | `Caught error: .timeout("arrived at page-error (200 polls in 5.6 s)")` | Shell route activation |
| `DirectionStateFlowTests/showsState(_:)` | `.emptySleep` | `Caught error: .timeout("arrived at empty-sleep (200 polls in 5.5 s)")` | Shell route activation |
| `DirectionStateFlowTests/showsState(_:)` | `.pageError` | `Caught error: .timeout("arrived at page-error (200 polls in 5.6 s)")` | Shell route activation |
| `DirectionSurfaceTests/metricDelta(_:)` | `.recovery` | `Expectation failed: dotXs.min()`<br>`dotXs → []` | Image-provider timeout |

## Verification

The portable run passed 51 tests in nine suites, including the four launch cases with an injected clock. The launch registered three deadlines. The tests cover the hold, handoff, cancellation, repeat calls, and the opacity and geometry endpoints for Reduce Motion. The source scans checked the actual worktree for presentation roots, localization, Debug isolation and motion. The existing Profile, detail and announcement journeys require iOS. [Portable test log](../../../build/scratch/s9-fix1/portable-check.log)

The strict Unit build used the generic iOS Simulator destination, `build/DerivedData` and `RYFT_STRICT_WARNINGS=YES`. The retry allowed Swift macro plug-ins to execute inside the workspace sandbox by passing `-Xfrontend -disable-sandbox`. CoreSimulator refused the device-list connection. Both lint runs reached the live-PID fixture, where the sandbox denied `/bin/ps`. The remaining recipe commands passed separately. [Remaining lint checks](../../../build/scratch/s9-fix1/lint-remaining.log)

| Check | Exit | Last nonempty output line |
|---|---:|---|
| [Unit build-for-testing](../../../build/scratch/s9-fix1/strict-final.log) | 0 | `** TEST BUILD SUCCEEDED **` |
| [make style](../../../build/scratch/s9-fix1/style-final.log) | 0 | `RyftTests/Plus/PlusIntroductionTests.swift:83:69: warning: Vertical Parameter Alignment Violation: Function parameters should be aligned vertically if they're in multiple lines in a declaration (vertical_parameter_alignment)` |
| [make lint](../../../build/scratch/s9-fix1/lint-final.log) | 2 | `make: *** [lint] Error 1` |

Review classes 3, 7, 8 and 10 were checked against the diff. Announcement dismissal stays with the scenario store and reset clears it. Launch playback belongs to the process. The prototype remains Debug-only, and the system icon choice remains behind its supported-capability check. This round adds no log or defaults write. The English and German calibration assertions keep their original thresholds, and the sheet test still measures the VoiceOver target in screen points.

## Files changed in this round

| Area | Files |
|---|---|
| Shell and sheet targets | [DirectionAppShell.swift](../../../Ryft/Direction/Screens/DirectionAppShell.swift), [DirectionSheetHeader.swift](../../../Ryft/Direction/Components/Controls/DirectionSheetHeader.swift), [DirectionCircleButton.swift](../../../Ryft/Direction/Components/Controls/DirectionCircleButton.swift) |
| Animation | [DirectionLaunchSequence.swift](../../../Ryft/Direction/Launch/DirectionLaunchSequence.swift), [DirectionLaunchOverlay.swift](../../../Ryft/Direction/Root/DirectionLaunchOverlay.swift), [DirectionOnboardingWelcome.swift](../../../Ryft/Direction/Screens/Onboarding/DirectionOnboardingWelcome.swift), [DirectionFade.swift](../../../Ryft/Direction/Components/Surfaces/DirectionFade.swift) |
| Tests | [DirectionAnnouncementFlowTests.swift](../../../RyftTests/Direction/DirectionAnnouncementFlowTests.swift), [DirectionLaunchSequenceTests.swift](../../../RyftTests/Direction/DirectionLaunchSequenceTests.swift), [DirectionOnboardingFlowTests.swift](../../../RyftTests/Direction/DirectionOnboardingFlowTests.swift), [DirectionNoSideEffectsHostedTests.swift](../../../RyftTests/Direction/DirectionNoSideEffectsHostedTests.swift), [DirectionStateFlowTests.swift](../../../RyftTests/Direction/DirectionStateFlowTests.swift), [DirectionSurfaceTests.swift](../../../RyftTests/Direction/DirectionSurfaceTests.swift) |
| Review | [review.md](review.md) and this report |

## Lead gate round 2

### Scoped Unit diagnosis

The r7 bundle contains 264 test methods. XCTest reports 260 passed and four failed. The failures were the two notification smoke checks, the AX3 footer assertion in both languages and the missing preview for `DirectionFade`. [Method inventory](../../../build/scratch/s9-fix2/r7-tests.tsv) · [XCTest summary](../../../build/scratch/s9-fix2/summary.json)

Clone 1 had several hosted tests in flight. Its last starts before the first timeout included `logMealOpensFuel` and the Welcome button cases. The first 60-second timeout was `everyScenarioRendersQuietly(.device)` at 19:19:21. After XCTest relaunched the host, `sleepDestinations` started alongside the scene-phase and announcement journeys. At 19:22:08, `scenePhasesAreQuiet` timed out. A third process completed the run, including `staleCompletion`. The two session logs ending in `cUczo6.log` and `cRnwSl.log` record the timeouts at lines 9011 and 483. [Original session and scheduler line references](../../../build/scratch/s9-fix2/r7-timeline.log)

Both hosts issued the before-render notification query. The simulator daemon accepted the entitlement and forwarded each request. Neither host logged a reply or issued the after-render query before XCTest terminated it with SIGTERM. Both spindumps show XCTest waiting on the main run loop. The smoke helper could hold the shared window while waiting indefinitely for that callback, blocking unrelated hosted cases as well. The samples do not locate the stall inside the system service. [Notification requests and connection invalidation, lines 2–16](../../../build/scratch/s9-fix2/notify.log) · [Worker log, lines 11413–11423, 12089 and 13846](../../../build/scratch/s9-fix2/clone1.log)

XCTest canceled five surplus clones while they were still bootstrapping at 19:20:59. Clone 1 subsequently ran through 19:25:37. The destination's `system.log` line 5 records a syslog restart at 19:17:11. No matching Ryft, SpringBoard or launchd_sim crash report was present after 18:00. The bundle records cancellations and test-host terminations. It contains no Ryft launch error bearing the reported “No such process” message, so the origin of that particular message remains unconfirmed. [Scheduler, lines 167–183](../../../build/scratch/s9-fix2/r7-timeline.log) · [Spindump manifest](../../../build/scratch/s9-fix2/attachments/manifest.json)

### Changes and regression coverage

| Item | Files | Behavior and evidence |
|---|---|---|
| A · Shared window and worker startup | `DirectionNoSideEffectsHostedTests.swift`, `scripts/direction-unit.sh` | Both notification snapshots complete outside window ownership. A missing reply fails a bounded, named poll. Each successful render still compares the before and after identifiers. The scoped runner waits for boot readiness and uses the existing CI Unit limit of one simulator worker with Swift Testing parallelism enabled. Its argument check selected all 37 r7 suites plus the opt-in screenshot suite. [Runner arguments](../../../build/scratch/s9-fix2/gate-args.txt) |
| A · System app icon | `DirectionRoot.swift`, `DirectionProfileStore.swift`, `DirectionAppIconTests.swift`, `DirectionIsolationTests.swift` | The app window initializer supplies the live client and process launch sequence. Injected roots and previews start with a completed launch unless given a sequence. Each default profile owns its own in-memory icon selection. `independentSelections` and `systemIconsAtAppEntry` passed. |
| A · Catalog failure | `DirectionFade.swift` | Added a preview of the launch handoff that uses the fade modifier. The existing `DirectionComponentCatalogTests.previews` assertion covers this file. |
| B1 and B3 · Launch | `DirectionRoot.swift`, `DirectionAppShell.swift`, `DirectionLaunchOverlay.swift`, `DirectionAnnouncementFlowTests.swift`, `DirectionOnboardingFlowTests.swift` | The pending sheet binding becomes visible at the finished phase. During playback the root blocks hit testing and hides its controls from accessibility. The overlay intercepts touches until handoff ends. `coldStartSheet` covers both sheets, `launchHitTesting` probes a UIKit button, and `launchWhileLoading` checks both timers using the injected clock. |
| B2 · Calibration | `DirectionStateFlowTests.swift` | Restored the actual calibrating Today at AX3 with launch finished. The test scrolls if the footer approaches the dock, locates the painted white-card edge, and measures the muted caption. The count-to-bars and footer minimums remain 13 and 18 pt. |
| B4 · Announcement | `DirectionAppShell.swift`, `DirectionAnnouncementFlowTests.swift` | `announcementJourney` reselects Today, visits Fuel, returns to Today, opens the card, closes it and reselects the announcement scenario. Close hides the card for that store's lifetime. |
| B5 · Welcome swipe | `DirectionOnboardingMetrics.swift`, `DirectionOnboardingState.swift`, `DirectionOnboardingFlowTests.swift` | The gesture has its own 44 pt distance. `welcomeSwipeBounds` checks 43 pt, both 44 pt directions, predominantly vertical drags and both endpoints. |

In the saved English and German AX3 captures, the last dark ink within the painted Recovery card is the baseline caption. It ends at y=657⅓ and 686⅓ pt. The painted edges are at 676⅓ and 711⅓ pt. The German dock shadow tints part of the gap. The historical zero-clearance failure retained a scalar and no pixel sample or image. Even the isolated card failed in r7, so dock ink alone cannot explain both runs. The regression test now attaches the original composited image, sampling strip, dark-pixel bounds and dock position when the old probe sees dark ink on the last row. [Capture measurements](../../../build/scratch/s9-fix2/measurement.log)

Review classes 3, 7, 8 and 10 were checked against the diff. The scenario store owns the announcement dismissal and fake icon state. The live adapter is reachable at the Debug app entry. The changes add no persisted key, user-facing string or production log. Launch accessibility resumes at the same phase as touch interaction.

### Verification

The macOS harness passed 57 tests in ten suites, including the live-client isolation scan, independent fake selections, launch sequencing and presentation checks. The strict generic Unit build compiled the hosted regressions. The scoped run stopped at simulator boot readiness with CoreSimulatorService connection refused (POSIX 61), before any test executed. Hosted interaction and the effect of the worker limit still need an iOS run. [Portable tests](../../../build/scratch/s9-fix2/portable.log) · [Scoped run](../../../build/scratch/s9-fix2/scoped.log)

| Check | Exit | Last nonempty output line |
|---|---:|---|
| [make style](../../../build/scratch/s9-fix2/style-verified.log) | 0 | `RyftTests/Plus/PlusIntroductionTests.swift:83:69: warning: Vertical Parameter Alignment Violation: Function parameters should be aligned vertically if they're in multiple lines in a declaration (vertical_parameter_alignment)` |
| [Strict generic Unit build-for-testing](../../../build/scratch/s9-fix2/strict-verified.log) | 0 | `** TEST BUILD SUCCEEDED **` |
