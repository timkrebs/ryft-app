# Codex common rules for Direction round 4 (read this first, every task)

You work in `app/.worktrees/direction-ab`, branch `feat/direction-ab`.
- The tree holds uncommitted work that is on the owner's iPhone. **Never commit, stash, reset, checkout or clean.**
  Edit only the files your task needs.
- Read `CLAUDE.md` and the `ryft-app-conventions` rules it implies: `Ryft/Direction/` holds views on plain inputs and
  closures with no app types; `Ryft/DirectionLive/` maps `AppState` and models to them. Tokens and components come only from
  `Ryft/Direction/Design` and `Ryft/Direction/Components`. Every view has a `#Preview` with mock data.
- **Don't touch** the Today sync status line, the catch-up banner or pull to refresh (another session owns them).
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go in `build/scratch/`, never `/tmp`.
- Strings: the Direction string catalog gets the English source and the German translation for every new key. Never
  re-serialise a whole `.xcstrings` file. Add entries in the file's existing formatting, and check `git diff --stat` on the
  catalog: only your keys may change.
- Figma file `MAChpyOXAIV6loMbRtzZx4`. For each frame you build from: `get_design_context`, `get_screenshot` and
  `get_interaction_context`. Save them under `docs/work/2026-12-12-direction-ui/figma/frames/<node with - for :>.{tsx,md,png}`
  as the existing files do. Append one row per call to `docs/work/2026-12-12-direction-ui/figma/calls.md` in its format,
  and add or update the frame's row in `figma/frames.md`. Run at most two Figma calls at once.
- **The owner's rule (2026-12-15): "Halte dich bitte 1:1 an das Figma Design".** Build each screen exactly as its frame:
  layout, copy, sizes, components, flow. No added rows, labels, footnotes, cards or screens. The only exceptions:
  (1) a state the law requires (a consent box starts unticked); (2) a screen Figma doesn't draw, shown only in a rare
  case, built from the nearest frame's components. Name every exception in your report.
- Simulator: `RYFT direction ab4`, id `E2F6A77E-EEE4-4154-ADDE-B79B2F75438C` (iOS 27.2, already booted). Use only this one.
- No git attribution lines anywhere; you don't commit anyway.

## Traps (each one has cost a red CI run)
1. Every presentation ends its content with `presentedRoot()` (sheet, cover, popover). `PresentedRootTests` scans for it.
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`). A bare
   `withAnimation { }` fails `ReduceMotionScanTests`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. Run `make style`.
4. A warning is an error on CI. Build for testing with `RYFT_STRICT_WARNINGS=YES`.
5. A new entitlement key goes on the allow-list (none expected here).
6. A type the contract models use must compile in the models-only build (`make lint` runs `scripts/contract/run.sh --typecheck`).
7. A test that pins a count changes with the feature (strings, flags). Search the tests for the old number.
8. Run every test you write, on the simulator.
9. Every user-facing string has English and German (`make lint`).
10. No wall clock in a test: use the mock's frozen day.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Both toolchains (Swift 6.2 on Xcode 26, and Xcode 27) compile the app: no memberwise-init tricks or brand-new syntax.
13. A hosted test that raises the keyboard owns it: check that your window is key and your field is first responder.

## Review classes (check your own diff against them before you finish)
1 consent checked when data leaves; 2 an older answer never overwrites a newer one; 3 an account switch leaks nothing;
4 a costly or disclosing call happens once only; 5 a refused or deferred answer neither stalls the queue nor drops a newer edit;
6 failure paths keep the user's answer; 7 an absent or unknown flag is off; 8 no IDs, routes or health data in logs;
9 version numbers come from the head architect; 10 the copy matches the state, German is complete, controls are 44 pt and
VoiceOver names the value. For each class that applies, write a test that fails without your change.

## Gate you run before you finish
- `make lint` and `make style` (both must pass; quote their last lines)
- build for testing: `xcodebuild build-for-testing -project Ryft.xcodeproj -scheme Ryft -destination 'platform=iOS Simulator,id=E2F6A77E-EEE4-4154-ADDE-B79B2F75438C' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
- `test-without-building` with `-only-testing:` for the classes you touched, your new tests, `RyftTests/PresentedRootTests`
  and `RyftTests/ReduceMotionScanTests`
- If something fails, fix it and rerun in this same task.

## Return
A short report: files changed, tests added (name → what fails without the change), the gate's last lines, simulator
captures you saved (path), Figma calls made, anything you could not do and why.
