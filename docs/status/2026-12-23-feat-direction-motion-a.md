## 2026-12-23 · main merged into everyday motion and offline edits

PR #275 · branch `feat/direction-motion-a`

### Done

- Merged `main` at `2f776879` (#271, #272, #273 and the #274 squash) with a merge commit. The branch was stacked on #274's pre-squash commit `b7d407fa`, so the merge was resolved against that commit. The launch host, the launch model, the tab header and the Direction root stay as approved. A plain merge re-added the `directionLaunchCovered` entry in `DirectionRoot`; it is declared once, in `DirectionScoreMotion`.
- The workout cover takes HIG-A's timing: the summary, the rest card and a populated Finish sheet change in 0.2 s (0.28 s on the approved build), and checking a set animates the cover. The pause and slide curves use this branch's tokens, with the same values as before.
- Profile keeps the offline values, notes and resets, and takes HIG-A's unit labels, its duration picker for Sleep need and its rule for the Bedtime row.
- Training Load opened from Today's Strain card shows Back, as HIG-A set it for that page. `cardRoutesAndBackSwipe` expected the old calendar control there and now expects Back. No production code changed for it.
- Both string catalogs hold this branch's entries plus main's changes, compared entry by entry against both sides: 1,032 keys in the Direction catalog, 3,450 in the app catalog.

### Verification

- Simulator only: a new iPhone 18 Pro on iOS 27.2. Nothing was installed on the phone.
- `make lint` and `make style` passed. The strict build for testing had no warnings in our code.
- The Unit plan ran once in full: 13,495 passed, 16 failed.
  - One was the Training Load expectation above. It passes after the fix.
  - `PlusStoreTests/theReadAfterAnAmbiguousPostAnswerStartsAfterItAndAnOlderReadIsNotStored()` failed in the parallel run and passed in a serial run.
  - Fourteen hosted layout tests of the old Nocturne path fail on this simulator, in `FocusedPolishHostedTests`, `ListSheetsBehaviourTests`, `ListSheetsNocturneTests`, `MyDayNocturneTests`, `NocturneGateAXHostedTests`, `NocturneGateSweepHostedTests`, `NocturneStructuresHostedTests`, `NocturneTodaySleepA11yTests`, `SheetFrameGlueTests` and `TodayTwoUpTileTests`. The unmerged tree `cd5e391b` fails the same fourteen with the same seventeen issues on the same simulator, so they don't come from the merge. CI runs them on its own device.
- A read-only code review of the merge found no lost change on either side.

### Open

- Sleep need with a "Use learned" that was saved offline and hasn't been sent: the duration picker opens at 4 h 00 min, because the queued change carries no minutes, and Save stays off until the picker moves. The approved build showed an empty number field there. Showing the served value instead is a visible change, so it waits for the owner's decision and a device check.
- Not seen on the phone since the merge: the 0.2 s workout timing, a set check with HIG-A's cover animation and this branch's pulse together (also with Low Power Mode on), and Back on Training Load opened from Today.

### Blocked on Apple, Supabase or the owner

- None.
