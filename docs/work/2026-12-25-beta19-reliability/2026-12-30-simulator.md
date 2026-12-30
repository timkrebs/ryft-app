# Free beta regression checks · 30 December 2026

Tested app commit `67527d6f` on main with Xcode 27.2 and synthetic data. Internal TestFlight 1.1.0 (`20261229.075641`, `a61536b4`) predates all five fixes. Its [device matrix](../2026-12-29-testflight-gps-acceptance/Abnahme.csv) still has 11 partial, 13 open and 4 blocked cases. No device case was closed by a simulator run.

## What changed since that build

| PR and test notes | Regression covered |
| --- | --- |
| [#347 · Sleep](../../status/2026-12-29-fix-manual-sleep-erasure.md) | A manually deleted night stays hidden while offline. A stale editor cannot undo the deletion or replace a newer entry. |
| [#358 · Garmin](../../status/2026-12-29-fix-garmin-receipt-times.md) | Each delivery type shows its receipt time during processing, on hold and on failure. A previous successful processing time remains separate. |
| [#359 · Sync](../../status/2026-12-30-fix-retry-account-scope.md) | Completing a retry cannot dismiss another request's notice or leave an old account's notice visible. |
| [#360 · Recovery](../../status/2026-12-30-fix-recovery-driver-evidence.md) | Comparisons require usable readings and compatible ranges. HRV comparisons preserve the measurement method. |
| [#361 · Tracker access](../../status/2026-12-30-fix-connection-authorization-scope.md) | A withdrawn grant cannot authorize a later start, callback or retry. A replacement status read can finish even if the cancelled read returns late. |

## Results on the combined commit

| Simulator | Unit suites | Passed | Optional captures skipped | UI passed | Failures |
| --- | ---: | ---: | ---: | ---: | ---: |
| iPhone 18 Pro, iOS 27.2 · integration | 186 | 1,943 | 2 | 10 | 0 |
| iPhone 17e, iOS 27.3 · integration | 186 | 1,943 | 2 | 10 | 0 |
| iPhone 17e, iOS 27.3 · training and navigation | 46 | 672 | 1 | 10 | 0 |

The totals count executions, including repeats across simulators. Swift Testing included optional captures in the reported totals. Removing those skips leaves 4,558 passing executions in the Unit plan and 30 passing UI executions. The first two runs skipped `capturesFindingTwoCheckIn` and `capturesLiveProfileD1`. The training run skipped `capturePickerStates`.

The Ryft scheme ran selected tests in the Unit and Full plans. The two larger runs used the same selection. It exercised account switches, consent withdrawal, offline reads, retries, day changes, sync backlogs, tracker status, sleep, recovery and local persistence failures. UI checks covered provider selection and fallback, simulated disconnect, the no-device flow in English and German, profile search, sleep and HRV navigation, and restoration of workout edits and reminder settings after relaunch.

The training selection covered permissions, import and resume, history, local edits, accessibility and sync. UI checks included German AX5 text, a workout relaunch, morning check-in, daily and weekly load, linked detail returns, chart taps, scrubbing, vertical scrolling and the breathing exercise.

## Next signed candidate

1. Repeat account switching, withdrawal and offline relaunch with two approved test accounts. Check that unsent work is explained before logout and that delayed responses cannot restore the first account's data.
2. With the existing Garmin pilot connection, compare the evening watch sync and the next morning's sleep and HRV separately. Record whether each receipt advanced, whether processing succeeded, and whether the correct wake date has a daily result. A status refresh only reads the platform report. A 14-hour-old receipt alone cannot establish a delivery failure or identify the measurement night.
3. Use the [device checklist](Geraetecheck.csv) for real HealthKit delivery across midnight, outdoor GPS with the screen locked, camera, sign-in, push and the minimum supported iOS version. Keep the [platform handoff](../2026-12-29-platform-pilot-handoff/README.md) open for pilot protection, policy coverage and durable writes. Verify free companion and collection access against confirmed grants.
