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

## Still to do once runs are possible
1. First sharded run: check `-derivedDataPath` with `-xctestrun`, `-skip-testing` with the xctestrun's own skip list,
   `xcresulttool merge` with coverage, clone boot times.
2. Proof: `UNIT_SHARDS=1` vs 3 on the same tests: case count and the four coverage areas within 0.2 points.
3. Counts: 2/3/4 shards and 2/3 UI workers per pool; the smallest after which the gain flattens; peak memory
   (`memory_pressure`) on the Mac.
4. Three green runs in a row per pool, step limit ≈ 2× measured, `docs/CI.md` and the `ios.yml` header.
5. `Full` in shards would take: running the same script with the `Full` xctestrun, `PerformanceTests` as a process of
   its own after the shards (never next to other tests), and #149's unit/UI split folded in.
