# Slice 10 · Codex task 1: v7 inputs, strings, launch curves, disk

Worktree `/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-ui` (branch `feat/direction-ui`). All paths are
relative to it. You are the only writer. The lead runs the simulator, the captures and the commits.

Read first, and obey unchanged: `docs/work/2026-12-12-direction-ui/briefs/slice-2-common.md` (Hard rules, Traps, Review
classes, Gate) and `plan.md` → "Rules for every slice". In short:
- Writes only in `Ryft/Direction/**`, `RyftTests/Direction/**`, `scripts/direction-*`, `docs/work/2026-12-12-direction-ui/**`
  and `build/scratch/**`. No git writes. No attribution lines anywhere.
- Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch goes in `build/scratch/`, never `/tmp`.
- Traps: every presentation ends in `.directionPresented()`; every animation goes through Reduce Motion
  (`reduceMotion ? nil : …`); SwiftLint and SwiftFormat apply to tests; a warning is an error
  (`RYFT_STRICT_WARNINGS=YES`); a test that pins a count changes with the feature; no wall clock in tests; whole-file
  `#if DEBUG`; every type prefixed `Direction`; Swift 5.10 mode, compiles on Swift 6.2 too.
- Review classes applicable: 3 (account switch), 7 (flags and config), 8 (secrets and logs), 10 (what the user reads).
  The others don't apply (no data leaves the phone).

## Step 1 · Baseline the current captures (before anything else)

Copy `build/direction-shots/` to `build/scratch/s10-before/` with `cp -p`, then `cmp` every file. Report the file count.

## Step 2 · The owner's v7 inputs

The owner placed new versions in the main checkout, `../../docs/work/2026-12-12-direction-ui/`:
`handover.md` (v7), `strings.json` (531 strings), `owner-prompt.md` (v2). `icons.json` is unchanged.
- Copy the three with `cp -p` over `docs/work/2026-12-12-direction-ui/` and `cmp` each against its original; `cmp`
  `icons.json` too.
- Report the sha256 of all four (`shasum -a 256`), as `<sha>  <file>` lines. Don't edit `decisions.md`; the lead does.

## Step 3 · Strings

- In `scripts/direction-strings-extra.json`, remove exactly these four entries, which are now in `strings.json` with the
  owner's German: `understand_your_nights`, `see_how_long_and_how_well_you_slept_and_when`,
  `train_and_eat_for_the_day_you_have`, `log_workouts_and_meals_in_seconds_ryft_sets_`. Targeted edits only; keep the
  file's formatting and key order. Keep every other entry, including the five app-icon strings (`app_icon`,
  `app_icon_default`, `app_icon_dark`, `app_icon_tinted`, `changes_the_icon_on_your_home_screen`).
- Regenerate `Direction.xcstrings` with `make direction-strings` (or `python3 scripts/direction-strings.py`), then
  `python3 scripts/direction-strings.py --check`.
- Report a **semantic** diff of the catalog against `git show HEAD:<path>`: keys added, removed, and keys whose `en` or
  `de` value changed, with old → new. Expect exactly the German of those four keys to change (and the English only if
  the owner's differs). Anything else: stop and report it. Report `git diff --stat` of the catalog.
- If a test pins the extra-file count or the catalog's key count, update it with the feature (trap 7). Search the tests
  for the old numbers.

## Step 4 · The launch against `handover.md` v7 §5

v7 §5, "Launch and app icon", flow Launch:
1. The tile fades in and grows from 64 to 112 pt: 0.35 s, **ease out**.
2. It holds for 0.6 s.
3. It moves to the Quick Add position and shrinks to the 56 pt circle while Today fades in; the wordmark fades out and
   the plus fades in: 0.5 s, **ease in and out**.
4. The tile is Volt, radius 25, the Carbon wordmark 74 pt wide (at 112 pt).
Rules: an overlay on the root that never delays it; lands on the loading state if Today is not ready; cold start only;
Reduce Motion cross-fades without movement; onboarding start: the tile fades out in place.

The lead checked `Ryft/Direction/Launch/DirectionLaunchSequence.swift`, `Ryft/Direction/Root/DirectionLaunchOverlay.swift`
and `Ryft/Direction/Design/DirectionLaunchMetrics.swift`. Durations (350 / 600 / 500 ms), sides 64 → 112 → target,
radius 25 and wordmark 74 match. **The one delta found:** both phases animate with `.linear(duration:)`
(`DirectionLaunchOverlay.swift` lines 30 and 34). Fix:
- Appearance phase: `.easeOut(duration: 0.35)`. Hand-off phase: `.easeInOut(duration: 0.5)`.
- Put the curve choice in one place on `DirectionLaunchPhase` (for example `func animation() -> Animation`), keep the
  `reduceMotion ? nil : …` guard at the call sites, and leave the Reduce Motion cross-fade (`DirectionFade`) as it is.
- Add a test in `RyftTests/Direction/DirectionLaunchSequenceTests.swift` that fails on the old code: the appearance
  phase's animation equals `.easeOut(duration: 0.35)`, the hand-off's equals `.easeInOut(duration: 0.5)`, and neither
  equals the linear one (`Animation` is `Equatable`).
- If, while reading those three files, you find another difference from the four lines above, report it with the line;
  don't fix it without saying so.

## Step 5 · Disk

Delete stale scratch from earlier slices: everything in `build/scratch/` except `s10-before/` and what this task creates
(the "A Document Being Saved By xcodebuild" folders, old logs, old xcresult bundles). Also delete any `*.xcresult` under
`build/` outside `build/DerivedData`. Never delete outside `build/`. Report `du -sh build/scratch` before and after.

## Gate (run each, fix until green)

1. `make lint 2>&1 | tail -3`
2. `make style 2>&1 | tail -3`
3. `xcodebuild build-for-testing -scheme Ryft -testPlan Unit -destination 'generic/platform=iOS Simulator' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES 2>&1 | tail -3`
4. `xcodebuild build -scheme Ryft -configuration Debug -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES 2>&1 | tail -3`
You can't run the simulator; the lead runs the tests.

Before you finish, read your own `git diff` against the four applicable review classes and the traps.

## Report (short)
- Step 1 count; step 2 `cmp` results and the four sha256 lines; step 3 semantic diff and `--stat`; step 4 the diff
  summary, the new test names, any other delta found; step 5 sizes.
- The last line of each gate step. Files changed (`git status --short`).
