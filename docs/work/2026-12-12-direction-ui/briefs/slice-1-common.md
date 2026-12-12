# Slice 1 · rules for every writer (read first)

You are one of four writers working **at the same time** in the worktree
`/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-ui` (branch `feat/direction-ui`). The main checkout
(`/Users/tim.krebs/Development/Projects/ryft/app`) is never touched.

## Read
- `docs/work/2026-12-12-direction-ui/slice-1-interfaces.md`: **binding names, and which files are yours.** Never write a
  file another writer owns. If you need a type another writer owns and it doesn't exist yet, wait and re-check it, or
  build without that part; never create it yourself.
- `owner-prompt.md` (source of truth), `plan.md` → "Rules for every slice" and "Slice 1", `entry.md` (the launch design,
  §2–§4), `decisions.md`, `handover.md` §0–§4, `figma/tokens.md`, `figma/type.md`, `figma/effects.md`. All of these are in
  `docs/work/2026-12-12-direction-ui/`.

## Hard rules
- **No git writes**: no commit, stash, checkout, reset, add or push. The lead commits.
- **No attribution lines** anywhere ("Generated with …", Co-Authored-By, session lines).
- Every `xcodebuild` passes the `-derivedDataPath` your brief names. Scratch files go to `build/scratch/`, never `/tmp`.
- Every Swift file under `Ryft/Direction/` is wrapped whole in `#if DEBUG … #endif` (after leading comments), and
  every type is prefixed `Direction`. Swift 5.10 language mode, iOS 18.6+; the code must also compile with Swift 6.2
  (Xcode 26), so use nothing new in syntax.
- Nothing in `Ryft/Direction/` names an app type (anything declared in `Ryft/` outside `Ryft/Direction/`), calls an
  app extension member (except `served(digits:)` / `servedPrecision(_:)`), or uses any of: `URLSession`, `URLRequest`,
  `URLProtocol`, `AsyncImage`, `NWPathMonitor`, `UNUserNotificationCenter`, `registerForRemoteNotifications`,
  `BGTaskScheduler`, `WidgetCenter`, `HKHealthStore`, `SecItem`, `ModelContainer`, `UIPasteboard`, `UIApplication.shared`,
  `openURL`, `Link(`, `ShareLink`, `@SceneStorage`, `@AppStorage`, `UserDefaults(suiteName:`, `removePersistentDomain`,
  `setPersistentDomain`, `group.dev.timkrebs.ryft`, `FileManager`, `.onOpenURL`, `.backgroundTask(`, `Task.detached`,
  `extension UIWindow`, `Image(systemName:`, `UIImage(systemName:`, `systemImage:`, `print(`, `NSLog(`. Imports only
  `SwiftUI`, `Foundation`, `UIKit`, `Charts`, `Observation`, `CoreGraphics`, `os` (Logger only).
- Colours and font sizes as literals only under `Ryft/Direction/Design/`.
- `UserDefaults` is named only in `Ryft/Direction/Launch/DirectionDefaults.swift`. No defaults write from an `init`, a
  property initialiser or `onAppear`: only from a user's action.
- The prototype obeys these gates by spelling: no `.preferredColorScheme(.light)` and no `scheme: .light` (use
  `DirectionTheme.colorScheme`), no `#Preview("… · light")` or `"· de"` names, no `.accentColor`, `.teal` or
  `Color("Accent")`; no type or member named `…CircleButton`, `ScoreRing`, `MetricTile`, `ZoneBar` or `MetricGauge`
  without the `Direction` prefix directly in front.

## Traps (from the app's CI history)
1. Every presentation (sheet, cover, popover) ends its content with `.directionPresented()` in `Ryft/Direction/`.
2. Every animation respects Reduce Motion: `reduceMotion ? nil : …`, `.contentTransition(reduceMotion ? .identity : …)`.
   No bare `withAnimation {}`, no `phaseAnimator`, `keyframeAnimator` or `TimelineView(.animation)`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. `make style` must pass.
4. A warning is an error: build with `RYFT_STRICT_WARNINGS=YES`.
6. A type the contract models use must compile in the models-only build (not relevant unless you touch `Networking/`;
   you must not).
7. A test that pins a count changes with the feature.
8. Run every test you write.
10. No wall clock in a test.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
13. A hosted test that raises the keyboard owns it.

## Review classes that apply to this branch
3 account switch (the prototype never touches the account), 7 flags and config (the Debug switch: an absent value
follows the documented default, and turning it off never deletes or sends anything), 8 secrets and logs (Direction logs
only under `DirectionLog.subsystem`, never a path, an account ID or a health value), 10 what the user reads (copy,
German, 44 pt targets, VoiceOver). 1, 2, 4, 5, 6 and 9 do not apply: no data leaves the phone and nothing is queued.
Before you report, read your own diff against these classes.

## Report (your final message)
- Every file you created or changed.
- Every decision you made that `slice-1-interfaces.md`, `entry.md` or `plan.md` didn't fix, with the reason (the lead
  records them in `decisions.md`).
- Every command you ran to verify, with its last line.
- What is open, and any command that was refused.
