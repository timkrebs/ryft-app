# Follow-up 2 (lead): previews and shots for the Figma comparison

The gate is green (lead ran it; I fixed one test's case-sensitive label check and the rounding lint in
`DirectionRecoveryDriverRow`, and dropped redundant parentheses in `AppState.patchUser`; keep those). No xcodebuild for
you; no commit, stash or clean; no attribution lines.

## 1. Previews (CLAUDE.md: every screen and component gets a `#Preview` with mock data)
Add fixture-backed `#Preview`s (plain inputs only, in the Direction fixtures style under `Ryft/Direction/Mock/` or in the
view file's `#if DEBUG` block):
- `DirectionRecoveryDetail` with drivers: hrv within, rhr below, sleep_performance above, strain_previous_day with
  `usual: nil`; resp rate 14.2 stable. Use the contract example's values where they fit. No Figma sample number as a
  live value; these are preview fixtures only.
- `DirectionToday` live-style focus: rhr with "Based on your goals"; and HRV without the line.
- Connected counts: partial (`complete: false`) and complete; the receipts fallback already has one, keep it.

## 2. Shots test (pattern: `RyftTests/BedtimeShotsTests.swift`)
New `RyftTests/Direction/DirectionPackageRShotsTests.swift`, `.serialized`, a no-op unless
`ProcessInfo.processInfo.environment["DIRECTION_R_SHOTS_DIR"]` is set. For each screen below write a 3x PNG at
390 × 844 (bottom inset 34), for `en_US` and `de_DE`, at `.large` and `.accessibility3`, named
`<screen>-<lang>-<size>.png` (`size` = `default` / `ax3`). Paged (whole page) where the screen scrolls.
- `goal-k1`: the live Goal step (`DirectionLiveMilestone` .goal or the view it renders) with a user that serves
  `goal_detail` (all five selectable, `event` selected), and `goal-legacy` with an older server (greyed + note).
- `profile-goal-k1`: Profile → Goal edit page with the five details, `sleep_recovery` selected.
- `today-focus-goal` (rhr, "Based on your goals") and `today-focus-nogoal` (HRV, no line).
- `recovery-drivers` (the four rows as in §1, resp rate Stable) and `recovery-legacy` (drivers absent: baseline rows).
- `connected-partial`, `connected-complete`, `connected-receipts` (import_coverage null).
Use the existing test rigs (`DirectionProfileTestRig`, `HostedWindow`, `PagedWindowShot`), the test clock, pinned
locale and time zone; synthetic data only. Reuse what `DirectionPackageRPresentationTests` already sets up.

List the files you added and the exact test identifier to run.
