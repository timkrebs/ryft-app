# Ticket A1: the import flow's container, its six steps and "Import unavailable"

Read `codex-common.md` first (same folder). Its rules apply.

## Frames (read each yourself)
Import · Pick 257:3323 · Import · Detected 257:3415 · Import · Detected · Not supported 257:3523 · Import · Choose 257:3600 ·
Import · Map 257:3720 · Import · Preview 257:3844 · Import · Result 257:3961 · Import · Result · Done 257:4035 ·
Import · Unavailable 258:3438.

The shared container is the header: back (from the second step on), the step title, close, and the six-part progress
(segment n of 6 filled for step n). The primary action sits at the bottom (`Choose files` on Pick, …).

## What to build
1. With `app.design_direction` on, `importPresentations` (find it: `git grep -n importPresentations`) presents a Direction
   import flow instead of `ImportFlowView`, and a Direction "Import unavailable" instead of `ImportUnavailableSheet`. With
   the flag off, nothing changes.
2. `Ryft/Direction/Screens/Import/`: the container and one view per step (Pick, Detected incl. Not supported, Choose,
   Map, Preview, Result incl. Done) and Unavailable, on plain inputs + closures. `Ryft/DirectionLive/DirectionLiveImport*.swift`
   drives them from the existing `ImportFlowModel` / `ImportCoordinator` exactly as `ImportFlowView` and its step views
   do: the same actions, the same file picker (`UIDocumentPickerViewController` stays system UI), the same
   uploads, discard and finish paths (`ImportFlowModel.Finish`).
3. **Frame missing → old look inside the Direction container:** the bodyweight question (Map), the warning list
   (Detected), a plan longer than 7 days (Choose), the paused and rejected results (Result). Embed the existing
   subviews (`BodyweightQuestion`, `ImportWarningsList`, `ImportRejectionRow`, …) where those states show. Later frames
   for them exist (259:*, 264:*, 265:*); don't build them in this ticket.
4. The sheets and dialogs that open from these steps (Session detail, Match an exercise, Custom exercise, Match actions,
   Discard setup, Replace import, Discard saved import) are ticket A2. In A1 they keep opening their current views from
   the Direction steps, so nothing is lost. Keep them reachable.
5. Sweep: move `importPresentations: Import flow`, `importPresentations: Import unavailable` and the six
   `ImportFlowModel.Step.*` routes to `.direction`. Update `importFiles` / `sharedPresenters` / `previewViews` in the
   sweep test only as far as the moved routes need. The container note for the import's sheets says why they stay old
   until A2.
6. Tests:
   - A-T1: one test drives the Direction flow's model mapping through every step with a fixture export file of **each
     supported format** (`git grep -n TrainImportFormat` for the list; the import tests have fixtures) and checks that each
     step's Direction state is shown: Pick, Detected, Detected · Not supported (an unsupported file), Choose, Map,
     Preview, Result and Done.
   - Hosted AX5 + German test for each new view (see `codex-common.md`), plus EN captures of each frame state for
     the frame comparison.
   - A test that with the flag off `importPresentations` still builds `ImportFlowView` / `ImportUnavailableSheet`.
   - Review classes that apply: failure paths (a discard or a close mid-setup doesn't lose saved work and doesn't send
     anything); flags (with `train.import` off, the entry gives Unavailable and nothing is sent); account switch (the
     flow closes and shows nothing of the previous account on sign-out, as `ImportFlowView` does today). One test each
     that fails without your code, or name the existing test that already covers it.
7. Note in your answer which supported apps there are and how a user exports the file from each (from the format's code
   and comments), for the owner's device checklist.
