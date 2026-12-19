# U tier 3: the training import and the hydration sticker scan in Direction

Brief: head architect, 17 Dec (+ items 7–9, the updates of 18 Dec). Lead: ios-lead. Worktree `build/wt-direction-u3`,
branch `feat/direction-u3`, based on `origin/feat/direction-u1` (#258, open): the old-look sweep
(`DirectionOldLookSweepTests`, `docs/work/2026-12-17-direction-u1/old-look.md`) exists only there. Device first:
nothing is committed until the owner's "passt".

## Frames read fresh (19 Dec)
The rows now hold more than the brief's 23 frames. "Row · Training import" has 36 `Import · *` frames and 7
`Train · Import row*` frames. "Row · Hydration sticker" has 32 frames. The frames from `259:*`, `261:*`, `264:*` and
`265:*` were drawn after the brief and cover the routes the brief lists as having no frame (bodyweight question, warnings,
plan too long, paused/rejected results, Train's import rows, the sticker list, Edit sticker, Restore sticker).

**Decision (lead):** this package builds the brief's 23 frames. It doesn't build the later ones, because the brief says
those routes keep their look and its cost was set for 23 frames. They are listed in the report as a follow-up (U tier 3b).
Where a later frame is only another state of a view this package builds (e.g. `Import · Choose · Nothing selected`), the
built view uses the base frame's components, so the follow-up adds states rather than rebuilding views.

## Slice A: the import (16 frames)
| Frame | Route (old-look.md) | Direction view |
| --- | --- | --- |
| Import · Pick 257:3323 | ImportFlowModel.Step.pick | DirectionImportPick |
| Import · Detected 257:3415 | Step.detected | DirectionImportDetected |
| Import · Detected · Not supported 257:3523 | Step.detected (unsupported file) | DirectionImportDetected |
| Import · Choose 257:3600 | Step.choose | DirectionImportChoose |
| Import · Map 257:3720 | Step.map | DirectionImportMap |
| Import · Preview 257:3844 | Step.preview | DirectionImportPreview |
| Import · Result 257:3961 | Step.result | DirectionImportResult |
| Import · Result · Done 257:4035 | Step.result (finished) | DirectionImportResult |
| Import · Unavailable 258:3438 | importPresentations: Import unavailable | DirectionImportUnavailable |
| Import · Session detail 258:3566 | ImportPreviewView: Session detail | DirectionImportSessionDetail |
| Import · Match exercise 258:3682 | ImportMapView: Match an exercise | DirectionImportMatchExercise |
| Import · Custom exercise 258:3836 | ImportMapView: Edit a custom exercise draft; AddExerciseSheet: Draft a custom exercise for import | DirectionImportCustomExercise |
| Import · Match actions 258:3965 | ImportMapView: Match actions | DirectionImportMatchActions |
| Import · Discard setup 258:4113 | ImportFlowView: Discard setup | DirectionImportConfirm |
| Import · Replace import 258:4224 | ImportFlowView: Replace import | DirectionImportConfirm |
| Import · Discard saved import 258:4325 | ImportResultView: Discard saved import | DirectionImportConfirm |

The container `importPresentations: Import flow` becomes `DirectionImportFlow`: the header (back, step title, close,
six-part progress). Live mapping in `Ryft/DirectionLive/DirectionLiveImport*.swift` over the existing
`ImportFlowModel`/`ImportCoordinator`. The flag-off path is unchanged. Entries are unchanged: Profile → data, and an opened file.

Frame missing (keep their look inside the Direction container): bodyweight question, warning list, plan longer than 7
days, paused and rejected results, Train's resume rows.

## Slice B: the scan (7 frames) + items 7–9
| Frame | Route | Direction view |
| --- | --- | --- |
| Hydration · Scan · Drink logged 255:3398 | hydrationScanSurface: Drink logged | DirectionHydrationBanner |
| Hydration · Scan · Couldn't read 255:3551 | Notice.configUnavailable (or the read failure the frame names) | DirectionHydrationNotice |
| Hydration · Scan · Couldn't save 255:3704 | Notice.saveFailed | DirectionHydrationNotice |
| Hydration · Portion 255:3855 | Presentation.askPortion | DirectionHydrationPortion |
| Hydration · Duplicate 255:4030 | Presentation.duplicate | DirectionHydrationDuplicate |
| Hydration · Set up sticker 255:4195 | Presentation.setup | DirectionHydrationSetup |
| Hydration · Set up sticker · Overwrite 255:4303 | NFCTagSetupSheet: Overwrite sticker | DirectionHydrationOverwrite |
| (container) | AppRoute.hydrationTag, Notification URL | the Direction scan overlay |

- **Item 7a (consent lists):** the app has no per-feature consent version list for the import; the server decides
  (`403 consent_required`). Hydration's only list is `AnalyticsCatalog.namingPolicyVersions["hydration_action"]`;
  `2026-12-22` goes in there (privacy 12-22 keeps the drinks' analytics point, #430 answer 4). A-T3 has no import list to
  meet: reported, not invented.
- **Item 7b:** sign-out and account deletion delete the stored list of Apple Health entry IDs. One test for each path.
- **Item 8:** Export my data includes `GET /v1/me/hydration-export` under its own key; a failure is stated in the export.
  Tests for both cases.
- **Item 9:** `ProfileViewModel.withdrawalConsequences` gives the approved erasure copy (EN §9; DE §9 of platform #430)
  for an account on policy ≥ `2026-12-22`, and the old text for an older one. "Export my data" is offered in the
  confirmation before the withdraw button. A test for each version.

## Overlaps (named, not edited beyond these routes)
- U2 (`build/wt-direction-u2`, uncommitted): `DirectionOldLookSweepTests.swift`, `old-look.md`, `Direction.xcstrings`,
  `scripts/direction-strings-*.json`. U2's `DirectionConfirmSheet` isn't on this base. U3 builds its own import/scan
  confirm sheet, so it doesn't depend on uncommitted work; it is consolidated after both merge.
- D (#255): Profile → Privacy (item 9's confirmation, item 8's export) lives in D's Profile pages; U3 changes only the
  model (`ProfileViewModel`, `DataExport`) and the existing dialog.

## Risks
- Item 7a's other lists: once `2026-12-22` is in force, `CrashReportingPolicy.namingPolicyVersions` and the
  analytics events that `2026-12-17` names (sync, quick log, coach, …) stop, unless `2026-12-22` is added to them.
  Numbers come from the head architect (class 9), so this is an open question rather than a change here.
