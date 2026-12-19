# Rules for every Codex task in U2 (read first)

You work in `/Users/tim.krebs/Development/Projects/ryft/app/build/wt-direction-u2` (branch `feat/direction-u2`). Read
`CLAUDE.md` and `docs/work/2026-12-18-direction-u2/plan.md`. The tree holds another package's uncommitted work (U1);
leave its files as they are unless your ticket needs a change there, and name every such file in your answer.

**Never** commit, stash, reset, checkout or clean. Leave everything uncommitted. No attribution lines anywhere.

## Figma
File `MAChpyOXAIV6loMbRtzZx4`. Read each frame of your ticket yourself (`get_design_context` and `get_screenshot`;
at most two Figma calls at a time). The frame is the spec: layout, sizes, spacing, colours, type, wording. Build with the
Direction tokens and components (`Ryft/Direction/Design`, `Ryft/Direction/Components`); never eyeball a value a token
has. Save each frame's PNG under `docs/work/2026-12-18-direction-u2/figma/<node-with-dash>.png` if you can.

## Architecture
- `Ryft/Direction/` = views on plain inputs and closures, no app types (`DirectionIsolationTests` checks this).
  `Ryft/DirectionLive/` maps the models (`AddActivityModel`, `ProfileViewModel`, …) to them. The flag-off path stays
  byte-for-byte as it is.
- Reuse the existing models and write paths 1:1. No new rules, no new network calls.
- Every new view: `#Preview` with mock data; Dynamic Type grows heights; 44 pt hit areas; VoiceOver labels.

## Traps (each has made CI red)
1. Every presentation ends its content with `presentedRoot()` (PresentedRootTests).
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`)
   or ReduceMotionScanTests fails. No bare `withAnimation {}`.
3. SwiftLint and SwiftFormat apply to tests too: no `as!`, no extra blank lines. Run `make style`.
4. Warnings are errors: build with `RYFT_STRICT_WARNINGS=YES`.
6. Types used by contract models must compile in the models-only build (`make lint`).
7. A test that pins a count (strings, flags, routes) changes with the feature: search tests for the old number.
8. Run every test you write on the simulator.
9. Every user-facing string: English source + German translation in the right catalog (`make lint`). Direction
   strings go in `Ryft/Direction/Resources/Direction.xcstrings` the way U1 added them (also
   `scripts/direction-strings-extra.json` / `-formats.json` if the string-table tests ask for it). **Never re-serialise
   an `.xcstrings` file**: targeted edits only, Xcode's formatting (`"key" : value`), the diff stays small. Check
   `git diff --stat` of every catalog.
10. No wall clock in a test (use the mock's frozen day). 14. No dependence on the host's time zone or locale.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Code must compile on Xcode 26 (Swift 6.2) and Xcode 27; name any new syntax.
13. A hosted test that raises the keyboard checks its window is key and its field first responder.

## Copy
No new copy: the frame's wording. German: follow the existing German in the Direction catalog (du-form, same terms).
Units are never upper-cased.

## Build and test
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go to `build/scratch/`, never `/tmp`.
- Simulator: `iPhone 18 Pro` (18BD98EB-A5E5-44C4-8411-69E761CA82EB). Never `pkill` xcodebuild, xctest or Simulator.
- Look at the Makefile for the test targets and plans; run single classes with `-only-testing:RyftTests/<Class>`.
- Before you answer: `make lint`, `make style`, a strict-warnings build for testing, and every test class you touched
  or added, plus `DirectionOldLookSweepTests`, `PresentedRootTests`, `ReduceMotionScanTests`,
  `DirectionIsolationTests`, `DirectionStringTableTests`. Quote the last line of each.

## Sweep
`RyftTests/DirectionOldLookSweepTests.swift` and `docs/work/2026-12-17-direction-u1/old-look.md`: move exactly the
routes your ticket builds from `.old` to `.direction` (with their Direction view type); the markdown table must
match what the test renders. Don't move any other route.

## AX5 German
Each new or changed view gets one hosted or snapshot test at `.accessibility5` with the `de` locale that fails when a
label the frame shows in full is truncated or breaks mid-word (see `LargeTextHostedTests` and the Direction hosted
tests for the pattern). Save its capture under `docs/work/2026-12-18-direction-u2/shots/`.

## Review classes (check your diff against them before you answer)
Consent and withdrawal; stale state; account switch (nothing of a previous account shown or sent; actions check the
account binding, `AccountBinding.isCurrent`, as the code around them does); once only; offline queue; failure paths
(a failed save never loses the user's input); flags (unknown = off; a flag never hides a deletion/opt-out); secrets
and logs; numbers from the head architect; what the user reads (copy matches the state, German complete, 44 pt,
VoiceOver names the value). For each class that applies, add a test that fails without your code.

## Answer (short)
Files changed (new / modified, and any U1 file), the frames read with what you matched, tests added and their results,
the last line of each gate step, and anything you could not do.
