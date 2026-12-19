# Rules for every Codex task in U3 (read first)

You work in `/Users/tim.krebs/Development/Projects/ryft/app/build/wt-direction-u3` (branch `feat/direction-u3`, based on
U1's branch). Read `CLAUDE.md` and `docs/work/2026-12-19-direction-u3/plan.md`.

**Never** commit, stash, reset, checkout or clean. Leave everything uncommitted. No attribution lines anywhere. Don't edit
`CHANGELOG.md` or `docs/STATUS.md`.

## Figma
File `MAChpyOXAIV6loMbRtzZx4`, section `Missing screens` (226:2126). Read each frame of your ticket yourself
(`get_design_context` and `get_screenshot`; at most two Figma calls at a time). The frame is the spec: layout, sizes,
spacing, colours, type, wording. Build with the Direction tokens and components (`Ryft/Direction/Design`,
`Ryft/Direction/Components`), and never eyeball a value a token has. Save each frame's PNG under
`docs/work/2026-12-19-direction-u3/figma/<node-with-dash>.png`. Figma's numbers are sample data: show what the model has.

## Architecture
- `Ryft/Direction/` = views on plain inputs and closures, with no app types (`DirectionIsolationTests` checks this).
  `Ryft/DirectionLive/` maps the existing models to them. The flag-off path stays byte-for-byte as it is.
- Reuse the existing models and write paths 1:1 (`ImportFlowModel`, `ImportCoordinator`, `HydrationScanCoordinator`,
  `HydrationStore`, `NFCTagWriter`, …). No new rules, no new network calls (except item 8's export call in slice B).
- Keep the entries as they work today (Profile → data, an opened file, a sticker). Draw no new entry.
- Don't change consent flows, consent or privacy texts, or flags (except where your ticket names it).
- Every new view: `#Preview` with mock data; Dynamic Type grows heights; 44 pt hit areas; VoiceOver labels.
- Look at how U1 built the workout in Direction (`Ryft/Direction/Screens/Workout/`, `Ryft/DirectionLive/DirectionLiveWorkout*.swift`)
  and follow that pattern. U2's uncommitted `DirectionConfirmSheet`
  (`/Users/tim.krebs/Development/Projects/ryft/app/build/wt-direction-u2/Ryft/Direction/Components/Controls/DirectionConfirmSheet.swift`,
  read only) shows the confirm-sheet pattern; it isn't on this base. Build this package's own sheet in this package's
  own files, and don't edit files in the U2 worktree.

## Traps (each has made CI red)
1. Every presentation ends its content with `presentedRoot()` (PresentedRootTests).
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`), or
   ReduceMotionScanTests fails. No bare `withAnimation {}`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. Run `make style`.
4. Warnings are errors: build with `RYFT_STRICT_WARNINGS=YES`.
5. A new entitlement key goes on the allow-list (you shouldn't need one).
6. Types used by contract models must compile in the models-only build (`make lint`).
7. A test that pins a count (strings, flags, routes) changes with the feature: search the tests for the old number.
8. Run every test you write on the simulator.
9. Every user-facing string: English source + German translation in the right catalog (`make lint`). Direction strings
   go in `Ryft/Direction/Resources/Direction.xcstrings` the way U1 added them (also `scripts/direction-strings-extra.json`
   / `-formats.json` if the string-table tests ask for it). **Never re-serialise an `.xcstrings` file**: targeted edits
   only, in Xcode's formatting (`"key" : value`), and keep the diff small. Check `git diff --stat` of every catalog.
   Where the old import/scan views already have the frame's wording, reuse their existing keys/translations.
10. No wall clock in a test (use the mock's frozen day). 14. No dependence on the host's time zone or locale.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Code must compile on Xcode 26 (Swift 6.2) and Xcode 27; name any new syntax.
13. A hosted test that raises the keyboard checks that its window is key and its field is first responder.
15. Source-scan tests read every file: `PresentedRootTests`, `ReduceMotionScanTests`, `NocturneGateTests`,
    `DirectionLiveSourceTests`, `DirectionIsolationTests`. Run them all.

## Copy
No new copy: use the frame's wording. German: follow the existing German in the Direction catalog and the old import/scan
strings (du-form, same terms). Units are never upper-cased. Don't name the source app anywhere beyond what the frame shows.

## Build and test
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go in `build/scratch/`, never in `/tmp`.
- Simulator: `RYFT U3` (8FE81EC6-0D4B-494B-BB5E-6B8D952AC8DF). Never `pkill` xcodebuild, xctest or Simulator.
- See the Makefile for the test targets and plans; run single classes with `-only-testing:RyftTests/<Class>`.
- Before you answer, run `make lint`, `make style`, a strict-warnings build for testing, and every test class you touched,
  added or whose types you changed (`git grep -l -E '<Type>' -- RyftTests`). Also run `DirectionOldLookSweepTests`,
  `PresentedRootTests`, `ReduceMotionScanTests`, `NocturneGateTests`, `DirectionLiveSourceTests`,
  `DirectionIsolationTests` and `DirectionStringTableTests`. Quote the last line of each. Fix every failure in the same task.

## Sweep
`RyftTests/DirectionOldLookSweepTests.swift` and `docs/work/2026-12-17-direction-u1/old-look.md`: move exactly the
routes your ticket builds from `.old` to `.direction` (with their Direction view type). The markdown table must match what
the test renders. Don't move any other route. A route whose frame is missing keeps its look and stays on the list.

## AX5 German
Each new or changed view gets one hosted or snapshot test at `.accessibility5` with the `de` locale. It fails when a label
the frame shows in full is truncated or breaks mid-word (see the Direction hosted tests for the pattern). Save its capture
under `docs/work/2026-12-19-direction-u3/shots/`, plus an English default-size capture of each frame's state for the
frame comparison.

## Review classes (check your own diff against them before you answer)
Consent and withdrawal (consent checked when data leaves, not when the screen opened); stale state; account switch
(nothing of a previous account shown or sent; actions check the account binding as the code around them does); once
only; offline queue; failure paths (a failed save never loses the user's input); flags (unknown = off; a flag never hides
a deletion/opt-out); secrets and logs (no health route, account ID or device path in logs/breadcrumbs/analytics);
numbers from the head architect; what the user reads (the copy matches the state, German is complete, 44 pt, VoiceOver
names the value). For each class that applies, add a test that fails without your code.

## Answer (short, under 400 words)
New and modified files; the frames read and what you matched; anything that differs from a frame, and why; tests added and
their results; the last line of each gate step; anything you couldn't do.
