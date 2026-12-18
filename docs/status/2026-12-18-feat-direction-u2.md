# Direction U2 — Add activity, dialogs, Splash (feat/direction-u2)

PR: not opened yet (device first; uncommitted in `build/wt-direction-u2`, on `feat/direction-c` + U1's tree).

## Done
- Add activity in Direction (frames 253:3094, 253:3208, 255:3148, 255:3230, 255:3312) on `AddActivityModel` as it is,
  with the Direction sport picker (253:3281, 253:3429). Flag-off `AddActivitySheet` unchanged.
- One Direction confirm sheet for Profile → Log out (253:3592), Journal → Discard your answers (253:3661) and
  Bedtime and wake → Turn off (253:3766). Log out with uploads pending keeps the system dialog (240:3373 is later).
- Direction Splash and "Checking your account…" (253:3876, 253:3890) and Misconfigured build (253:3908).
- `DirectionOldLookSweepTests`: the seven built routes left the old-look list.
- Simulator (iOS 27.2, iPhone 18 Pro): strict build, lint, the touched and dependent test classes, AX5 German hosted
  checks with captures in `docs/work/2026-12-18-direction-u2/shots/`, `DirectionAddActivityUITests`.

## Open
- Device: the owner's checklist (D1, D2) in the lead report.
- "Add activity · Measured" has no route with Direction on (Direction has no Edit activity yet, N13); built and tested
  in previews/tests only.
- The flag-off `AddActivitySheet` starts a workout from "Log in Train" even with `train.enabled` off (Direction checks
  it at the tap).
- `DirectionLiveSourceTests.liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts` fails on U1's
  `DirectionLiveWorkout.swift` (`navigation`), not on U2.

## Blocked on Apple, Supabase or the owner
- Nothing.
