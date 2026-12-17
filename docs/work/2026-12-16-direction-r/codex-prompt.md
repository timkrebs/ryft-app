# Codex task: Package R (K1, K2, K3 in the Direction app)

You work in this git worktree only (`.worktrees/direction-r`, branch `feat/direction-r`, base origin/main 18dda04b).
Read first: `CLAUDE.md`, `docs/work/2026-12-16-direction-r/plan.md` (tickets R0–R5 and the lead's decisions — follow
them), `docs/work/2026-12-16-direction-r/contract.md` (the platform contract; it is authoritative for field names and
semantics). The Figma reads are in `docs/work/2026-12-12-direction-ui/figma/frames/` (`132-795.*` Goal step,
`138-1175.*` Profile → Goal, `116-494.*` Today, `133-841.*` Recovery detail, `132-1154.*` Connected) and copy in
`docs/work/2026-12-12-direction-ui/strings.json`.

## Hard rules (traps that made CI red before)
1. Every presentation's content ends with `presentedRoot()` (`PresentedRootTests`).
2. Every animation goes through the Reduce Motion helpers (`Theme.Motion.respecting(…)`, `reduceMotion ? nil : …`) or the
   Direction motion tokens that already respect it; no bare `withAnimation {}` (`ReduceMotionScanTests`).
3. SwiftLint + SwiftFormat apply to tests too: no `as!`, no `try!`, no extra blank lines. Run `make style`.
4. Warnings are errors: build with `RYFT_STRICT_WARNINGS=YES`.
6. Contract model types must compile in the models-only build (`make lint` runs `sh scripts/contract/run.sh --typecheck`).
7. Tests that pin a count (strings, flags) change with the feature: search for the old number.
9. Every user-facing string has English and German ("du") in the right catalog (`Ryft/Direction/Resources/Direction.xcstrings`
   for Direction views, `Ryft/Resources/Localizable.xcstrings` otherwise). **Never re-serialise a catalog**: targeted
   edits in Xcode's format (`"key" : value`, same key order, sorted keys), no `json.dump` of the whole file; reuse an
   existing key when its text fits. The catalog diff stays small.
10. No wall clock in a test: use the mock's frozen day.
11. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
12. Code must compile on Swift 6.2/Xcode 26 and Xcode 27: give new structs used across files explicit inits.
14. A test never depends on the host's time zone or locale: pin them.
- `Ryft/Direction/` holds views on plain inputs only (no app/model types); only `Ryft/DirectionLive/` maps AppState
  and models to them. Don't edit the pbxproj (folders are synchronized). Don't touch `CHANGELOG.md`, `docs/STATUS.md`,
  entitlements, `../plattform`.
- **Every** `xcodebuild` passes `-derivedDataPath build/DerivedData`. Scratch files go to `build/scratch/`, never /tmp.
  Use the simulator `RYFT R` (id `791A9184-5748-471C-AD71-F26996A21275`) only. Never `pkill` xcodebuild/xctest/Simulator.
- **Do not commit, stash, push or clean.** Leave every change uncommitted in the working tree. No attribution lines anywhere.

## What to build

**R0 · Models** (`Ryft/Networking/Models.swift`, following how `goal`/`servesBodyFields` are done today):
`User.goalDetail: String?`, `User.focusMetrics: [String]?`, and `servesGoalDetail: Bool` from the key's presence (it must
survive the user cache — find where `servesBodyFields` is persisted/re-encoded and do the same so a relaunch keeps it).
`UserPatch.goalDetail: String??` encoded like `goal` (omitted / explicit null / value). `DayDriver`, `DriverUsual`,
`DriverPosition`, `DailyScore.drivers: [DayDriver]?` (absent ≠ `[]`; keep the distinction). `ImportCoverage`,
`SyncStatus.importCoverage: ImportCoverage?`. Decode tests from each JSON example in contract.md, plus an old body
without the keys. If the day detail or sync status is cached/persisted, make sure the new fields survive that cache too.

**R1 · Goal** (`Ryft/DirectionLive/DirectionLiveMilestone.swift`, `DirectionLiveProfileSettings.swift`,
`Ryft/Features/Onboarding/OnboardingCoordinator.swift` `answerDirectionGoal`, `Ryft/Features/Profile/ProfileAccountSettings.swift`
`setGoal`/`retryGoal`, `AppState` user patch path). Map the five `DirectionProfileGoal.prototypeChoices` to
`get_fitter`, `strength`, `event`, `sleep_recovery`, `health` (fitter, strength, event, sleep, healthy). When the
current user `servesGoalDetail`: all five selectable, no "More goals are coming soon." note and no coming-soon hint,
the PATCH body is `{ "goal_detail": "<detail>" }` only, the selection reads from `user.goalDetail` (unknown value → none
selected). Profile → Goal offers the five details plus "Skip for now" (sends `{ "goal_detail": null }`); a user whose
`goal` is set but `goal_detail` is null (body_composition) keeps seeing that legacy goal selected as an extra option.
"Decide later" on the Goal step sends nothing (as today). When the server does not serve `goal_detail` (key absent):
today's behaviour exactly (old `wireGoals` mapping, greyed choices). The written user goes through the existing
`repository.userChange()` / `store(user:asOf:)` revision guard so an older answer never overwrites a newer one, and through
`AccountBinding` so nothing of account A is sent or shown for B.

**R2 · Today · My Focus** (`Ryft/Direction/Screens/Today/DirectionToday.swift`, `DirectionTodayData.swift`, the live
producer in `Ryft/DirectionLive/DirectionLiveMeasurements.swift` and the shell's Health selection). Add plain inputs: the
focus metric (`DirectionFocusMetric`), its formatted value + unit, its change, and `basedOnGoals: Bool`. Live mapping:
the first entry of `user.focusMetrics` that is a `DirectionFocusMetric` raw value; "Based on your goals" only when
the user has a goal (`goalDetail` or `goal` non-nil) and `focusMetrics` is non-empty and a metric was recognised;
otherwise HRV without the line. Value and change are the ones the Health tab shows for that metric today (reuse its
computation so both agree); unit never upper-cased. The row is hidden when that metric has no value today (no
fall-through to another metric). The row taps to Health with that metric selected. VoiceOver reads name, value with
unit and change as one element. Keep the prototype/Debug path (`states != nil`) drawing as today.

**R3 · Recovery detail** (`Ryft/Direction/Screens/Details/Recovery/DirectionRecoveryDetail.swift`, its data type and the
live producer). New plain input: optional driver rows (nil = server did not send `drivers` → today's baseline rows
unchanged). With drivers: a card titled "Compared with your usual range" (DE: "Im Vergleich zu deinem üblichen
Bereich"; the old frame title "What moved it" is not used), rows in served order for `hrv` (HRV, ms + the HRV metric
label as today), `rhr` (Resting HR, bpm), `sleep_performance` (Sleep, %), `strain_previous_day` (Strain yesterday, one
decimal); unknown metrics ignored; a driver absent → its row left out; no rows at all → card left out. Each row as in
frame 133:841: title left, a ruler (grey track, the usual band as a tinted capsule in the metric's topic colour —
Recovery green for HRV/resting HR, Sleep for sleep, Strain for strain — and a dark needle), the value right. Ruler
geometry: a scale that contains the band and the value with margin; the needle's x from the value, then clamped by
`position` (within → inside the band, below → strictly left of the band, above → strictly right), so the needle sits
inside the band exactly when `position == .within`. `usual == nil` → value and "Not enough data yet" (reuse the
catalog key if it exists; DE "Noch nicht genug Daten"), no ruler. VoiceOver per row: "HRV, 68 ms, within your usual range,
52 to 71 ms" (below/above: "below/above your usual range"). Needles settle with the `gauge.reveal` token once, reduced
motion → no movement. Resp. rate tile: "Stable" only when the `resp_rate` driver has `position == .within`; no state
text otherwise; the tile is left out when there is no respiratory rate value (not a dash). Factor the ruler into a small
Direction component with a `#Preview` (within, below, above, no range).

**R4 · Connected** (`DirectionLiveMilestone.connected`). `model.syncStatus?.importCoverage` non-nil → the frame 132:1154
layout: title "Connected", lead "Here is what RYFT found on your iPhone.", rows "Nights of sleep", "Workouts",
"Days of heart rate" with the counts (locale-formatted) on the right, the caption "Your scores sharpen over your first 7
nights." under the card (check strings.json/catalog for existing keys and German). `complete == false` → the same
rows, plus a line under the card: "Still importing. These are the counts so far." (DE: "Der Import läuft noch. Das sind
die Zahlen bis jetzt.") and VoiceOver reads each count with "so far". `importCoverage == nil` (null or older server) →
today's receipts view exactly. While Connected is visible and `complete == false`, re-read `GET /v1/me/sync` through the
coordinator's existing sync-status read path no more often than every `max(expected_within_sec, 10)` s, cancelled when
the view goes away or the account changes — only if such a read path exists; do not add a second network stack.

**R5 · Flag-off parity.** With `app.design_direction` off nothing in the legacy UI changes.

## Tests (Swift Testing, existing test folders; each must fail without the change — check by reasoning)
- Decode: each contract example; old bodies without the keys; `servesGoalDetail` true for `"goal_detail": null`, false when absent; it survives the user cache round-trip.
- Goal: each of the five choices PATCHes exactly `{"goal_detail":"…"}` (inspect the encoded body); old server → body has `goal` only and no `goal_detail`, three choices disabled as today; read back after "relaunch" (cached user) and after "reinstall" (fresh `GET /v1/me`); "Decide later" sends no PATCH; Profile "Skip for now" sends `{"goal_detail":null}`.
- Stale state (review class 2): a PATCH answer and a newer `GET /v1/me` delivered in both orders → the newer state wins.
- Account switch (class 3): a goal PATCH started for account A that answers after B signed in does not show for B; B's focus/goal come from B's user.
- Focus: claim only with goal and a recognised metric; empty list → HRV without the line; unknown-only list → HRV without the line; metric without value → hidden.
- Drivers: rows and order; `usual: null`; absent driver; unknown metric; `drivers` nil → baseline rows; needle-in-band ⇔ `position == .within` for within/below/above and for edge values (value == low, value == high); resp "Stable" only from within.
- Import coverage: null → receipts view inputs; partial (`complete: false`) → counts with "so far"; complete → counts without it.
- Flag-off parity: the legacy Today and Recovery view models give equal outputs for a `DayDetail` with and without `drivers`.

## Your gate (run all, fix until green, quote the last line of each in your final message)
1. `make lint`  2. `make style`
3. `xcodebuild build-for-testing -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator,id=791A9184-5748-471C-AD71-F26996A21275' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
4. `xcodebuild test-without-building … -only-testing:RyftTests/PresentedRootTests -only-testing:RyftTests/ReduceMotionScanTests` plus every test class you added or whose subject you changed (find them by grep), same destination and derived data path.
Then read your own diff against the review classes (2 stale state, 3 account switch, 7 flags: absent field/flag = old behaviour, 10 wording: copy matches state, German complete, 44 pt targets, VoiceOver names the value) and fix what you find.

## Final message
Files changed; the tests added (class and test names); the four gate last lines; anything you could not do and why;
the strings you added (key, EN, DE).
