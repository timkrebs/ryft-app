# RFT-174 · reviews and measurements (2026-12-01)

## Measured
| Run | Pool | What | Build | Unit | UI smoke | Job |
| --- | --- | --- | --- | --- | --- | --- |
| 46727962577 | Avrea | `main` before, PR #170 | 2:42 | 18:18 | 16:11 | 37:54 |
| 46725462850 | Mac | `main` before | 2:34 | 18:46 | 17:12 | 39:56 |
| 46746728340 | Avrea | #174 (b8399e0), one process each | 2:55 | 18:02 | 15:46 | 37:31 |
| 46747067691 | Avrea | #175 probe: `-parallel-testing-worker-count 3` on Unit | 2:41 | 18:01 | 15:52 | 37:21 |

- 46746728340, from its Test times summary: Unit 5,651 test functions, 8,911 case results, 2,727 s of case time in a
  17:58 process; UISmoke 64 tests, 923 s in 15:42.
- The probe: all 9,520 test lines in the log ran on "Clone 1". On Xcode 27.2 (Avrea's 27B5038j), Swift Testing suites
  still don't spread over parallel-testing workers. That's why the shards exist.
- Shard weights (`scripts/ci-shard-weights.json`, 607 suites, from both runs): LPT gives three shards of 925 s each
  (234 / 139 / 234 suites).

## Blocked
- **Avrea: monthly spending limit reached** (check "Avrea runner assignment", from about 21:55 UTC). Every PR job is
  refused at admission and shows as cancelled by `@avrea[bot]`: 46754325200 (#174 at 0196528), 46756339998 and
  46757798653 (#175). No sharded run has executed yet.
- **Mac:** `gh workflow run` isn't on the agent session's allow list, so the manual `-f runner=mac -f plans=pr` runs
  can't be started from here.

## Reviews
### PR 1 (#174)
- release-manager: no blockers. Should: old results removed before any step can fail (now the step "No earlier
  results", right after checkout); docs wording. Fixed in 0196528.
- code-reviewer: no blockers. Should: a suite without an identifier left out of the weights; incomplete bundles
  flagged (`complete`, `skipped`); Expected Failure counted as passed. Fixed in 0196528. Nits not taken: a UI case's
  time includes its failed repetitions (UI isn't weighted); `Arguments`/`Repetition` only as direct children (one
  configuration per plan today).

### PR 2 (#175)
- code-reviewer, blocking, fixed in b6d38b3: the step now `exec`s the script so a cancel or timeout reaches it; on
  cancel it kills only its own PIDs and prints each log's tail; `build/logs` is in the Results artifact. Should, fixed:
  PIDs from the script's own list rather than `jobs -p`; stale `.xctestrun` files removed with the old results.
  Open nits: the merged `Unit.xcresult` is uploaded next to its shards (double size, failures only); a local
  `devices` run recreates "RYFT CI local unit-k" each time.
- test-engineer (split): no hole where a test runs twice or nowhere. No free `@Test` functions; display-named suites
  are keyed by type; extensions and the one nested suite follow their type; `PerformanceTests` excluded twice. Risks
  (sharding changes which suites share a process; random order already does): `APIStatus.shared`
  (`APIClientStatusTests.swift:231`), `UserDefaults.standard` (`AnchorScopeTests.swift:10`,
  `AuthServiceTests.swift:49`). The proof of the split is the case count: shards summed == one process.
- Tests that wait on real time (listed, not fixed, per the brief): `APIClientStatusTests.swift:565` (200 ms),
  `TrainSyncTests.swift:278` and `:367` (100 ms, then assert absence), `JournalNocturneTests.swift:464` (150 ms, the
  same), `StoreResetTests.swift:295` (polls OSLog every 500 ms, up to 10×), `ViewModelTests.swift:2758` (2 ms loop),
  `AuthServiceTests.swift:511` (5 ms loop); env-gated shots: `LiveShellShotsTests.swift:124`,
  `ListSheetsShotsTests.swift:58`, `FocusedSessionShotsTests.swift:193` (0.6–1.5 s).

## Run 46894197133 (2240728, Mac, 2026-12-02): why it failed
- The test step ran 13:49:52–13:53:25 and ended with "Process completed with exit code 1". The step has no log
  lines at all, and none of the steps after it ran or appear, not even the `always()` ones (results, test times,
  simulator cleanup). There are no artifacts and no `::error` annotation from `ci-test.sh`. The runner then took no
  job until 15:13, although #178's jobs were queued from 13:48 and the runner service had been up for four days
  (`ps` etime).
- That's the Mac's data volume filling up during the step (it filled twice that day; 382 old XCTestDevices clones
  were cleared afterwards). The step's six booted devices plus the unit shards' parallel-testing clones came on top
  of the piled-up clones. `ci-test.sh` read its process list with `read <<EOF`, and a here-document needs a
  temporary file, so the script exited 1 under `set -e` without a word, and the runner couldn't write its own log.
  The six devices of that job were left booted.
- Fix (95ccdb2, 824b6d0): an "Earlier simulators" step deletes every other run's "RYFT CI <run>-<attempt>*" device
  and clone whatever its age (one job at a time on the Mac); the end-of-job cleanup deletes the job's own; both log
  each deletion and a closing count. `ci-test.sh devices` refuses to start below 30 GB free, the test step stops
  its xcodebuilds below 5 GB, prints its numbers and exits, and no here-documents remain in either script. The
  process table, peak memory and lowest free disk are printed to the log as well as the summary.
- code-reviewer on 95ccdb2: nothing blocking. Four should-fixes, all taken in 824b6d0: the closing count was split
  wrongly (IFS), at most 6 parallel shutdowns and only of booted devices, the disk floor only on the Mac, and a
  cancel kills only processes still running. Nits taken: a report on abort, and the docs on local runs. Nit not
  taken: the lint dry run of `ci-test.sh run` writes `build/logs`, `build/shards` and `build/unit.status` in the
  checkout. "No earlier results" removes them in CI.

## Mac runs after the fix (2026-12-02/03)
| Run | Head | Shards (unit + UI) | Build job | Tests step | Slowest process | Result |
| --- | --- | --- | ---: | ---: | --- | --- |
| 46949019289 | `main` b923f16 | 1 + 1, one after the other | 40:03 | 36:18 (Unit 19:01, UI 17:15) | – | green |
| 46981918210 | 824b6d0 | 3 + 3 | 20:27 | 13:35 | unit-2 13:32 | red: `ProfileDataTests/hostedTap` (6 s on main) got 1 layout sample in 45 s; memory 29 % free, swap 32 GB |
| 46994888445 | b8173ba | 3 + 2 | – | 11:16 | ui-1 11:16 | red: `BodySettingsWaitTests/offlineMidSaveThenRefresh`, a race in the test (fixed in aadcbf7) |
| 47003421938 | aadcbf7 | 3 + 2 | 17:02 | 11:52 | ui-1 11:49 | green; memory 31 % free, swap 23.7 GB; disk 113 → 99 GB |
| 47014194292 | c1d8782 | 2 + 2 | 17:21 | 12:29 | unit-2 12:25 | green (coverage from the lossy merge) |
| 47022324669 | 86fe882 | 2 + 2 | 16:38 | 11:33 | unit-2 11:30 | green; memory 31 % free, swap 23.8 GB; disk 109 → 98 GB |
| 47025737306 | 01af744 | 2 + 2 | 19:06 | 13:50 | unit-2 13:50 | red: the hosted Profile tests again (1 layout sample in 53.7 s, two 60 s limits); memory 31 % free, swap 21.1 GB |
| 47028975814 | 389765d | 2 unit, then 2 UI | 25:10 | 20:04 (unit 9:33 / 11:05, then UI 8:56 / 7:24) | unit-2 11:05 | green; memory 32 % free, swap 23.0 GB; disk 109 → 99 GB |
| 47032440659 | ebbfd2d | 2 unit, then 2 UI | 25:30 | 20:05 (unit 9:32 / 10:54, then UI 9:08 / 7:31) | unit-2 10:54 | red: `NocturneStructuresTests` "Spec 14: aligned" found no ink pixel for column 74 (76 and 90 passed, 7 s, no timeout); memory 32 % free, swap 25.6 GB; cleanup deleted 4, left 0 |

- 47032440659's failure is a render check, not a stall: `TickRow`'s ticks are `Theme.textPrimary`, an asset colour
  resolved by the traits current at render time, and the other two arguments of the same test passed in the same
  process. That reads as order-dependent interference between tests (random order, in-process parallelism), which
  main has as well (its own flakes: 46978618735 AppAttest, 46862701842 a 60 s allowance). Not fixed here; a
  follow-up for test-engineer (render tests that depend on the current traits).

- The hosted Profile tests (`ProfileDataTests`: hostedTap, the Hero numbers row, the top page's identifiers) took
  6 s on main, 28–74 s in the green 2 + 2 runs and timed out in 47025737306: the main actor they share with the
  render suites ("Profile layout" 229 s, "Profile, shots" 197 s in the same process) gets far less CPU with four
  simulators busy. `HostedSettling` already counts samples rather than time, but one sample in 54 s is past every
  limit. Decision: on the Mac the UI shards start when both unit shards are done (`UI_START=after-unit`), the way
  `Unit` runs without UI smoke on main. It costs about 8 minutes against 2 + 2 at once (25 vs 17 min) and is still
  15 minutes under main. Not chosen: retrying unit tests (hides real flakes), raising the 60 s allowance (doesn't
  help a 54 s stall), pinning suites to shards (brittle).
- Cases, 47028975814 (and 47022324669, 47003421938) vs 46949019289: Unit 5,835 functions (2,491 + 3,344), 9,134
  results (3,901 + 5,233; 9,130 passed, 4 skipped); UISmoke 64 (31 + 33; 63 passed, 1 skipped). Equal.
- Coverage: the merged bundle loses lines (75.1 / 90.4 / 93.1 / 96.4 / 94.3, printed as "not used"), so the gate
  reads `scripts/coverage-union.py`'s function-level union of the shards' own reports: 75.7 / 87.3 / 92.0 / 95.7 /
  92.8 in 47028975814 (at least 91,205 of 120,490 lines; at most 76.62 %), 75.7 / 87.3 / 92.0 / 95.7 / 92.7 in
  47022324669, against main's 75.8 / 87.5 / 92.1 / 95.7 / 92.9 (75.7–75.8, 86.9–87.5, 92.1–92.2, 95.7, 93.0 over
  three main runs). Every area within main's own spread or 0.2 points.
- Cleanup, every run: "Earlier simulators" deleted 0 (nothing left over); the end deleted 6 (3 + 3), 5 (3 + 2) or
  4 (2 + 2), left 0 "RYFT CI*" devices and 0 "RYFT CI*" clones, red runs included (47025737306: deleted 4, left 0).
- code-reviewer on 86fe882: nothing blocking. Should-fixes taken in 01af744: the start retry only when no test
  started (a host crash can end with the same install message; `make lint` checks that case), and `CI_TEST_OUT` so
  `make lint`'s runs use a temp dir instead of the checkout's `build/`. Nits taken: the coverage union groups the
  functions at one name and line (their order can differ between shards) and fails on a missing target or a
  different function list.

## Still to do (Avrea, follow-ups)
1. Avrea (when it is back): 3 + 3 at once, two green runs, its before/after numbers; `UI_START=after-unit` there too
   if the hosted tests starve.
2. The Mac: the second run of the final settings is this file's own commit (its CI is in #175); the step limit
   (40 min) is 2× measured.
3. `Full` in shards would take: running the same script with the `Full` xctestrun, `PerformanceTests` as a process of
   its own after the shards (never next to other tests), and #149's unit/UI split folded in.
