# Follow-up 1 (lead)

Your sandbox cannot run xcodebuild; stop trying (no copying other worktrees' DerivedData, no strings/swiftc hacks). The
lead builds and runs tests and sends you the log. You run `make lint` and `make style` only if they work in your
sandbox; otherwise say so. Still: no commit, no stash, no clean, no attribution lines.

## 1. Compile error (build-for-testing, strict warnings)
`RyftTests/Direction/DirectionPackageRPresentationTests.swift:134:88: error: 'nil' is not compatible with expected argument type 'String'`
The app target itself compiled.

## 2. Review findings to fix (see docs/work/2026-12-16-direction-r/review.md)
1. **Blocking.** `Repository.store(user:asOf:changesGoalDetail:)`: `noteUserChange(at: change.startedAt)` lets an
   overlapping `GET /v1/me` (asked after the PATCH began, served before it committed) be accepted after the PATCH answer
   and revert goal_detail/focus_metrics. Use `noteUserChange()` (answer time) like every other change.
2. **Should fix.** The early `.dropped` when `lastFetchedUserAt >= change.startedAt` drops the PATCH answer silently in
   the other order; nothing re-reads and onboarding marks the goal saved. Remove that rule (and `lastFetchedUserAt` /
   `startedAt` if unused) and let the existing `began`/`fetched` logic and the field merge decide; where the answer
   can't be trusted, fall through to the existing `refreshUser(mode: .changed(since:))` path.
3. **Should fix.** Restore the original order in `Repository.store`: `if !user.servesBodyFields { loseBodyFields() }`
   comes before `guard isCurrent(change)` (#170: a previous account's legacy answer still clears the server word).
4. With K1 served, Profile → Goal's selection must show the pending draft while saving and after a failure (read the
   draft's `goalDetail` first, as the legacy path does with `goal`).
5. `DirectionLiveMeasurements.pages`: remove `focusDay`. A Today page must not be created only because a focus reading
   exists; the focus row shows only on a day page that exists anyway (Today's empty/loading states stay as on main).
6. `DirectionUsualRangeRuler`: move the literal sizes into Direction metrics (`DirectionInstrumentMetrics` or
   `DirectionDetailMetrics`): ruler 130 × 20, track/band height 6, needle 4 × 18 with corner 2, band tint opacity 0.32
   (frame 133:841: `bg-[#24a56752]`), clearance and margin constants named.

## 3. Tests that must exist (add what is missing; each must fail without the change)
- Stale state, both delivery orders, for a goal_detail PATCH against an overlapping `GET /v1/me` that read the old
  user: the PATCH's goal_detail wins in the end in both orders (after any re-read the mock serves the new value).
- The #170 order: a non-current change's answer without the key `goal` still clears the body-fields word.
- Onboarding Goal step with K1: each of the five choices sends exactly `{"goal_detail":"…"}`; "Decide later" sends no PATCH;
  an older server (no `goal_detail` key) sends `goal` only and keeps three choices disabled.

When done, list every test you added or changed (file + test name), so the lead can run exactly those.
