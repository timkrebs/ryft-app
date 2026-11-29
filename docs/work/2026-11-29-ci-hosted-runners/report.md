# iOS CI on GitHub's free macOS runners: stopped by the stop rule

Brief: move `ios.yml`'s macOS jobs (and CodeQL, TestFlight) off the self-hosted Mac onto a **free** standard
GitHub-hosted macOS runner, if one has Xcode 27.2 (27B52, `.xcode-version`). Otherwise don't switch, and report the
options with numbers.

**Result: no free standard image has Xcode 27.2, or any Xcode 27, so nothing was switched.** No PR was opened. The
branch `ci/hosted-macos-runner` holds only the probes and this report.

## What the free images have (probe runs 46284279190, 46284973985, 46286059514; 2026-11-29)

| Label | Image | Xcodes | Machine |
| --- | --- | --- | --- |
| `macos-latest` | `macos-26-arm64` 20261123.0526.1 (= `macos-26`) | 26.0.1, 26.1.1, 26.2, 26.3, 26.4.1, 26.5, **26.6 (17F113, newest, default)** | macOS 26.7.2, 3 cores, 7 GB |
| `macos-26` | same | same | same |
| `macos-15` | `macos-15-arm64` 20261123.0558.1 | 16.0–16.4, 26.0.1–26.3 (default 16.4) | arm64 |
| `macos-27` | — | no runner picked it up in 6 min (the other three started within seconds); cancelled. Not a standard label today. | — |

On `macos-26`, Xcode 26.6's newest simulator runtime is **iOS 26.5** (`ci-simulator.sh` created its device there).

Xcode 27.2 exists only on the **`xcode-27` larger runner** (`xcode-27-arm64` 20261123.0387.2, macOS 27.0.1,
`/Applications/Xcode_27.2.app`). Larger runners are billed even for public repositories.

## Option A: the `ios.yml` jobs back on `xcode-27` (paid)

Measured minutes per run (job start → end; billing rounds each job up to the minute):

| Where | Test job | Lint | Contract | Per run |
| --- | --- | --- | --- | --- |
| `xcode-27`, 2026-10-23/24 (runs 39942572737, 40064274401, 40084372040) | 19–32 min | 0.4 min | 0.5 min (when it runs) | **~20–34 billed min** |
| Self-hosted Mac today (run 46277965011) | 39 min (build 3.6, Unit 18.4, UI smoke 16.2) | 0.3 | 0.4 | 40 min (under agent load) |

The test suite has grown since October (3,300+ unit tests), so plan on **~32 billed minutes per run** on `xcode-27`.

Cost at ~16 runs/day: 16 × 32 ≈ **510 min/day ≈ 15,400 min/month**.
- At **$0.16/min** (GitHub's list price for the 5-core arm64 M2 Pro larger runner, as last published; I couldn't fetch
  the pricing page from this session, so check Settings → Billing → Actions or the runner's size first): **≈ $82/day,
  ≈ $2,450/month**.
- At any rate *r* $/min: ≈ 15,400 × *r* per month.

`nightly.yml`'s TestFlight upload already runs on `xcode-27` and costs about 16 min per build (run 46242413161), so
**≈ 480 min/month** is being paid today. CodeQL adds ~5 min/week.

## Option B: `.xcode-version` → 26.6 on the free `macos-26` (free, but a code project)

Measured on `macos-26` with `DEVELOPER_DIR=/Applications/Xcode_26.6.app`:
- `make lint` and `make style`: pass.
- `build-for-testing` **fails**:
  1. `NutritionDiaryModel.swift:263/264/270`, `NutritionOverviewModel.swift:34`: "'NutritionReadCache' initializer is
     inaccessible due to 'private' protection level". Swift 6.2 makes the memberwise init private when any stored
     property is private (`private var entries = [:]`, even with a default); Xcode 27's Swift doesn't. Fix: an
     explicit `init(lifetime:capacity:)`.
  2. With that patched: `RyftApp.swift:345:24`: "the compiler is unable to type-check this expression in reasonable
     time" (a SwiftUI body). There may be more behind it; the probe stopped at the first failing batch.
- Build time to the failure point: about 4–6 min on 3 cores (the Mac takes 3.6 min for the whole build).
- **Even if it compiled:** CI would test on iOS 26.5 while the app is developed, tested and shipped on Xcode 27.2 /
  iOS 27.2. Many tests are calibrated on 27.2: `#available(iOS 27, *)` branches in `PresentedRootTests`,
  `ReadModelContextFactsTests` and `TrainStoreWipeTests`; pixel and render tolerances measured on 27.2
  (`OrbitGaugeBandRenderTests`, `NocturneGateComponentsTests`); and the hosted layout tests. A green CI would no longer
  prove the shipped toolchain, and TestFlight would still need `xcode-27`.

## Option C: wait for GitHub

Once GitHub ships Xcode 27 on a standard image (a `macos-27` label, or Xcode 27 added to `macos-26`), re-run this brief.
`scripts/select-xcode.sh` already finds `Xcode_27.2.app` on GitHub's images, so the switch is a `runs-on` change plus
the concurrency/timeout work in the brief.

## CodeQL is red for another reason

The weekly CodeQL job already runs on `xcode-27`, and today it found Xcode 27.2. The "not on this runner" text in its
log is only the setup script's source. It fails at `xcodebuild build`: SwiftPM's manifest sandbox
(`/usr/bin/sandbox-exec … supabase-swift-manifest`) dies with "Bad CPU type in executable (86)" under the CodeQL
tracer. Moving runners won't fix it. A likely fix, untested: resolve packages (`xcodebuild -resolvePackageDependencies`)
before `codeql-action/init`, so the manifest build isn't traced. That needs its own small PR.

## Recommendation

Keep the self-hosted Mac for `ios.yml` until a free image has Xcode 27, unless ~$2.5k/month (Option A, at list price)
is acceptable. Option B trades a correct toolchain for free minutes and needs source changes first. Not recommended.
