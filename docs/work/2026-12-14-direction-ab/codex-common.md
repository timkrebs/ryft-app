# Common rules for every Codex task in package A (read first)

You work in the app repo's `.worktrees/direction-ab` (branch `feat/direction-ab`). Read
`CLAUDE.md` there first. It is an iOS app, Swift 5.10, SwiftUI, iOS 18.6+.

## Hard limits
- **Do not commit, stash, reset, clean or push.** Leave every change uncommitted in the working tree.
- Do not edit `Ryft.xcodeproj/project.pbxproj` (source folders are synchronized, so new files are picked up), `Ryft/Ryft.entitlements`,
  `CHANGELOG.md` or `docs/STATUS.md`.
- Do not touch `../plattform`.
- No attribution lines anywhere.
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData` (this worktree's `build/`). Scratch files go to `build/scratch/`,
  never `/tmp`.
- Simulator: create your own (`xcrun simctl create "RYFT Codex A" "iPhone 17 Pro"` or any installed iPhone runtime 27.x) and use
  it by UDID. Never `pkill` xcodebuild, xctest or Simulator; kill only your own PIDs. Delete your simulator at the end.
- `Ryft/Direction/` is views on plain inputs and action closures with **no app types** (`DirectionIsolationTests` enforces it).
  Only `Ryft/DirectionLive/` maps `AppState`, `ScreenModels`, `AuthService`, `OnboardingCoordinator` and the profile/settings
  models to those inputs, and actions to the existing write paths. Nothing in `DirectionLive/` calls `APIClient`, `PlatformAPI`
  or `HealthKitManager` directly. No new network path, no new upload path, no new `UserDefaults` key for account data.
- Direction keeps **no account state**: no `@State`/`@StateObject`/stored property in `DirectionLive/` that holds an account's
  values. View data is rebuilt from the models on every render. Editing drafts (a text field being typed) may live in
  `@State` only inside a view that is keyed by `AccountBinding(env)` (so an account switch discards it).
- With `app.design_direction` off, the app must render and behave exactly as before. Change shared code (`RyftApp.swift`,
  `AppRootContent`) only by adding an injection point whose default is today's view.
- Strings: every new user-facing string has English and German, in the catalog the file already uses (`Direction.xcstrings`
  for `Ryft/Direction/`, `Localizable.xcstrings` elsewhere). **Edit `.xcstrings` files surgically** (add keys in place; never
  re-serialise or reformat the whole catalog). Units (ms, bpm, kcal, min) never upper-case. Reuse the current flow's existing
  English and German copy where the step exists today.
- Icon buttons 44 pt, chips and text links a 44 pt hit area, VoiceOver labels that name the value.

## Traps that have cost red CI runs
1. Every presentation (sheet, cover, popover) ends its content with `presentedRoot()`. `PresentedRootTests` scans `Ryft/`.
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(...)`, `reduceMotion ? nil : ...`), or
   `ReduceMotionScanTests` fails. No bare `withAnimation { }`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. Run `make style`.
4. A warning is an error on CI: build for testing with `RYFT_STRICT_WARNINGS=YES`.
5. A new entitlement key goes on the allow-list (`make lint`). Don't add any.
6. A type the contract models use must compile in the models-only build (`make lint` runs `scripts/contract/run.sh --typecheck`).
7. A test that pins a count (notification categories, flags, strings) changes with the feature. Search the tests for the old number.
8. Run every test you write on the simulator.
9. Every user-facing string has English and German (`make lint` runs `lint-strings.py`).
10. No wall clock in a test. Use the mock's frozen day / `TestClock`.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Both toolchains compile the app (Swift 6.2 on Xcode 26 and Xcode 27): no reliance on a struct's synthesized memberwise init
    differences or brand-new syntax.
13. A hosted test that raises the keyboard owns it (check the window is key and the field is first responder before measuring).

## Review classes (read your own diff against these before you finish)
1. Consent and withdrawal: the consent in force is checked when health data leaves the phone, not when the screen opened.
   Withdrawal stops queued and in-flight writes, survives sign-out and sign-in; a later grant doesn't replay what was refused.
2. Stale state: an older answer never overwrites newer state.
3. Account switch: after sign-out or another sign-in nothing of the previous account is sent, shown or notified.
4. Once only: push registration/deregistration and deletion have a single-use claim; a relaunch doesn't repeat them.
5. Offline queue: a 403/404/Retry-After neither stalls the outbox nor drops a newer local edit.
6. Failure paths: a failed read, deletion or settings write keeps the user's answer and says so.
7. Flags: an absent flag is off; a flag never hides deletion, withdrawal or opt-out.
8. Logs: no account ID, health route or device path in breadcrumbs, logs or analytics.
10. What the user reads: copy matches the state; German complete; 44 pt controls; VoiceOver names the value.

## Gate you run yourself before you finish (fix until green, in this task)
- `make lint` and `make style` (fix what they report; `make format` may help, but check its diff is only your files).
- `xcodebuild build-for-testing -project Ryft.xcodeproj -scheme Ryft -destination id=<your sim> -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
  (read `Makefile` and `docs/CI.md` for the exact scheme/test-plan flags CI uses).
- `test-without-building` with `-only-testing:` for `PresentedRootTests`, `ReduceMotionScanTests`, every Direction test class
  (`RyftTests/Direction/`), every test class whose subject you touched, and the tests you added.

## Return
Under 400 words: files changed (grouped), each review class with the test that covers it (or why not applicable), steps the
current flow has that Direction lacked and that you built from Direction components, the last line of each gate command, and
anything you could not do.
