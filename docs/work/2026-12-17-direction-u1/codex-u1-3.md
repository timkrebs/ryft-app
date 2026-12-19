# Codex brief U1-3 · the tier-1 workout screens, checked 1:1 with fresh captures

**Your sandbox can't run `xcodebuild`, the simulator or `make lint`.** Write code and tests, type-check against the cached
modules in `build/DerivedData`, run `make style`; the lead builds, runs the tests and captures the screens, and sends
the results back to you in this same task. For step 1 (captures) write the capture plan (launch arguments / test per
frame × language) and compare C's code against the frame reads (`.tsx`, `.md`, PNG) directly: positions, sizes, copy,
components. Fix what differs in code; the captures then confirm.

Worktree `/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-u1` (branch `feat/direction-u1`, stacked
on package C, which built these screens). Read `CLAUDE.md` first. **Don't commit, push, stash or touch git state.**
Owner's decision D3: each screen 1:1 from its frame; design nothing yourself. Figma wins for the look, the spec for the
behaviour; log every case where both can't hold. No new network paths.

## Files you don't touch (another writer owns them right now)
`Ryft/Direction/Resources/Direction.xcstrings`, `RyftTests/**/DirectionStringTableTests.swift`,
`Ryft/DirectionLive/DirectionLiveRoot.swift`, `Ryft/Direction/Components/Surfaces/DirectionCatchUpBanner.swift`,
`Ryft/Direction/Screens/DirectionSyncLine.swift`, `Ryft/Direction/Screens/Today/*`, `Ryft/Direction/Screens/DirectionMeasurements.swift`.
New strings: use the key in code (`Text("key", tableName: "Direction")`) and list each in
`docs/work/2026-12-17-direction-u1/u1-3-strings.md` as `| key | English | German |` (German with "du", "Workout"); the
lead adds them to the catalog. A change you need in `DirectionLiveRoot.swift`: describe it in your return instead.

## Traps
Same list as `docs/work/2026-12-17-direction-u1/codex-u1-1.md` → Traps (read it; all 11 apply). Destination
`platform=iOS Simulator,id=B2BD91FE-119A-4E7D-B55F-71C4C94E9553`, `-derivedDataPath build/DerivedData`, scratch in
`build/scratch/`.

## Screens and frames
Stored reads: `docs/work/2026-12-12-direction-ui/figma/frames/<id>.{png,md,tsx,interactions.md}`, and the long read in
`docs/work/2026-12-12-direction-ui/figma/package-c-frames.md` (§ Additional workout and journal states). Code:
`Ryft/Direction/Screens/Workout/*`, `Ryft/DirectionLive/DirectionLiveWorkout.swift`, `DirectionLiveTrainCatalog.swift`.

| ID | Frame | Nodes | Spec |
|---|---|---|---|
| N1 | Workout · Start | `226:2127` | Up to three rows: "From today's plan" (session · exercises · about N min), "Repeat last session" (name · when), "Empty session · Add exercises as you go". An account with neither a plan nor a past session skips the sheet and starts empty. |
| N2 | Workout · Empty | `226:2298`, Finish `226:2415` | Title, clock, volume 0, one card "Add your first exercise" with the primary action. "Finish" offers only "Discard workout" while nothing is logged. |
| N3 | Workout · Add exercise | `231:2196`, Replace `231:2397`, Loading `231:2577`, No results `231:2735`, Offline `231:2875` | Search, "Recent" from the account's history, "All exercises" rows (name, main muscle, add mark → added mark), "Custom exercise" row, a primary button that counts ("Add 2 exercises"). Replace: title "Replace Bench press", "Similar" first, switch "Also change the plan". No results offers "Custom exercise" with the typed name. Offline: "Offline. Showing your saved exercise library." |
| N5 | Workout · More | `226:2535` | Session: Add exercise, Reorder, Discard workout. Current exercise: Replace, Notes, Rest for this exercise (with its length), Remove exercise. "Superset with next" and "Plate calculator" are not drawn: they don't appear. |
| N9 | Workout · Keypad | `226:2726` | **The app's keypad stays** (`DirectionWorkoutKeypad`, which the owner tested): don't build another pad. Match the frame around it: the active field (weight or reps) marked, the rows, the Next order weight → reps → check, the step keys −2.5/+2.5 for weight. List the keypad's own differences from the drawing as an exception, don't chase them. |
| N10 | Workout · All sets done | `226:2863` | After the last set of the last exercise: a card "All sets done · 5 exercises · 14 sets" (served/local counts, plural-correct in both languages) with "Finish workout"; "Add exercise" stays reachable. |

Package C compared most of these, but from PNGs taken **before** its fixes and without N3
(`docs/work/2026-12-15-direction-c/r5-compare.md`). Your job:
1. Capture every frame and variant above in the simulator, English and German, after C's fixes (use the mechanism C
   used for "Live 393" captures; workout fixtures are in `DirectionWorkoutFixtures`; the live workout runs in demo mode).
   Save under `build/scratch/u1-shots/`.
2. Compare each with its frame PNG: layout positions (y of each block), sizes, copy, components, colours. Write
   `docs/work/2026-12-17-direction-u1/compare-workout.md` (one row per frame × language: Matches / Fixed / Exception
   with the measurement and reason, like r5-compare.md).
3. Fix what differs, re-capture, update the table.
4. **Taps**: for each frame, go through its `<id>.interactions.md` and check every tap target leads where the prototype
   says (or where the spec says, when the prototype only dissolves between drawn states). List any that doesn't, and fix it.
5. Behaviour checks with tests (add where missing; reuse the existing `DirectionWorkout*Tests` / `DirectionLiveWorkout*Tests`):
   - N1: no plan and no past session → no sheet, empty session starts.
   - N2: Finish with nothing logged offers only Discard.
   - N3: the counting button's title in EN/DE plural; Replace with "Also change the plan" off changes only the session;
     no results offers Custom exercise prefilled with the typed text; **offline** shows the saved library and adding an
     exercise offline goes through the existing session write path and queue (review class 5: a refused or deferred
     write neither stalls the outbox nor drops a newer local edit; a test that fails without it).
   - N5: no Superset or Plate calculator rows.
   - N10: the card appears after the last set and its counts are right; Add exercise still works.
   - **Account switch (review class 3)**: a workout sheet open (Add exercise, More, Start) when the account changes
     closes, and nothing of account A is shown to or sent as B. Find the existing guard (`AccountBinding`, `admits`) and
     test the sheets.
   - **Failure paths (class 6)**: a failed library read in Add exercise keeps the search text and shows the drawn state;
     a failed add keeps the selection.

## Verify
1. `make lint`, `make style`.
2. Build for testing with `RYFT_STRICT_WARNINGS=YES`.
3. `PresentedRootTests`, `ReduceMotionScanTests`, every test class your diff touches, your new tests, and every test
   class that uses a type you changed (`git grep -l -E '<TypeA>|<TypeB>' -- RyftTests`).
4. Re-read your diff against review classes 3, 5, 6, 7, 10; say for each: tested (which test) or not applicable (why).

## Return
Files changed; the comparison table; the tap list; decisions; review classes; the last line of each gate command.
