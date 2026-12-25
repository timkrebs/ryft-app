# CI/CD

GitHub Actions. Two macOS pools (see [Runners](#runners)): pull requests' `ios.yml` jobs (Lint, Build/unit/UI smoke,
Contract) run on Avrea (`avrea-macos-27-8-vcpu`); pushes to `main`, the nightly, manual runs, the TestFlight upload and
CodeQL run on the self-hosted MacBook (`[self-hosted, macOS, ARM64, ryft-mac]`). The Linux
jobs (`ios.yml`'s `Changes`, the secret scan, the gate jobs) run on `ubuntu-latest`, which is free for a public
repository.

The Xcode version is pinned in `.xcode-version` (27.2, build 27B52, also on GitHub's `xcode-27` image as `Xcode_27.2.app`). `scripts/select-xcode.sh` finds an
`/Applications/Xcode*.app` with that version: `Xcode_<version>.app` on GitHub's images,
`Xcode.app` on the Mac. Jobs export it as `DEVELOPER_DIR` rather than running
`sudo xcode-select`. If no installed Xcode matches, the job stops with a list of the
installed ones. Then install it, change `runs-on`, or update `.xcode-version`.

| Workflow | When | What |
| --- | --- | --- |
| `ios.yml` | every PR, every push to `main`; 00:30 UTC nightly, or manually | `make lint` (strings), `make style` (SwiftFormat, SwiftLint), build-for-testing with warnings as errors, test plans `Unit` + `UISmoke` (nightly: `Full`), coverage floor, API contract |
| `nightly.yml` | 01:00 UTC daily, or manually | archive `main`, upload, TestFlight group **Internal**; skipped when nothing landed since the last build. A manual run takes optional `notes` (max 4000 characters, English: the script sends the text to `en-US`, the app's only language) instead of the commit list: `gh workflow run nightly.yml -f notes="$(cat notes.txt)"` |
| `weekly.yml` | manual dispatch on `main` after physical iPhone testing and explicit approval | the selected build goes to **External** after the environment review, with its commit range as What to Test or explicit `notes` |
| `release.yml` | a push to `main` that changes `VERSION` (a merged `make release` PR) | tag `vX.Y.Z` on that commit, archive the triggering commit, upload, group **Internal**; see [Versions](#versions-and-build-numbers) |
| `_testflight.yml` | called by nightly and release | the shared archive → upload → distribute job |
| `security.yml` | every PR, every push to `main`, or manually; Sundays 03:00 UTC (CodeQL only) | Secret scan (gitleaks, pinned by checksum): on a PR the PR's new commits (`base..HEAD`); on `main` and a manual run the history of the checked-out commit (`--log-opts=HEAD`), never the other pushed branches, which their own PRs scan with their own `.gitleaks.toml`. CodeQL (Swift) on the schedule and manually |

## Runners
Decided 2026-12-01: two macOS pools run side by side, for throughput. Pull requests go to **Avrea**
(`runs-on: avrea-macos-27-8-vcpu`: Apple Silicon, 8 vCPU, a fresh VM per job); everything that ships or runs on a
schedule stays on the **self-hosted M4 MacBook Pro** (`runs-on: [self-hosted, macOS, ARM64, ryft-mac]`). GitHub's paid
`xcode-27` runner isn't used. Linux jobs stay on `ubuntu-latest`.

| Job | Runner | Events that reach it |
| --- | --- | --- |
| `ios.yml` Lint, Build/unit/UI smoke, Contract | PRs: Avrea. Pushes to `main`, nightly, manual: the MacBook (manual: `-f runner=avrea` for Avrea). A fork's PR or the docs-only path: `ubuntu-latest` | PRs, pushes to `main`, nightly, manual |
| `ios.yml` Changes, `security.yml` Secret scan, the `nightly`/`release`/`weekly` gate jobs | `ubuntu-latest` | as listed above |
| `_testflight.yml` Upload (via `nightly.yml`, `release.yml`) | the MacBook only (`ryft-release`) | schedule, manual, push to `main` (`VERSION`) |
| `security.yml` CodeQL (Swift) | the MacBook | schedule (Sundays 03:00 UTC), manual |

- **Run a branch's PR plans on either pool:** `gh workflow run ios.yml --ref <branch> -f runner=mac|avrea -f plans=pr`
  runs `Unit` and `UISmoke`, as a pull request does; without `-f plans=pr` a manual run takes the `Full` plan (every unit
  and UI test), which takes longer. It measures a branch; it doesn't satisfy a PR's required checks (below).
- **When Avrea is out** (down, or its monthly spending limit reached: from 2026-12-01 it cancelled every PR job ~2 s
  after start), send the pull requests to the Mac: `gh variable set PR_POOL -R timkrebs/ryft-app -b mac`; back:
  `gh variable set PR_POOL -R timkrebs/ryft-app -b avrea`. The repository variable `PR_POOL` picks the pool of every
  `pull_request` run: `mac` → the MacBook (with the cleanup step, as on `main`), anything else or unset → Avrea. A
  manual run's `runner` input is unaffected. A fork's PR still reaches neither pool: the fork check comes first in
  every `runs-on`. A manual Mac run doesn't count for a PR's required checks under the ruleset (#174), so this switch,
  not a manual run, is what unblocks PRs.
- **Avrea's Xcode Compilation Cache is off.** Avrea injects it through `XCODE_XCCONFIG_FILE`
  (`/etc/avrea-xcode.xcconfig`: `COMPILATION_CACHE_ENABLE_CACHING`, a remote CAS at `cache.avrea.com`). On 2026-11-30
  it broke the build (run 46451566296: `CAS error: Load: context deadline exceeded`, then `cache replay failed: missing
  object`), and Avrea was dropped for a day (#165 closed). Every xcodebuild step in `ios.yml` now unsets that variable,
  and Build for testing fails if its log still mentions the xcconfig, a `ValidateCAS` step or a CAS error
  (`CompilationCache.noindex` doesn't count: Xcode creates that directory with the cache off, on the Mac too). Don't
  add a compilation-cache setting or Avrea's cache action. The SwiftPM `actions/cache` step stays, and Avrea serves
  package archives from its own registry mirror (`cache.avrea.com:8443/swift`; the "source archive is not signed"
  lines in the log are expected).
- **Avrea's Xcode.** Its image has Xcode 27.2 as build 27B5038j (a 27.2 beta); the Mac has 27B52.
  `scripts/select-xcode.sh` matches on the version, 27.2, so both pass.
- **Avrea is ephemeral.** The Mac's housekeeping (the simulator cleanup step below) runs only on the Mac
  (`POOL == 'mac'`); an Avrea VM is discarded after its job.

- **The self-hosted Macs** (since 2026-12-15). Builds and tests (`ryft-mac`) run on whichever is free:

  | Runner | RAM | Labels |
  | --- | --- | --- |
  | `mbpro-m4pro-app` (the owner's MacBook) | 48 GB | `self-hosted, macOS, ARM64, ryft-mac, ryft-release` |
  | `redcare-vault-test-mac-runner-01` (EC2 Mac) | 24 GB | `self-hosted, macOS, ARM64, ryft-mac, redcare-vault-test-mac, aws` |
  | `redcare-vault-test-mac-runner-02` (EC2 Mac) | 24 GB | `self-hosted, macOS, ARM64, ryft-mac, redcare-vault-test-mac, aws` |

  - **Under 32 GB the test shards run one at a time.** `scripts/ci-test.sh` reads `hw.memsize` in the Simulator step
    and again in the test step. Under 32 GiB, every unit and UI shard runs on the job's one simulator, one after the
    other: unit-1, unit-2, then ui-1 and ui-2. At 32 GiB or more, each shard gets a device of its own and they run at
    the same time, as before. Either way the shard assignment and `ci-shard-check` stay the same, so every test runs
    exactly once. Both steps print one line saying which mode ran and why, for example `ci-test: 24 GiB RAM, under 32
    GiB: shards run one at a time on one simulator`. The reason: on an EC2 Mac (10 CPUs, 24 GB), unit-1 and unit-2 at
    once swapped 19.9 GB, trivial view tests took over 100 s, and one test failed after 150 s (run 49614652245, attempt
    2). The same suites pass on the MacBook. On the Mac, the test step's limit is 65 minutes and the job's is 100,
    sized for the serial path at about the sum of the shard times. `CI_RAM_GIB=<n>` replaces the machine's RAM, for
    `make lint` only; CI never sets it.
  - **A shutdown of a device that is already shut down is done.** `simctl shutdown` answers that case with "Unable to
    shutdown device in current state: Shutdown" (SimError 405, exit 149). That answer failed the Simulator step while new
    devices were still "Waiting on Data Migration" (run 49614652245, attempt 3). `scripts/ci-simctl-shutdown.sh`
    treats that answer as success, and any other failure stays red. The end-of-job cleanup already ignores shutdown
    errors and deletes the device either way.

  - **`ryft-release` is the signing Mac**, and the only runner with signing material: the App Store Connect key and the
    signing identities reach `_testflight.yml` there and nowhere else. Every job that uses `secrets.` (or
    `secrets: inherit`) on a self-hosted runner must name `ryft-release` in its `runs-on`; `make lint`
    (`check-workflow-runners`) fails otherwise. `ios.yml` and CodeQL use no secrets and stay on `ryft-mac`.
  - **EC2 runners never get `ryft-release`.** The owner adds the label to a new signing Mac himself (the runner id from
    `gh api repos/timkrebs/ryft-app/actions/runners --jq '.runners[] | "\(.id) \(.name)"'`):
    `gh api -X POST repos/timkrebs/ryft-app/actions/runners/<id>/labels -f 'labels[]=ryft-release'`.
  - **The package cache is per work path.** SwiftPM's state in `build/SourcePackages` holds absolute paths, so the
    MacBook's archive broke "Build for testing" on an EC2 Mac (`/Users/ec2-user/actions-runner/_work/…`; run
    49575204944: no `Sentry.xcframework`). The `actions/cache` key includes `github.workspace`; the two EC2 Macs share
    a path and a cache. It is the only `actions/cache` in the workflows; DerivedData is not cached.
- **Registration.** The runner must be registered to *this* repository (Settings → Actions →
  Runners) with the labels `self-hosted, macOS, ARM64, ryft-mac`. A runner registered to `ryft-platform` doesn't
  serve it. Until one is online, the macOS jobs wait in the queue, and so do the required checks.
- **Forks never run on the Mac, nor on Avrea.** The repository is public, and a fork's code must never run on a machine
  that holds the account's files. Avrea's VMs are ephemeral, but Avrea is a paid subscription and it isn't established
  that fork runs cost nothing extra, so a fork's PR keeps the refusal below rather than going to Avrea.
  - In `ios.yml`, a fork pull request's job that would need the Mac (Lint and Build/unit/UI smoke on a code change,
    Contract when `Ryft/Networking/` or `scripts/contract/` changed) runs on `ubuntu-latest` and **fails on purpose**
    ("Fork pull request" step). It isn't skipped: GitHub counts a skipped required check as passed, so a skip would
    let an untested fork PR merge. A job with nothing to do passes as usual (the echo). A PR counts as a fork's
    when its head repository isn't this one (`head.repo.full_name != github.repository`, so a deleted fork counts too).
  - **Testing a fork's change:** a maintainer reads the diff (`.github/` first), then pushes it to a branch here and
    opens a PR from that branch: `gh pr checkout <n>`, `git switch -c fix/<topic>`, `git push -u origin HEAD`,
    `gh pr create --fill`, and credits the author in the PR body. That PR runs on Avrea; close the fork's PR
    with a link to it.
  - TestFlight and CodeQL aren't reachable from a `pull_request` event at all: `_testflight.yml` is only called by
    `nightly.yml` (schedule, dispatch) and `release.yml` (push to `main`), and CodeQL's `if` admits only `schedule`
    and `workflow_dispatch`.
  - The real protection is Settings → Actions → General → "Fork pull request workflows from
    outside collaborators" → **Require approval for all outside collaborators**. A fork's
    pull request runs the workflow file from its own branch, so it could edit `runs-on`
    back to the Mac. Approve a fork's run only after reading its changes to `.github/`.
- **Not ephemeral: every job cleans up.** The workspace, the simulators and `~/Library` persist between jobs. Each
  test step deletes its own result bundle first; the simulator cleanup below runs `always()`; checkouts use
  `persist-credentials: false`, so no token stays in `.git/config`; `ios.yml` holds no secrets. Build output stays
  under the workspace's `build/`.
  - Secrets only under `$RUNNER_TEMP` (the ASC key; `TMPDIR` points there, so `scripts/testflight.py`'s temporary
    `.p8` lands there too). The runner empties it after each job.
  - TestFlight uses `build/DerivedData`, `build/Ryft.xcarchive` and `build/export`; CodeQL uses `build/codeql/`
    (apart from `ios.yml`'s `build/DerivedData` in the same workspace).
  - `if: always()` "Clean up" steps: TestFlight removes the key, the notes, the archive and the IPA, plus every
    provisioning profile and code-signing identity that wasn't there before the run ("Signing snapshot" records
    them; the export can download profiles into `~/Library/Developer/Xcode/UserData/Provisioning Profiles`). The
    archive is unsigned, so no identity should appear; one that does is deleted and reported as a warning: revoke it
    at developer.apple.com. No job imports a certificate. Only where the login keychain is locked (the aws runners)
    does TestFlight export with a temporary keychain, at the one path "Signing snapshot" records (`EXPORT_KEYCHAIN`).
    "Clean up" restores the saved default keychain and search list, checks they took, then deletes it. It fails the
    job if restoring or deleting fails. CodeQL removes `build/codeql/`.
  - Xcode is selected with `DEVELOPER_DIR` (`.github/actions/setup`), never `xcode-select` or `defaults`.
- **Priority.** The runner service runs at normal priority so builds aren't throttled as background work. The user
  sets it in the runner's launchd plist (`~/Library/LaunchAgents/actions.runner.*.plist`: `Nice` 0,
  `ProcessType` Interactive); agents don't edit it.
- **One job at a time on the Mac.** There, Lint, the tests and the contract check run one after another, and
  so do runs on `main`. A second runner on the same Mac (its own directory and
  service) would run two jobs at once. PRs no longer queue behind them: they run on Avrea, a VM per job.
- **Awake for the nightly.** The 00:30 UTC run waits until the Mac is awake.
- **Its simulator.** `scripts/ci-simulator.sh` creates a device for every CI job, "RYFT CI <run
  id>-<attempt>", and never reuses one: a reused "RYFT CI" passed its first job and hung the
  next ones (2026-10-30). The tests' shards add "RYFT CI <run>-<attempt> unit-<k>" and "… ui-<k>"
  (Tests below). `scripts/ci-simulator-cleanup.sh` owns who may delete what, and never fails the job:
  - `--lock`, from `ci-test.sh devices` before it creates a device: the run's lock, a directory
    `~/Library/Caches/ryft-ci-simulator-locks/<run>-<attempt>` (machine-wide, so every runner on the Mac sees it)
    holding the PID and start time of the job's `Runner.Worker`, the process that lives exactly as long as the job
    (`ps -o lstart=` under `LC_ALL=C TZ=UTC0`, so runner services with other locales read it the same).
    `ci-test.sh devices` records every device it creates (UDID and name) in `build/simulators.tsv` as it goes.
  - `--before`, in the step "Earlier simulators" (5 minutes, can't fail the job): another run's "RYFT CI
    <run>-<attempt>*" devices and their clones only when that run's lock is gone or stale (its worker PID dead, or
    alive with another start time; a lock without an owner counts as live for 3 hours). A live job's devices stay,
    whatever runner it is on. On 2026-12-02 a job died before its cleanup: run 46894197133 lost its test step on a
    full disk (382 old clones had piled up in `~/Library/Developer/XCTestDevices`), and six booted devices stayed.
  - at the end (`always()`, 5-minute limit): exactly the devices in `build/simulators.tsv` (UDID and name must
    still match) and the clones XCTest made of them ("Clone <n> of <recorded name>"; the names carry the run id),
    then the lock goes. Never another run's device. Booted ones are shut down in parallel, at most 6 at a time.
  - `--before` also: "RYFT CI" and "RYFT CI local*" (local sessions reuse them) only once unused for a day.
  - never a device whose name, or whose clone's source name, doesn't start with "RYFT CI". `make lint` runs every
    rule against a fake `simctl` (`scripts/ci-lint-cases.sh`).

  Each call logs every device it deletes and ends with one line: `deleted N; left: <ours> "RYFT CI*" of <all>
  devices, <ours> "RYFT CI*" of <all> XCTestDevices clones; <n> GB free`. After a green job "left" is 0 of ours.
  A local run (no `GITHUB_RUN_ID`) reuses one "RYFT CI local" device and takes no lock; its end-of-run cleanup
  deletes what its own `build/simulators.tsv` lists, that reused device included.
- **Disk (the Mac only).** `scripts/ci-test.sh devices` refuses to create devices below 30 GB free
  (`CI_MIN_FREE_GB`), and the test step stops its own xcodebuilds below 5 GB (`CI_ABORT_FREE_GB`), prints its
  numbers so far, and exits, so the steps after it (results, cleanup) still run. A full disk took the step's log with it; the runner writes its logs to the same volume.
- **Load.** Builds on the Mac compete with whatever else it is doing. The test time limits
  (60 s per unit test, 3 minutes per UI test) were set for GitHub's runners.

**CodeQL on Xcode 27 (open).** Run 46434004108 (`xcode-27`) failed in the traced build: `swift-plugin-server
could not be loaded: Bad CPU type in executable`, reported as `#Preview` errors in the widget extension. CodeQL
downloads `codeql-bundle-swift-osx64`, and the traced build compiled only `x86_64` slices, so the tracer appears to
run the build under Rosetta. Every arm64-only helper then fails: `sandbox-exec` before #159, now the platform plugin
server, which also hosts `@Observable`, `@Entry`, `@Model` and `#Predicate`, used throughout the app. Skipping the
preview macros alone would move the failure into the app target. The job's "Traced host (diagnosis)" step prints
the traced architecture, Rosetta, and the slices of the plugin server, the macro libraries and `xcodebuild`. Read
it from the first manual run on the MacBook (`gh workflow run security.yml --ref <branch>`) before changing the build.

### Free runner (`MAC_POOL=free`)
Decided 2026-12-04: while the MacBook is off, app CI runs on GitHub's free standard runner `macos-26` (3 cores, 7 GB;
free for a public repository). Never the `xcode-27` larger runner: it's billed.

- **The switch** is one repository variable: `gh variable set MAC_POOL -R timkrebs/ryft-app -b free`. Back to the Mac:
  `gh variable delete MAC_POOL -R timkrebs/ryft-app`. Unset, or any other value, keeps everything above as it is.
- **What it moves.** `ios.yml`'s Lint, Build/unit/UI smoke and Contract on pull requests, pushes to `main` and manual
  runs go to `macos-26`, whatever `PR_POOL` says (a manual `-f runner=avrea` still goes to Avrea). The fork check stays
  first in every `runs-on`; the required check names don't change.
- **Its Xcode.** `macos-26` has no Xcode 27 (the newest on 2026-11-29: Xcode 26.6 with the iOS 26.5 simulator). The
  jobs set `XCODE_FALLBACK_MAJOR=26`, and `scripts/select-xcode.sh` takes the pinned 27.2 if the image has it, otherwise
  the newest Xcode 26, and prints every installed Xcode and its choice; `xcodebuild -version` follows in the setup step,
  the simulator's runtime in the `ci-simulator:` line. `.xcode-version` stays 27.2: the Mac and shipping use it.
- **What stays on the Mac.** The TestFlight nightly (`nightly.yml`) and CodeQL skip with a notice, and so does
  `ios.yml`'s own nightly (the `Full` plan and the contract against the platform's current API.md). `release.yml`
  refuses before it tags anything: a release PR that lands meanwhile is released by re-running its run once the Mac is
  back.
- **Mac-only steps** skip (`POOL` is `free`, not `mac`): the disk floor, "Earlier simulators" and "Delete the simulator".
- **Jobs: one build, four test runners, one gate.** Pull requests, `main` and manual `plans=pr` runs split Unit + UI
  smoke over parallel jobs, one simulator per runner (two simulators on one 3-core runner hung before the test runner
  connected, run 47481280668):
  1. `Free runner: build for testing` (`free-build`): `build-for-testing` for one created (not booted) simulator, strict
     warnings as above, then `build/DerivedData/Build/Products` (the `.xctestrun` files and `Debug-iphonesimulator`) as
     a tar in the artifact `test-products-<attempt>` (one day; a tar because an artifact's zip drops the apps'
     executable bits).
  2. `Free runner: unit-1`, `unit-2`, `unit-3`, `ui-1` (`free-tests`, a matrix, `fail-fast: false`): each on a
     `macos-26` of its own unpacks the products, boots one simulator and runs `test-without-building` for its process
     only: `CI_ONLY=unit-<k>` or `ui-<k>` (`scripts/ci-test.sh`: `devices` makes just the main device, `run` lists only
     that plan, assigns the 3 unit shards from `scripts/ci-shard-weights.json` as always, and starts only that
     process; no merge). A unit shard uploads its `xccov` JSON (`coverage-unit-<k>-<attempt>`); a red one its bundle,
     logs and failure attachments (`test-results-<process>-<attempt>`).
  3. `Build, unit tests, UI smoke`, the required check, keeps its name and runs on `ubuntu-latest` after both: red
     unless the build and every test process passed (failed, cancelled or skipped all count), then the union of the
     shards' coverage (`scripts/coverage-union.py`) against the floor.
  A manual Full run on the free pool (`plans=full`) still runs in that one job on `macos-26`, as below; the Mac's and
  Avrea's path is unchanged.
- **Concurrency and time.** In the one-job path (manual Full): unit in 2 shards, then UI smoke with 1 worker; the job
  may take 180 minutes, the Unit + UI smoke step 120 and the Full plan 150 (the Mac: 100, 65 and 45). Split: the build
  job 75, each test job 60 (its tests 50), the gate waits for them. Each test keeps its own `.timeLimit`. Each unit
  shard runs its tests **one at a time** (`CI_UNIT_SERIAL=1`, `-parallel-testing-enabled NO`), with a 180 s allowance per test
  (`CI_UNIT_TIME_ALLOWANCE`; the plan's 60 s on the Mac): in parallel on 3 cores (run 47455804904) about 19 ran at once,
  hosted tests got no layout sample in 40 s, six were stopped at 60 s and timing tests (`ReadModelCompletionWaitTests`)
  lost their races; one serial shard took 58:39 of a 118-minute job (run 47469617858).
  The unsigned build there has no App Group, so the first open of `TrainStore.shared` falls back to memory only after
  ~33 s of CoreData diagnostics; `HostedWindow.run` opens it before any window, so no hosted wait pays for it.
  Listing a plan's tests may take 900 s
  (`CI_ENUMERATE_TIMEOUT`; the Mac: 300): the Unit listing launches the app as test host, and on 3 cores it passed 300 s.
  A build there takes 25-40 minutes from clean, and continues after the first compile error, to report them all.
- **Its own package cache** (`spm-macOS-hosted-…`). The Mac's and Avrea's archive carries macOS AppleDouble entries;
  `macos-26` unpacked them as `._*.h` files in posthog-ios's vendored libwebp, whose module then failed to build
  ("source file is not valid UTF-8", run 47328389840).
- **Beta Xcodes** on the image are never chosen (`*beta*`, `*Release_Candidate*`, `*_RC*` in the app's name).
- **Both toolchains compile the app.** Swift 6.2 (Xcode 26) makes a struct's memberwise init private when any stored
  property is private, even one with a default, and gave up type-checking some long expressions. The fixes are plain
  Swift that means the same on 27.2: explicit inits (`NutritionReadCache`, `GoogleSignInButton`, `ProfileDeveloperGroup`,
  `OrbitGaugePreviewBoard`), the scene body as two statements and its URL check as a function (`RyftApp`), and in tests:
  typed locals where an expectation compared an Optional with literal arithmetic or chained untyped literals
  (`TrainMathTests`, `TodayNocturneTests` and about twenty more), and `self.` where `let x = try #require(x(…))` made
  Swift 6.2 read `x` as the constant (`LaunchStageTests`, `PlanBuilderNameTests`). No `#if compiler`.
- **Tests on iOS 26.5.** Tests calibrated on iOS 27 skip only below iOS 27, with the reason in the skip; they keep
  running on the Mac. The ones with `#available(iOS 27, *)` branches (`PresentedRootTests`,
  `ReadModelContextFactsTests`, `TrainStoreWipeTests`) already check what holds on the OS at hand and run everywhere.
  The traits are in `RyftTests/Support/CalibratedOnIOS27.swift`: `.calibratedOnIOS27("why")` (skips below iOS 27) and
  `.needsIOS27SDK("why")` (skips when the app was built with an older SDK, read from the host's `DTPlatformVersion`;
  Xcode 27.2, which ships, always runs it). Skipped below iOS 27: none. Skipped on an Xcode 26 build:
  `MyDayNocturneTests/offlineMessage` (Try again under 44 pt in both runs on Xcode 26.6; 44 pt when built with Xcode
  27.2 and run on iOS 26.1). Never skipped: a privacy, consent, sync, read-model or auth test.
  Open on iOS 26.5: `TrainResidualRiskTests/aDiscardTheStoreRefusesKeepsTheWorkoutAndARetryPersistsBoth` (after a
  refused discard, `context.rollback()` brings the ops back but the main context no longer fetches the session; likely
  SwiftData below iOS 27, not a race; to be fixed in Train's sync, not skipped).

### Fewer runs on the Mac
No free GitHub image had Xcode 27.2 on 2026-11-29, so CI went to the Mac
(`docs/work/2026-11-29-ci-hosted-runners/report.md` on the draft branch `ci/hosted-macos-runner`). Five measures keep
its queue short:
1. **Superseded runs are cancelled.** `ios.yml`'s `concurrency` has three kinds of group:
   - a pull request: its ref, with `cancel-in-progress`, so a new push cancels the PR's older run;
   - pushes to `main`: one shared group (`refs/heads/main`), with `cancel-in-progress`, so a new merge cancels the
     running or queued `main` run. The newest run builds main's head, which contains every earlier merge; three merges
     in a row build `main` once, not three times;
   - the nightly and manual runs: a group of their own (the run id), so nothing cancels or drops them.
2. **Drafts skip the Mac.** On a draft PR from this repository, `Changes` sets `code=false` and `contract=false`, and
   the required checks take the Linux path below. A draft can't merge, so that green echo is safe. `ios.yml` also
   listens to `ready_for_review`: marking the PR ready (`gh pr ready`) starts the full run, whose checks replace the
   draft's. Until the new run's jobs exist (`Changes` takes ~15 s first), the draft's green checks still show on that
   commit, so don't merge in the same breath as `gh pr ready`. A fork's draft takes the normal path, and the fork check
   fails it as before.
3. **An unchanged nightly skips the build.** On `schedule` only, `Changes` lists the successful scheduled `ios.yml`
   runs on `main` at `HEAD` (`gh run list`, the last 30) and looks for one whose "Full test plan, UI" step passed
   (`gh run view --json jobs`). If there is one, that commit already passed the `Full` plan: `code=false`, and the job
   log names the run. A nightly that only echoed (an earlier skip, or `MAC_POOL=free`) doesn't count. The contract
   still runs (`contract=true`): it checks the platform's current API.md, which changes without the app. If a query
   fails or finds nothing, the nightly builds. A manual run (`workflow_dispatch`) always builds.
4. **Docs-only PRs skip the Mac.** The `Changes` job sets `code=false` when only `docs/**`, `*.md`, `LICENSE`,
   `.github/ISSUE_TEMPLATE/**`, the PR template or `CODEOWNERS` changed. Lint and Build, unit tests, UI smoke then run
   on `ubuntu-latest` with one echo step and pass in seconds. Contract does the same whenever `contract=false`. The
   required check names always report green, never pending and never missing. Nothing calls xcodebuild. The
   default is to build: only an explicit `false` takes the Linux path. If `Changes` itself fails, the jobs still run,
   in full. A PR's diff is taken against its merge commit's first parent, the current base.
5. **CodeQL resolves packages before tracing.** Under CodeQL's tracer, SwiftPM's manifest sandbox (`sandbox-exec`)
   failed with "Bad CPU type in executable" on `xcode-27`. So `security.yml` resolves the packages first, untraced,
   and the traced build reuses them with `-disableAutomaticPackageResolution -IDEPackageSupportDisableManifestSandbox=YES`.
   This applies only to that job.

Since 2026-12-01 pull requests run on Avrea and the Mac keeps `main`, the nightly and releases ([Runners](#runners)).
Should a GitHub-hosted image be reconsidered, the temporary
probe workflow in the draft PR's history (commit `5d72449`, `.github/workflows/probe-runners.yml`) lists every
image's Xcodes; the five measures save hosted minutes too.

## PR checks (`ios.yml`)

- **Strings:** `scripts/lint-strings.py` requires English source strings and complete German translations in the
  App, widget and permission catalogs. It rejects stale entries and incomplete plurals in either language.
  `make strings` preserves existing translations and extracts new English keys for translation.
- **Style:** `.swiftformat` is a small rule set the code already follows
  (`swiftformat --lint .`; `make format` applies it). `.swiftlint.yml` fails only on
  errors, and the disabled rules each have a reason in the file. To widen either one,
  use its own commit: enable the rule, run `make format`, and commit the result.
- **Build:** `xcodebuild build-for-testing` without signing, with
  `RYFT_STRICT_WARNINGS=YES`. That switch (in `Config/Production.xcconfig`, which only
  our targets see) sets `SWIFT_TREAT_WARNINGS_AS_ERRORS`. Passing that setting on the
  command line directly would also reach the Swift packages, which build with
  `-suppress-warnings` and reject both flags together. The step also fails if the log has any
  warning in `Ryft`, `RyftTests`, `RyftUITests` or `RyftWidgets` (asset catalogs,
  scripts); package warnings don't count.
- **Tests:** `test-without-building -testPlan …` with the plans in `TestPlans/`
  (the scheme references all three; `Unit` is the default, and `make test` uses it):

  | Plan | Runs | Settings |
  | --- | --- | --- |
  | `Unit` | PRs, `main`, manual `plans=pr` | `RyftTests` without `PerformanceTests`; parallel, random order, 60 s per test, coverage of the `Ryft` target only |
  | `UISmoke` | PRs, `main`, manual `plans=pr` | The tests listed in `TestPlans/UISmoke.xctestplan`, among them `JumpToNextUITests`, four of `FocusedSessionUITests` and the two of `NocturneGateKeyboardUITests` that keep Report a problem's bar above a real keyboard, about 40 s, which no hosted test can show (demo mode, no server or HealthKit); a failing test is retried up to twice. It shares a 40-minute step with `Unit` (Shards below). Green runs took 11–13 minutes in mid-November 2026, and one timed out at 15 with every test so far passing, because the runner is the Mac the agents build on. Still, a whole slow class doesn't fit: pick the tests that carry its acceptance criteria and leave the rest to `Full`. |
  | `Full` | nightly, manual `plans=full` (default) | every unit and UI test plus `PerformanceTests`, in two steps (#149): `-only-testing:RyftTests` with 40 minutes (coverage from it), then `-only-testing:RyftUITests` with 80 (no coverage, run even after a red unit step), one UI test at a time, no retries; on the free runner 60 and 110. The job has 160 minutes on these runs (230 on free), 100 otherwise. In one 45-minute step it never finished: in run 50586000374 the unit half took 28 minutes and 39 of 174 UI tests 14, so all UI tests need about 62. Nothing waits for this run: `nightly.yml` uploads to TestFlight at 01:00 whatever it says. |

  - Swift Testing parallelism is capped at 4 tests in flight (`Unit` and `Full`,
    `environmentVariableEntries` → `SWT_EXPERIMENTAL_MAXIMUM_PARALLELIZATION_WIDTH`). Uncapped,
    it starts every test (about 5,200 test functions in 600 suites, run 46652878674) at once, and the ones marked
    `@MainActor` (most) queue on the one main actor: a test polling with `eventually` waits behind the whole backlog on
    every hop, so on a runner where that backlog took 30+ s the waits timed out and some tests
    hit the 60 s cap (2026-10-23 to 26). The cap was "experimental" in Xcode 27.1; on Xcode 27.2 the `Unit` plan ran in full (iOS 27.2, 2026-11-14, run 43632529416) with no test hitting it. If a newer Xcode
    ignores it, the flake returns as `await eventually { clock.pendingSleeps == 1 }` failures.
  - the simulator comes from `scripts/ci-simulator.sh`: a device of its own, "RYFT CI <run id>-<attempt>",
    created fresh on the newest iOS runtime (`$SIMULATOR`'s type, default iPhone 17 Pro, else
    the newest runtime's first regular iPhone, never "iPhone Duo") and deleted at the end of the job with its clones. A fresh device has no paired Apple
    Watch: parallel testing clones the device, and cloning a paired one fails on runner
    images without the watchOS runtime. It is booted before the tests start. CI runs only this newest runtime; the iOS 18.6 gate
    (ADR 0021) is a manual run outside CI, with the explicit destination
    `platform=iOS Simulator,OS=18.6,name=iPhone 16 Pro`, because `scripts/ci-simulator.sh` always takes the newest runtime.
  - **Shards (PRs and `main`, not `Full`).** One step, "Unit tests and UI smoke", runs `scripts/ci-test.sh run`: the
    `Unit` plan's suites in `UNIT_SHARDS` processes and the `UISmoke` tests by class in `UI_WORKERS` processes, all at
    once, each `test-without-building -xctestrun` on a pre-booted device of its own (`ci-test.sh devices`). One
    process can't do it: Swift Testing suites don't spread over parallel-testing workers (Xcode 27.2, run
    46747067691). `scripts/ci-shards.py` splits the unit suites by the weights in `scripts/ci-shard-weights.json`
    (`make shard-weights TIMES="<test-times.json …>"` refreshes them). The last unit shard skips the others' suites
    rather than listing its own, so a new suite still runs.
    **A process is green only when every test assigned to it ran.** Before any test starts, `ci-test.sh` lists both
    unsharded plans as xcodebuild selects them (`-enumerate-tests -test-enumeration-style flat`, both at once on two
    devices, about 30-55 s; it launches the test runner, so each listing has a 300 s watchdog,
    `CI_ENUMERATE_TIMEOUT`). A listing the watchdog stopped is red even if it exits 0. A failed listing is tried once
    more only when its log says "Failed to install or launch the test runner"; a crash in discovery, a silent timeout
    or anything else unclassified stays red. `scripts/ci-shard-check.py assign` applies each process's `-only-testing`/
    `-skip-testing` arguments to that list: unless every enabled test lands in exactly one process, the step fails
    there. After a process exits 0, `ci-shard-check.py verify` reads its bundle: it passes only when the bundle's test
    cases, as "<test bundle>/<nodeIdentifier>", are exactly the tests the process was assigned, each once (a missing,
    an unexpected or a duplicated test is red, whatever the counts); a missing or unreadable bundle, or one without
    the fields the check reads, is red. A test case counts once whatever its result (a parameterised test's arguments
    and a retried UI test's repetitions count under it, as it is one enumerated test); a skipped test counts, since
    the skip is the test's own and the same on main. Checked on run
    47035947610: its unit bundles held 2,491 + 3,344 test cases, its UI bundles 31 + 33, exactly the split of the
    5,835 and 64 enumerated tests. That measurement is the evidence that the filter model matches xcodebuild; the
    `make lint` cases (`scripts/ci-lint-cases.sh`) use a fake xcodebuild with its own copy of that model, so they
    test the checks and the retry, not xcodebuild. The unit bundles are merged into `build/Unit.xcresult`
    for the failure annotations and Test times. A process whose log says "Failed to install or launch the test
    runner" may have run no test; it is started once more on the same device (run 47016968544: CoreSimulator couldn't create
    the widget's placeholder while four devices installed the app at once) only when its log shows no test start and
    its bundle is readable with no test case and no failure (`ci-shard-check.py unstarted`; a summary without
    `totalTestCount`, `failedTests` or `testFailures` is unknown, not "nothing ran"). Anything else, a missing bundle
    included, stays red. The first attempt's log stays as `build/logs/<process>-try1.log` and its bundle as
    `build/retries/<process>-try1.xcresult`, outside the globs the later steps read, in the Results artifact. A
    test failure is never retried there. The merged bundle is **not** used for coverage: `xcresulttool merge` loses covered lines
    (run 47014194292: ProfileView.swift 253 lines where the shards alone had 317 and 312; 121,041 executable lines
    for a binary with 120,490). `scripts/coverage-union.py` combines the shards' own `xccov` reports per
    function instead (the report counts lines per function, and a file is the sum of its functions; xccov's line
    archive counts each line once and doesn't match it). A function's union lies between its best shard and all
    shards together; the gate uses the lower number and the log prints both. **Known limit:** where shards cover
    different lines of one function, the lower number undercounts the true union, which can only turn the gate red,
    never green. No cheap exact union is known: `xcresulttool merge` loses lines (above), and `xccov merge` takes
    `.xccovreport`/`.xccovarchive` pairs, not result bundles; extracting those per shard hasn't been tried. The step logs and summarises each process's wall time, the peak memory and the lowest free disk.
    2 unit + 2 UI on the Mac: with 3 + 3 and 3 + 2 the app's main thread stalled for 30 s and more (a hosted unit
    test's layout, a UI test's "Unable to perform work on main"; runs 46981918210, 47011302482), and both tests pass
    on main. Even 2 + 2 at once starved the hosted Profile tests once in three runs (1 layout sample in 54 s, run
    47025737306), so on the Mac the UI shards start when both unit shards are done (`UI_START=after-unit`), the way
    `Unit` runs alone on main. 3 + 3 at once on Avrea (not measured yet). The settings per pool are `UNIT_SHARDS`,
    `UI_WORKERS`, `UI_MODE` and `UI_START` in `ios.yml` (`UI_MODE=clones` runs UI smoke as one process on
    `UI_WORKERS` parallel-testing clones instead).
  - on failure (and always for `Full`) the `.xcresult` bundles are uploaded as
    artifacts
  - **Test times** (job summary, every run that builds, can't fail the job) shows wall time, test counts and reported
    case time per test process, the 15 slowest suites, and the count and share of reported time for cases over 5 s. It
    lists retried UI tests and makes a warning of each: a retry costs minutes. The per-suite timings in
    `build/test-times.json` supply the shard weights; the file is uploaded on every run as `test-times-<attempt>` for 30
    days: `gh run download <run id> -n test-times-1`.
- **Coverage:** `scripts/coverage.py` reads `xccov`'s report of the `Unit` run, writes
  a table to the job summary and fails when an area falls below its floor in
  `scripts/coverage-floor.json`. The areas are `Networking/`, `Sync/`, `Persistence/`
  and `Features/*ViewModel*`. The floors were set on 2026-10-20 at the measured value
  minus 2 points (78.1, 72.1, 92.8, 65.0 → 76.1, 70.1, 90.8, 63.0). Raise a floor in
  the PR that raises coverage for good. Never lower one to get a PR through.
- **Performance:** `RyftTests/PerformanceTests` (XCTest, `XCTClockMetric` +
  `XCTMemoryMetric`) decodes 90 days of `DayDetail`, builds and encodes one full
  20 000-record sync page, and decodes cached reads (a `DayDetail`, 50 workouts) in the
  shape the read-model cache stores them. It runs only in `Full`; compare the numbers
  across nightly result bundles.
- **Contract:** `scripts/contract/run.sh` checks out `timkrebs/ryft-platform`'s
  `docs/API.md`. `extract.py` pulls each response example out by its heading
  (the `MAP` table) and expands API.md's shorthand: `…`, `[ X, … ]`, and type
  placeholders, which are filled in from that type's own example. `main.swift` is compiled with
  `Ryft/Networking/Models.swift` (and the `DateParsing.swift` it uses) and decodes every example with the app's decoder
  settings. It runs on PRs that touch `Ryft/Networking/` or `scripts/contract/`, and every
  night, so a platform-side contract change fails here the next morning. To cover a
  new endpoint, add a row to `MAP` and a line to `types` in `main.swift`.

## Signing: `-allowProvisioningUpdates` with the ASC API key

The choice is automatic signing with an App Store Connect API key, not fastlane match:
- The project already uses automatic signing (team `M77SKHKG63`).
- There's no certificates repository or passphrase to maintain, and no Ruby toolchain.
- The app's dependency rule (only `supabase-swift`) stays intact.

No certificate is created or kept on a runner (since run 48015090796, 2026-12-08: archiving with automatic signing
made Xcode create an Apple Development certificate on each runner without one, until the account hit Apple's limit):
1. `xcodebuild archive … CODE_SIGNING_ALLOWED=NO`, no API key: no identity, no profile, no App Store Connect call.
   (Xcode won't ad-hoc sign an iOS target whose entitlements need a profile, so the archive is built unsigned.)
2. `scripts/adhoc-sign-archive.sh` signs the archived bundles ad hoc (`-`, no keychain), inside out, each app and
   extension with the entitlements file its target names in `CODE_SIGN_ENTITLEMENTS`. A new extension fails here
   until it's added to the script (and to `scripts/check-entitlements-signed.py`).
   `check-entitlements-signed.py archive` checks each signature carries every key of its file, with the same value.
3. `xcodebuild -exportArchive` with `-allowProvisioningUpdates`, `-authenticationKeyPath`, `-authenticationKeyID` and
   `-authenticationKeyIssuerID` re-signs with Apple's cloud-managed distribution certificate and App Store profiles,
   keeping the archived entitlements. The archive names no team, so `scripts/ExportOptions.plist` sets `teamID`.
   It exports to a file (`destination: export`), in real runs and dry runs alike.
4. "Check the signed IPA" unpacks that IPA and runs `check-entitlements-signed.py export`. The app
   (`dev.timkrebs.ryft`), the widget (`dev.timkrebs.ryft.RyftWidgets`) and the notification service
   (`dev.timkrebs.ryft.NotificationService`) must all be there, found by bundle ID. `make lint` also fails when either
   extension is missing from the app's Embed Foundation Extensions phase, or when the notification service's bundle ID
   or entitlements file changes (`scripts/check-embedded-extensions.py`).
   Each must carry exactly the expected distribution values: its entitlements file with `aps-environment` production
   (App Group, HealthKit, and Associated Domains or NFC formats only if the file has them), `application-identifier` =
   team + bundle ID, the team from `teamID`, no `get-task-allow`. Each needs an embedded profile for the same
   identifier, and nothing else is allowed besides the keys a distribution profile adds. The step records the IPA's
   SHA-256. Cases: `scripts/test_check_entitlements_signed.py` (part of `make check-entitlements`).
5. "Upload" (not in a dry run) sends that same IPA, after checking its SHA-256 is unchanged, with
   `xcrun altool --upload-app` and the API key (`API_PRIVATE_KEYS_DIR`).

The project's own signing settings (automatic, Apple Development, for Xcode on a Mac) are untouched: the overrides
live only in `_testflight.yml`. `make archive` on a Mac still signs the usual way.

### Dry run

`gh workflow run nightly.yml -R timkrebs/ryft-app --ref main -f dry_run=true` archives, signs and exports exactly
as the nightly does, and runs the same "Check the signed IPA" (above). It never uploads: "Upload", "Distribute"
and "Tag the build" are skipped. Then "Clean up" deletes the IPA. It uses the `internal-testflight` key, `internal-testflight` is limited to `main`, so
dispatch it with `--ref main`. Use it to prove a new runner, or a signing change after merge, before a real build.
"Keychain (diagnosis)" (every run, read-only) prints the user, the launchd session, the default keychain and whether
it's locked.

### Secrets (Settings → Environments → `internal-testflight` and `external-testflight`)

Each environment holds the same three secrets. Configure `external-testflight` with required reviewers,
prevent self-review, and limit deployment to `main`. The reviewer confirms that the build number and
source commit in the candidate job summary match the physical iPhone test record and explicit approval.
Set them with `gh secret set <NAME> --env <environment>` (it prompts for the value).

| Secret | Value |
| --- | --- |
| `ASC_KEY_ID` | Key ID of an App Store Connect **Team** API key with the **Admin** role. The export signs with Apple's cloud-managed distribution certificate, which an App Manager key may not use ("Cloud signing permission error", 2026-10-26) |
| `ASC_ISSUER_ID` | Issuer ID (App Store Connect → Users and Access → Integrations) |
| `ASC_KEY_P8` | The contents of `AuthKey_<id>.p8`, including the BEGIN/END lines |

`Config/Production.xcconfig` (API URL, Supabase URL, publishable key) is committed on purpose,
and `make config` builds the local
xcconfigs from the examples.

### Sentry debug symbols

After archiving and uploading the build, `_testflight.yml` uploads `build/Ryft.xcarchive/dSYMs` to
`ryft-lab-x5/ryft-ios` at `https://de.sentry.io` for symbolication. Both callers inherit secrets. An optional
`SENTRY_AUTH_TOKEN` is exposed only to the upload step. A missing token produces a notice and skips the upload.
The step verifies the pinned `sentry-cli` 3.8.3 via `npx` and waits for Sentry to process the symbols. If the upload cannot complete, distribution continues and CI retains the `sentry-dsyms-<attempt>` artifact for three days.

### App Store Connect setup (once)

1. Apple Developer Program membership, and the app record for `dev.timkrebs.ryft`.
2. Two TestFlight groups:
   - **Internal**: App Store Connect users.
   - **External**: testers by email or public link; it needs Test Information, i.e.
     a beta description, feedback email and privacy URL.
3. The API key above.

## Versions and build numbers

- **Build number** (`CURRENT_PROJECT_VERSION`): the UTC build time,
  `yyyyMMdd.HHmmss` (e.g. `20261020.094512`), from `scripts/build-number.sh`. CI and
  `make archive` use the same script, so the number only goes up whichever side
  uploads: no counter to share, no App Store Connect lookup. App Store Connect compares
  the two parts as integers, and keeping them small avoids tools that choke on a 14-digit
  number. Each uploaded build is tagged `build/<number>`.
- **Marketing version** (`MARKETING_VERSION`): the committed `VERSION` file, passed on
  the xcodebuild command line, so the pbxproj isn't edited. It changes only through a
  release PR, because `main`'s ruleset takes nothing else (a PR, linear history, the checks
  `Lint`, `Build, unit tests, UI smoke` and `PR title`, no bypass):
  1. **Start, on your Mac:** from a clean, up-to-date `main`,
     `make release BUMP=patch|minor|major` (or `make release VERSION=X.Y.Z`).
     `scripts/release.sh` computes the version (it must be above `VERSION`), refuses if the
     tag `vX.Y.Z` or the branch exists, and creates `release/vX.Y.Z` with `VERSION` raised and
     `CHANGELOG.md`'s Unreleased entries moved under `## [X.Y.Z] - <date>`. It pushes the branch
     and opens the PR `release: X.Y.Z` with your `gh` login. `DRY_RUN=1` shows the commit and the
     PR text, then puts `main` back without pushing.
  2. **Checks and merge:** the PR runs the required checks because a person opened it. A PR
     opened by a workflow with `GITHUB_TOKEN` starts no workflows, so its checks would never
     run; that's why the first half stays on your Mac. Merge it like any other PR (squash).
  3. **After the merge:** `release.yml` runs on the push to `main` that changed `VERSION`. It
     refuses a version that isn't a raise (a reverted release PR) and a `vX.Y.Z` tag on another
     commit, tags the merge commit, and calls `_testflight.yml` with the triggering commit SHA for group **Internal**.
     What to Test "RYFT X.Y.Z" plus the commits since the previous `v*` tag. A re-run finds its
     own tag and carries on. The tag push uses `GITHUB_TOKEN`, as the `build/<number>` tags do.
  - It shares the concurrency group `testflight` with the nightly, so it waits for an upload
    in progress.
  - A hotfix from a `release/X.Y` branch isn't covered yet: `release.yml` only watches `main`.
- `make archive` (local) reads `VERSION` and uses the same build-number script.

## TestFlight distribution (`scripts/testflight.py`)

The script uses only the Python standard library; `openssl` signs the ES256 JWT.

- `distribute --build N --group NAME [--notes FILE] [--external]`:
  1. waits until build N has processed (`VALID`, up to 60 min)
  2. sets What to Test in `en-US`
  3. adds the build to the group, except an internal group with "access to all builds": App Store
     Connect adds every build there itself and refuses a manual assignment, so the script logs
     "Internal gets every build automatically" and moves on
  4. with `--external`, submits it for beta review (an existing submission is fine)
- `latest-build` prints the newest processed build number for inventory.
- `validate-external-build N` validates the RYFT build number before an external candidate enters approval.
- `--self-test` checks group assignment and rejects invalid, mismatched or ambiguous build selection offline.

**External release notes.** The candidate job resolves `build/<number>` before approval and gives the
approval job that build number and exact commit. A missing build tag stops the run. Notes list the
commits between the recorded candidate and `testflight-external`. Distribution moves the external
tag to the recorded candidate commit.

## Runbook

- **A nightly didn't arrive:**
  - the `changes` job skips when there were no new commits
  - check the run's "Archive and export", "Check the signed IPA" and "Upload" steps
  - a build stuck in processing times out after 60 min in Distribute
- **External group, first build:** Apple's beta review takes about a day. Later builds
  of the same version usually pass at once.
- **Distribute an approved build externally.** Actions → External TestFlight → Run workflow on
  `main`. Enter the exact build number from the physical test record and provide any release notes.
