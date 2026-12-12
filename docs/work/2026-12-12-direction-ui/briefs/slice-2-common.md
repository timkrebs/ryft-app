# Slice 2 · rules for every Codex task (read first)

You write SwiftUI components for the RYFT "Direction" prototype in the worktree
`/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-ui` (branch `feat/direction-ui`). All paths are relative
to it. You are the only writer while your task runs. The lead verifies your work with the gate and commits it.

## Read
- `docs/work/2026-12-12-direction-ui/plan.md`: "Rules for every slice" and "Slice 2 · Components" (the acceptance
  criteria).
- `owner-prompt.md`, `decisions.md` (D-L5, D-L6, D-L7, D-L9, D-L11, D-L21, D-L22, D-L27 in particular) and `handover.md` §1, §2, §4.
- `slice-1-interfaces.md`: the tokens, type, icons and effects you build on. Use them; don't redefine them.
- `figma/components.md` and your family's `figma/components/<slug>.tsx` and `.md`. Every value (size, padding, radius,
  colour, type style, stroke, opacity) comes from those reads. Never eyeball a value. A value that has no token yet is
  added to `Ryft/Direction/Design/` as a named token (never as a literal in a component), with the Figma node it came from.
- `figma/components/<slug>.png` is the component's Figma screenshot (1x), where it exists. Look at it.

## Hard rules
- **Writes** only in `Ryft/Direction/**`, `RyftTests/Direction/**`, `scripts/direction-*`, `Makefile` (only the
  `direction-*` targets) and `docs/work/2026-12-12-direction-ui/`. Nothing else.
- **No git writes**: no commit, stash, checkout, reset, add or push.
- **No attribution lines** anywhere ("Generated with …", Co-Authored-By, session lines).
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go in `build/scratch/`, never `/tmp`.
- Every Swift file under `Ryft/Direction/` is wrapped whole in `#if DEBUG … #endif` (after leading comments). Every type
  is prefixed `Direction`. Swift 5.10 language mode, iOS 18.6+. The code must also compile with Swift 6.2 (Xcode 26),
  so use nothing new in syntax. Don't use APIs newer than iOS 18.6 without an `if #available` and a fallback.
- **Isolation (T4).** Nothing in `Ryft/Direction/` names an app type (anything declared in `Ryft/` outside
  `Ryft/Direction/`) or calls an app extension member, except `served(digits:)` and `servedPrecision(_:)`. None of:
  `URLSession`, `URLRequest`, `URLProtocol`, `AsyncImage`, `NWPathMonitor`, `UNUserNotificationCenter`,
  `registerForRemoteNotifications`, `BGTaskScheduler`, `WidgetCenter`, `HKHealthStore`, `SecItem`, `ModelContainer`,
  `UIPasteboard`, `UIApplication.shared`, `openURL`, `Link(`, `ShareLink`, `@SceneStorage`, `@AppStorage`,
  `UserDefaults`, `FileManager`, `.onOpenURL`, `.backgroundTask(`, `Task.detached`, `extension UIWindow`,
  `Image(systemName:`, `UIImage(systemName:`, `systemImage:`, `print(`, `NSLog(`, `AuthenticationServices`. Imports
  only `SwiftUI`, `Foundation`, `UIKit`, `Charts`, `Observation`, `CoreGraphics` and `os` (Logger only). Icons come
  from `DirectionIconView` / `DirectionGlyph` only; there are no SF Symbols.
- **Literals.** Colours and font sizes as literals only under `Ryft/Direction/Design/` (`DirectionLiteralScanTests`).
  Text only through `directionText(_:)`.
- **Strings.** Components take their text as parameters (`LocalizedStringKey` or `String`). Previews and fixtures use
  keys of the `Direction` table (`Ryft/Direction/Resources/Direction.xcstrings`, `tableName: "Direction"`); verbatim
  text is allowed only in `Ryft/Direction/Controls/` (T5). Don't add keys to `Localizable.xcstrings`, and don't edit
  `strings.json` (the owner's export) or `Direction.xcstrings` by hand. If a component needs a string the table lacks
  (an accessibility label, for example), use the closest existing key and list the missing one in your report.
- **Numbers**: doubles through `served(digits:)` / `servedPrecision(_:)`, integers through `formatted()`
  (`check-rounding.py`).
- **Spelling the gates obey**: no `.preferredColorScheme(.light)` and no `scheme: .light` (use
  `DirectionTheme.colorScheme`), no `#Preview("… · light")` or `"· de"` names, no `.accentColor`, `.teal` or
  `Color("Accent")`. No type or member named `…CircleButton`, `ScoreRing`, `MetricTile`, `ZoneBar` or `MetricGauge`
  without `Direction` directly in front.

## Every component
- Named as in handover §4 with the `Direction` prefix, in `Ryft/Direction/Components/<Family>/`.
- Has a `#Preview` in light (`DirectionTheme.colorScheme`) with fixture data, showing every variant.
- Every ring, dial, chart, instrument and icon button has a VoiceOver label (and a value where it shows one). Decorative
  icons are hidden from VoiceOver.
- Every tappable element has a 44 × 44 pt hit area, even when it is drawn smaller (`contentShape` plus a frame).
- Honours Reduce Motion (`@Environment(\.accessibilityReduceMotion)`, `reduceMotion ? nil : …`).
- Scales with Dynamic Type: text uses `directionText`, and every height that holds text is a `minHeight`, never a fixed
  height. Fixed sizes are fine for non-text shapes (rings, dots, tracks).
- Matches its Figma read within 1 pt and in exact colour.

## Traps (from the app's CI history)
1. Every presentation (sheet, cover, popover) ends its content with `.directionPresented()` (`DirectionPresentedRootTests`).
2. Every animation respects Reduce Motion: `reduceMotion ? nil : …`, `.contentTransition(reduceMotion ? .identity : …)`.
   No bare `withAnimation {}`; no `phaseAnimator`, `keyframeAnimator` or `TimelineView(.animation)`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no force unwrap, no extra blank lines. `make style` must pass.
4. A warning is an error: build with `RYFT_STRICT_WARNINGS=YES`.
5. Don't add entitlement keys.
6. Don't touch `Networking/` (the models-only build).
7. A test that pins a count changes with the feature (`DirectionLiteralScanTests`, string counts, icon counts).
8. Every test you write must be run. Your sandbox can't reach the simulator, so the lead runs them: list each new
   test's identifier in your report.
10. No wall clock in a test, and none in a preview: use fixed dates and values.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Nothing that compiles differently on Xcode 26 (Swift 6.2), such as a struct's memberwise init with defaults across
    files: write explicit inits for public-facing component structs.
13. A hosted test that raises the keyboard owns it (check that its window is key and its field is first responder).

## Review classes for this branch
Applicable:
- **3 account switch**: the prototype never touches the account. Components hold no account data.
- **7 flags and config**: components read no flag and no defaults; nothing writes `UserDefaults`.
- **8 secrets and logs**: no logging in components, unless it goes through `DirectionLog` with no value, path or ID.
- **10 what the user reads**: copy from the `Direction` table only, German complete, 44 pt targets, VoiceOver names
  the value, deltas and states in Carbon with a 6 pt state dot (D-L6), never coloured small text.

Not applicable: 1, 2, 4, 5, 6 and 9, because no data leaves the phone and nothing is queued.

Before you report, read your own `git diff` against each applicable class and the traps, and fix what you find.

## Your gate (run each, in this order, and fix until all pass)
1. `make style` (run `make format` first if it fails only on formatting).
2. `make lint`
3. `xcodebuild build-for-testing -scheme Ryft -testPlan Unit -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES 2>&1 | tail -5`

If a step is refused or can't run in your sandbox, say so with the exact message. Don't skip it silently.

## Report (your final message, under 400 words)
- The files you created or changed.
- The components built, with their Swift names, and per component any value you couldn't take from the read.
- Decisions the plan didn't fix, with the reason (the lead records them in `decisions.md`).
- The new tests' identifiers.
- The last line of each gate step.
- Each applicable review class: what you checked, and what you fixed.
