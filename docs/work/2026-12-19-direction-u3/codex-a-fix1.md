# Ticket A-fix1: the slice A review's blockers

Read `codex-common.md` first (same folder). Its rules apply. Slice A (A1 + A2) is in the tree, uncommitted. The
adversarial review's findings and the lead's decisions follow. Fix only these.

1. **Discard during an active upload (class 6, high).** `DirectionLiveImport.swift` offers "Discard import" while a pass
   is uploading, and `TrainImportUploader.discard(savedJob:)` deletes the job and cancels the task. A request the server
   already accepted can't be retracted. **Decision:** the Direction result page offers "Discard import" in exactly the
   states where the legacy `ImportResultView` offers it, and discarding goes through the legacy semantics.
   `discard(savedJob:)` refuses unless the job is quiescent (no pass or request in flight; paused or saved). Keep its
   durable-delete-then-cancel order and its rollback on a refused save. Tests: (a) discard isn't offered and
   `discard(savedJob:)` returns false while a request is held in flight (`MockTrainImport` `finishesCancelledRequests`);
   (b) on a paused job it deletes durably; (c) a refused save keeps the job and says so.
2. **Legacy fallbacks unreadable on Direction surfaces (class 10, high).** `ExerciseMatchRow`, `BodyweightQuestion` and
   the paused/rejected result fallback use Nocturne's fixed light foreground and show at about 1.1:1 on Direction's
   white cards (`DirectionLiveImportMap.swift:53-55`, `DirectionLiveImportPreview.swift:124-125`). **Decision:** the
   frame-missing states keep their old look, which means their own surface: render each embedded legacy component on
   the Nocturne surface it was designed for (its own dark card, full width, inside the Direction page), not inside a
   `DirectionCard`. Don't restyle them. A hosted contrast check for the bodyweight question, the paused result and a
   rejected result fails below 4.5:1.
3. **The "Keep on this iPhone" disclosure (class 10 and 1, medium).** When uploads are unavailable, the sentence that
   RYFT uploads later must sit next to the pinned action at default sizes, as in the legacy preview, not after the
   workout list. Test: with a long history, the sentence and the action are both in the visible bottom area at default
   size, in EN and DE.
4. **44 pt in floating sheets (class 10, medium).** `DirectionImportConfirm`'s quiet Cancel and
   `DirectionImportMatch`'s filter and clear controls use a fixed 44 pt that iOS 26's floating-sheet scale shrinks to
   about 42. Apply `directionSheetHitArea` to every interactive control in the import's sheets, and assert the rendered
   frames for Cancel, the filters and clear search in the hosted tests.
5. **A Debug-only way into the import (added by the lead, for the agent testers).** The Direction Profile has no import
   entry (the legacy `ImportProfileRows` isn't in the Direction tree), so the S steps can't reach the flow. Next to the
   Debug "Feature flags" control in the Direction Profile, add a Debug-only row, "Training import (debug)", that calls
   exactly what `ImportProfileRows` calls (`importer.resume()` when `showsResumeRow`, else `importer.start()`).
   With `train.import` off it must show the Direction "Import unavailable" sheet: check what the legacy entry does with the
   flag off and mirror it. Wrap it in `#if DEBUG`, use no catalog string (a literal is fine in Debug-only code if the
   string lint allows it; otherwise add EN+DE), and add no production entry. Test that it's compiled out of Release
   (a source check like the existing Debug-only checks) and that it opens Pick with the flag on.

Leave the other review findings alone (they are pre-existing and reported by the lead). You can't run xcodebuild:
type-check as before, run `make lint` and `make style`, and tell me which test classes to run. Answer under 300 words.
