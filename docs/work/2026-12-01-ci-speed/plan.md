# RFT-174 · CI: the iOS checks from 39 minutes to under 15 (2026-12-01)

## Goal
`Build, unit tests, UI smoke` finishes in under 15 minutes on Avrea (PRs) and on the MacBook (`main`), and a red unit
result is known in under 10. Same tests, same coverage floors, same limits per test.

## Baseline (from the step timings, before any change)
| Run | Pool | Build | Unit | UI smoke | Job |
| --- | --- | --- | --- | --- | --- |
| 46727962577 (PR #170) | Avrea | 2:42 | 18:18 | 16:11 | 37:54 |
| 46725462850 (main) | Mac | 2:34 | 18:46 | 17:12 | 39:56 |

Head-architect's medians (20 green Mac jobs, 2026-12-01): build 2:40, unit 18:36, UI smoke 17:03.

## Tickets
### PR 1 · `ci: test times in the job summary, and a manual run of the PR plans` (branch `ci/test-times`)
- `scripts/ci-test-times.py` (stdlib, `--self-test` on a fixture, wired into `make lint`): per bundle the process wall
  time and case counts, the 15 slowest suites, cases over 5 s (count, sum), every UI test that needed a retry (also a
  `::warning::`); seconds per top-level suite to `build/test-times.json`.
- `ios.yml`: a `Test times` step, `if: always()`, `continue-on-error`; `test-times.json` uploaded every run (small);
  `workflow_dispatch` input `plans: full|pr`; stale bundles of a kept workspace removed before the build.
- Acceptance: self-test passes in `make lint`; the PR's own run (Avrea) and one manual `-f runner=mac -f plans=pr` run
  show the summary; neither changes a test step's command.
- Owner: Codex draft → ios-lead; review: code-reviewer (script), release-manager (workflow).

### PR 2 · `ci: unit tests in shards, UI smoke on parallel simulators` (branch `ci/test-shards`)
1. Unit shards (`scripts/ci-shards.py`, `scripts/ci-shard-weights.json`), each shard its own simulator and bundle,
   run from the `.xctestrun`; coverage merged; failures of every shard printed.
2. UI smoke on parallel clones (or class shards), chosen by measurement.
3. Both at once from `scripts/ci-test.sh`, one `::group::` per process, wall times to the summary.
- Counts per pool in `ios.yml` `env`, by measurement (2/3/4 shards, 2/3 workers). Peak memory recorded.
- `ci-simulator-cleanup.sh` deletes every shard's device and clone.
- Acceptance: case count over shards == single-process run of the same commit; coverage within 0.2 points per area;
  three green runs in a row per pool under 15 min; step limits ≈ 2× measured; `docs/CI.md` + header updated.
- Owners: test-engineer (plans, split), release-manager (workflow), code-reviewer (scripts); Codex drafts.

## Risks
- Parallel `xcodebuild` processes sharing `build/DerivedData` (build database lock) → run from the `.xctestrun`.
- Memory on the Mac while agents build (13:46 OOM today) → measure `memory_pressure`, pick the smallest count that flattens.
- Hosted tests' `settle` (500 ms of quiet) under more CPU contention → watch for new timeouts; no change to
  `HostedSettling`.
- `ci/nightly-full-plan` (#149, draft, based on an older `ios.yml`) rewrites the `Full` step: PR 1 and 2 leave that step
  alone.
