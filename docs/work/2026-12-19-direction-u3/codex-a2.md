# Ticket A2: the import's sheets and dialogs

Read `codex-common.md` first (same folder). Its rules apply. A1 (the container and the six steps) is in the tree,
uncommitted; build on it.

## Frames (read each yourself)
Import · Session detail 258:3566 · Import · Match exercise 258:3682 · Import · Custom exercise 258:3836 ·
Import · Match actions 258:3965 · Import · Discard setup 258:4113 · Import · Replace import 258:4224 ·
Import · Discard saved import 258:4325.

## What to build
1. With the flag on, the Direction import steps present Direction versions of:
   - `ImportPreviewView: Session detail` → Session detail;
   - `ImportMapView: Match an exercise` → Match exercise;
   - `ImportMapView: Edit a custom exercise draft` and `AddExerciseSheet: Draft a custom exercise for import` → Custom
     exercise;
   - `ImportMapView: Match actions` → Match actions;
   - `ImportFlowView: Discard setup`, `ImportFlowView: Replace import`, `ImportResultView: Discard saved import` → one
     Direction confirm sheet (bottom sheet: title, close button, message, destructive action, quiet cancel), as the
     frames draw it, in this package's own file (e.g. `Ryft/Direction/Screens/Import/DirectionImportConfirm.swift`).
   Each uses the same model calls as the old one (matching, the draft's callbacks, the session's data, discard, replace,
   discard saved). Search, matching and the draft's validation behave exactly as they do today.
2. With the flag off, nothing changes.
3. Sweep: move exactly these seven routes (eight inventory lines; the custom-exercise frame covers two) to `.direction`,
   and remove the `container` rule for the import if no old route uses it anymore. Update `importFiles` /
   `sharedPresenters` / `previewViews` in the sweep test as needed. Old-look routes that stay: `ImportFlowView: Pick a
   file` (system).
4. Tests:
   - A-S2 as a test: closing the import mid-setup shows the Direction Discard setup sheet; "Keep going" keeps every
     choice; "Discard" discards exactly as today. Replace import and Discard saved import likewise (A-D2's dialogs).
   - Failure paths (class 6): a failed discard of a saved import leaves the user's data and says so as today; a
     replace that fails doesn't lose the earlier import.
   - The custom-exercise draft keeps its input when the sheet is dismissed and reopened, as today.
   - Hosted AX5 + German test for each new view, plus EN captures of each frame state.
5. Answer as `codex-common.md` says, and list every route in the import that is still old after A2, with the reason.
