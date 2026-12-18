# Package U tier 1 · review and decisions (2026-12-17)

## Decisions (lead)
- **Base.** C's PR #252 is open, not merged, and red on CI with `code`-class failures that are C's
  (`NocturneGateComponentsTests` "no menu draws the circle button itself", `DemoWorkoutDiscardTests` P1b, and a
  `DirectionStateFlowTests` timeout). U1 is stacked on `origin/feat/direction-c` at `84f85254`, as the brief allows.
- **Sweep scope.** UI that iOS owns (permission prompts, Apple and Google sign-in sessions, Safari, the document picker,
  StoreKit) can't take the Direction look; it is listed in its own table and is not on the gate's list.
- **The training import** is old-look as a whole, with no frame. Its exercise matcher (`AddExerciseSheet` with
  import-draft callbacks) and draft editor (`CustomExerciseForm`) match a file's exercises; the running workout's N3/N4 add
  to a session. So they aren't held to the counterpart rule; they take the Direction look with the import flow.
- **Tiers on the list.** The brief's tier-1 table is complete (N1, N2, N3, N5, N9, N10, N15, N16), so a drawn screen not
  in it is "2/3" and an undrawn one is "frame missing" (D3: it keeps its look).
- **N9 keypad.** The app's keypad stays: `DirectionWorkoutKeypad`, which C built and the owner tested on 2026-12-16. No
  other pad. The screen around it is matched to `226:2726`; the keypad's own differences from the drawing are listed as an
  exception, not chased.
- **German copy.** "Couldn’t update · tap to try again" → "Nicht aktualisiert · tippe zum Wiederholen" (the catalog
  already says "Nicht aktualisiert"); "Couldn’t add the exercises. Try again." → "Übungen konnten nicht hinzugefügt
  werden. Versuche es erneut." (the catalog's phrasing). Figma's German string mode couldn't be read; the new German is a
  proposal for the localization editor and the owner.

## Figma vs. spec (logged where both can't hold)
- **N16 range.** `238:2528` draws "Range 61 – 75". `recovery/status` serves a check-in score and a qualitative
  confidence, no bounds; the range is left out (§0.2: no sample numbers). An `API_REQUESTS.md` entry is due if the owner
  wants the range.
- **N16 Strain and My Focus** show the live treatment ("12.0 of 21", no subtitle), not the frame's sample "12 % of
  target" and "Based on your goals": the frame draws sample data, and Strain is "as on any day".
- **N15 percentage** follows the locale ("42%" in en-US, "42 %" in de-DE); the frame draws "42 %".

## code-reviewer · N15/N16 and the sweep (round 1)
No blocker. Should fix (sent to U1-1 round 2, `u1-1-round2.md`): (1) a pending tracker Today with no values fell to the
empty page once catch-up became first-import only; (2) the no-night card invited a check-in that wasn't reachable;
(3) Recovery detail contradicted the estimate after a check-in; (4) the check-in load's task id wasn't bound to the
account. Nits taken: the offline banner's date for an older sync, previews for the new views. Nits declined: an immediate
"Updating" on retry (the spec's 0.4 s / 0.6 s timing stands), progress hidden during a pull (it's 3 s at most).
Sweep: "fails on unlisted cases and on old views with a counterpart; the counterpart list is kept by hand, and the scan
misses `X.init(` and old views built by helpers under `Features/`" — accepted as a known limit, named in the report.

## Rounds 2–6 (workout, review, account switch)
- security-privacy-reviewer: no blocker; should fix "Repeat last" admitting a local session without owner (fixed, round
  5). Noted, pre-existing: `RyftApp.swift:358` (online) and `ScreenModels.swift:362` (consent gate) read the check-in
  status for every account; harmless reads, not gated by tracker + flag like the new Today read.
- code-reviewer (workout): no blocker; fixed in round 5: blank start sheet while reads run (now the Empty row and Close at
  once, reads concurrent), a failed Add that could never succeed (stale ids dropped), "Next" on reps logging the set
  (restored C's behaviour, which the owner tested), the title mapping renaming a plan called "Training".
- debugger: `measurementsFromAccountADisappearOnAccountSwitch(.appleHealth)` failed since round 5. Cause: a view-level
  `.animation(value:)` on the banner slot animated the account switch inside the replaced shell, leaving A's pushed Apple
  Health page frozen under B. Fix (lead): the banner animates from `updateSyncLine` for its own owner only.

## Final local gate (lead, on the working tree)
- `make lint`: last line "Import fold: 1065 golden keys agree (Unicode 17.0.0)."
- `make style`: "0/1358 files require formatting, 801 files skipped."
- build-for-testing, Full plan, `RYFT_STRICT_WARNINGS=YES`: `** TEST BUILD SUCCEEDED **`.
- Serial run of the scan tests, every touched class, every class using a changed type, and the Train classes for
  `TrainLibrary`: "✔ Test run with 371 tests in 25 suites passed after 138.005 seconds."
- Full Unit plan once (rounds 1–4 build): 12,547 test cases passed; 11 test functions failed, none in a class this diff
  touches. Serial rerun: `NocturneGateComponentsTests`, `DemoWorkoutDiscardTests`, `DirectionStateFlowTests.retry` are C's
  own CI failures; `RyftNavigationTests` (keyboard), `NocturneGateSweepHostedTests` (AX3), `TodaySheetsRyftTests`
  (Score guide 44 pt) fail on this simulator (iPhone 16, iOS 27.2) in flag-off code this diff doesn't change; to confirm
  on CI. `ImportNocturneTests`, `ProfileSubpagesHostedTests`, `TodayTwoUpTileTests`, `ScoreGuideRoutesTests` passed
  serially (parallel-load flakes).
- Captures: hosted N15/N16 (12) and live workout EN/DE (`226-*`, `231-*`, `176-*`) all pass and match the frames.

## Owner's device test, bundle 11 (2026-12-17): "added exercises don't reach the workout"
- Base moved to `origin/feat/direction-c` f9ed6ae2 (C merged as `main` d8620e79, same tree). Seven conflicts. T and U1 both
  drew the no-night Today: U1's drawing (1:1 with 236:3031/238:2528, owner-tested) stays on screen; T's data rule
  (`DirectionTodayNoNight`) stays, U1's input is now `DirectionNoNightDay`; T's broader check-in status read is replaced by
  U1's (tracker + no-night + flag, bound to the owner). Nothing the owner saw changed.
- Reproduced a **confirmed** add in every way available and it always landed: demo and signed-in, List and Focused,
  German, keyboard up or down, a library answering mid-selection, an empty cache, 200/409/422 on the PUT, on bundle 11's
  own tree and on iPhone 16 Pro. The keyboard never hides "Add N exercises".
- Found and fixed on his path: `SessionFactory.repeating` drops every exercise the phone's library doesn't hold yet, so
  "Repeat last session" on a cold library starts empty or short (`DirectionLiveWorkoutStart.repeatLast` now reads the
  library first when one is missing). T1 online fails on bundle 11 for exactly this.
- Not proven, for D1 to decide: the frame (176:1897) draws one exercise and one "Next" row; after adding three to a
  running workout the card jumps to "Exercise 6 of 8", the third is nowhere on screen, and the whole list is only in
  More → Reorder. A person can read that as "not added". The frame wins (D3); asked of the head architect.
- Not changed, noted: the flag-off and App Intent "repeat last" (`TrainCoordinator.quickStart(.repeatLast)`) share
  `SessionFactory.repeating` and the same cold-library gap.

## Simulator (lead), round 1
- Sweep test: 5/5 pass.
- N15/N16 hosted captures (12) match the frames' geometry; see `compare-n15-n16.md`.
- Workout: six failures in the new hosted tests and both capture UI tests failed → U1-3 round 2 (`u1-3-round2.md`).
