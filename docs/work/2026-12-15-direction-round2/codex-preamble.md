# Codex preamble: read this first, every task

You work in the worktree `.worktrees/direction-ab` (branch `feat/direction-ab`), which has about 134 uncommitted paths
from earlier work. **Don't commit, stash, reset, checkout or clean anything.** Change only what your task names.
`Ryft/Direction/` is views on plain inputs and action closures (no app types). Only `Ryft/DirectionLive/` maps
`AppState` and the models to those inputs. No new upload path, and no `APIClient` call from Direction. Don't add
"Co-Authored-By" or "Generated with" lines anywhere.

## How to check your work (you run these yourself)
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`, and nothing else.
- Before any `xcodebuild test`, run `gh run list --repo timkrebs/ryft-app --status in_progress --limit 5`. If an iOS
  run is in progress, only build for testing and say which test classes you didn't run.
- Never run the full Unit plan. Run only the test classes you touched (`-only-testing:RyftTests/<Class>`), plus
  `PresentedRootTests` and `ReduceMotionScanTests`.
- Run `make lint` and `make style` and fix what they report. Build for testing with `RYFT_STRICT_WARNINGS=YES`.
- Strings: add EN and DE to the right catalog (`Ryft/Direction/Resources/Direction.xcstrings` for Direction views,
  `Ryft/Resources/Localizable.xcstrings` otherwise). Edit the catalog JSON surgically. Never re-serialise a whole catalog.
  Afterwards `git diff --stat` the catalog: the diff must be only your keys.
- Finally, read your own diff against the review classes below and say, per class, whether it applies and which
  test covers it.

## Traps (what has cost a red CI run)
1. Every presentation (sheet, cover, popover) ends its content with `presentedRoot()` (PresentedRootTests scans `Ryft/`).
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`),
   or its guard is named in `ReduceMotionScanTests`. A bare `withAnimation { }` fails.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. `make style`.
4. A warning is an error on CI (`RYFT_STRICT_WARNINGS=YES`).
5. A new entitlement key goes on the allow-list (`make lint`).
6. A type the contract models use must compile in the models-only build (`sh scripts/contract/run.sh --typecheck`, part of `make lint`).
7. A test that pins a count changes with the feature (flags, strings, categories). Search the tests for the old number.
8. Run the test you wrote, on the simulator.
9. Every user-facing string has EN and DE (`make lint` runs `lint-strings.py`).
10. No wall clock in a test. Use the mock's frozen day or `TestClock`.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Both toolchains compile the app (Swift 6.2 on Xcode 26 and Xcode 27). Avoid new syntax and memberwise-init reliance.
13. A hosted test that raises the keyboard owns it: check that your window is key and your field is first responder.

## Review classes (for each that applies: a test that fails without the fix)
1. Consent and withdrawal: consent checked when health data leaves the phone; withdrawal stops queued writes.
2. Stale state: an older answer never overwrites newer state; test both orders.
3. Account switch: nothing of the previous account is sent, shown or notified after a switch.
4. Once only: a costly/notifying call has a durable single-use claim.
5. Offline queue: 403/404/Retry-After neither stalls the outbox nor drops a newer local edit.
6. Failure paths: a failed read keeps the last good values with an honest label.
7. Flags and config: an unknown or absent flag is off; turning a flag off never deletes or sends.
8. Secrets and logs: no key or DSN in the repo; no health route, account ID or device path in logs.
9. Numbers (migration, policy versions) come from the head architect.
10. What the user reads: the copy matches the state; German complete; 44 pt controls; VoiceOver names the value.
