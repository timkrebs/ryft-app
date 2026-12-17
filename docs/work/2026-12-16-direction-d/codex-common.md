# Codex common rules for Direction package D (read this first, every task)

You work in `app/.worktrees/direction-d`, branch `feat/direction-d`, from `origin/main` `c1d981ff`.
- **Never commit, stash, reset, checkout or clean.** The tree holds uncommitted work that goes to the owner's iPhone
  first. Edit only the files your task needs.
- Read `CLAUDE.md` and `.claude/skills/ryft-app-conventions` if present:
  - `Ryft/Direction/` holds views on plain inputs and closures, with no app types.
  - `Ryft/DirectionLive/` maps `AppState` and the models to them, and actions to the **existing** write paths. There is
    no second network stack, no direct `APIClient` call from a view, and no account state in Direction.
  - Tokens and components come only from `Ryft/Direction/Design` and `Ryft/Direction/Components`.
  - Every view has a `#Preview` with mock data.
- **Don't touch** what other sessions own:
  - Today (`Ryft/Direction/Screens/Today/` except `DirectionWhatsNewSheet.swift`);
  - Train, the onboarding, the sync status line, the catch-up banner and pull to refresh;
  - check-in, journal, the no-device screens, and the Profile pages Training (`138:1338`) and Journal (`138:1374`).
- If your task needs a change in one of those areas, list it in your report instead.
- **The contract:** read it only with `git -C ../../../plattform show origin/main:docs/API.md`, and `SCORING.md` the
  same way. Quote line numbers. Never pull or check out in `plattform/`.
- **Builds:**
  - Every `xcodebuild` passes `-derivedDataPath build/DerivedData`.
  - Scratch files go in `build/scratch/`, never in `/tmp`.
  - Only **one Xcode build at a time runs on this Mac.** Before each `xcodebuild`, run `pgrep -x xcodebuild`. If one is
    running, do other work (reading, writing code or tests) and check again later. Never wait in a `sleep` loop.
- **Strings:**
  - The Direction string catalog (`Ryft/Direction/Resources/Direction.xcstrings`) gets the English source and the German
    translation for every new key.
  - Reuse existing keys wherever the frame's text already exists (search the catalog first).
  - Never re-serialise a whole `.xcstrings` file. Add entries in the file's existing formatting, then check
    `git diff --stat` on the catalog: only your keys may change.
- **Figma:**
  - The file is `MAChpyOXAIV6loMbRtzZx4`. Saved reads of every frame in this package are under
    `docs/work/2026-12-12-direction-ui/figma/frames/<node with - for :>.{png,tsx,md,interactions.md}`. Use those first.
  - Call Figma (`get_design_context`, `get_screenshot`, `get_interaction_context`) only for a frame or component that has
    no saved read. Log each call as a row in `figma/calls.md`, and run at most two at once.
- **The owner's rule (2026-12-15): "Halte dich bitte 1:1 an das Figma Design".**
  - Build each screen exactly as its frame: layout, copy, sizes, components and flow.
  - Add no rows, labels, footnotes, cards or screens.
  - There are two exceptions: (1) a state the law requires; (2) a rare-case screen Figma doesn't draw, such as an error,
    built from the nearest frame's components.
  - Name every exception in your report.
- **Correct data.**
  - Figma's numbers are sample data. Show what the API or the existing model serves.
  - A value that isn't served shows the honest state ("—", hidden or "Nothing yet"), never a sample number.
  - For each value you show, name its source (the model property, and the API field with its `API.md` line).
- **Interactions:** build every tap target, transition and sheet in the frame's `.interactions.md`. Reduce Motion
  replaces movement.
- **Simulator:** `RYFT direction-d`, id `FA3188D7-A9CE-47BD-9F32-7FC1260D569A` (iPhone 17 Pro, iOS 27.2, booted). Use
  only this one, and never `pkill` simulators or xcodebuild.
- **No git attribution lines anywhere.** You don't commit anyway.

## Traps (each one has cost a red CI run)
1. Every presentation ends its content with `presentedRoot()` (sheet, cover, popover). `PresentedRootTests` scans for
   it. The Direction modifier `directionPresented()` may already wrap it; check.
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`).
   A bare `withAnimation { }` fails `ReduceMotionScanTests`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. Run `make style`.
4. A warning is an error on CI. Build for testing with `RYFT_STRICT_WARNINGS=YES`.
5. A new entitlement key goes on the allow-list. None is expected here.
6. A type the contract models use must compile in the models-only build. `make lint` runs
   `scripts/contract/run.sh --typecheck`.
7. A test that pins a count changes with the feature (strings, flags, rows). Search the tests for the old number.
8. Run every test you write, on the simulator.
9. Every user-facing string has English and German (`make lint`).
10. No wall clock in a test: use the mock's frozen day or `TestClock`.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Both toolchains compile the app (Swift 6.2 on Xcode 26, and Xcode 27): no memberwise-init tricks or brand-new
    syntax. Inputs keep explicit inits.
13. A hosted test that raises the keyboard owns it: check that your window is key and your field is first responder.

## Review classes (check your own diff against them before you finish)
1. Consent is checked when data leaves the phone.
2. An older answer never overwrites a newer one.
3. An account switch leaks nothing.
4. A call that costs money or discloses data happens once only.
5. A refused or deferred answer neither stalls the queue nor drops a newer edit.
6. A failure path keeps the user's answer.
7. An absent or unknown flag is off, and a flag that hides a feature never hides its deletion, withdrawal or opt-out.
8. No IDs, routes or health data reach logs.
9. Version numbers come from the head architect.
10. The copy matches the state, the German is complete, controls are 44 pt and VoiceOver names the value.

For each class that applies, write a test that fails without your change.

## Update (lead, 2026-12-16 19:45): your sandbox can't reach CoreSimulator
- **Don't run xcodebuild against a simulator, and don't take captures.** The lead runs the build, the tests and the
  captures, and sends failures back.
- Your gate: `make lint`, `make style`, and the swiftc typecheck scripts you keep in `build/scratch/`.
- In your sandbox, `make lint` stops early at `check-auth-entry`. Also run the checks after it yourself:
  `python3 scripts/check-rounding.py`, `python3 scripts/check-accent-use.py`, `python3 scripts/lint-strings.py` (or
  whatever `make -n lint` lists after `check-auth-entry`). D2 broke `check-rounding` with `.number.locale(…)`; use
  `DirectionDetailFormat.integer` or `.served(digits:)`.
- Keep each task under 15 minutes of work. A task over 20 minutes loses its runner.
- The sections below about xcodebuild and captures are kept for reference only.

## Gate you run before you finish (one build, then tests)
- `make lint` and `make style`. Both must pass; quote their last lines.
- Build for testing (check `pgrep -x xcodebuild` first):
  `xcodebuild build-for-testing -project Ryft.xcodeproj -scheme Ryft -destination 'platform=iOS Simulator,id=FA3188D7-A9CE-47BD-9F32-7FC1260D569A' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
- Then `test-without-building` with the same destination and derived data path, and `-only-testing:` for:
  - the test classes you touched;
  - your new tests;
  - `RyftTests/PresentedRootTests` and `RyftTests/ReduceMotionScanTests`.
- If something fails, fix it and rerun in this same task.
- **Captures:** for each frame you built, take a simulator capture in EN and DE and save it as
  `docs/work/2026-12-16-direction-d/shots/<node>-<en|de>.png`. Use the existing Direction scenario or launch arguments
  (see `scripts/direction-shots.sh` and the `direction-live-shots` make target). Then compare each capture with the
  frame PNG and fix what differs.

## Return
A short report covering:
- the files you changed;
- the tests you added (name → what fails without the change);
- the gate's last lines;
- the captures and, per frame, "matches" or the exception with its reason;
- per interaction, built or not;
- per value, its source;
- the Figma calls you made;
- anything you could not do, and why.
