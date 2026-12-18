# Codex brief U1-1 and U1-2 · N15 Sync banner and N16 Today · No night, 1:1 with their frames

**Your sandbox can't run `xcodebuild`, the simulator or `make lint` (SwiftPM caches and CoreSimulator are blocked; the
U1-0 run proved it).** So: write the code and the tests, type-check what you can against the cached modules in
`build/DerivedData` (as you did for U1-0), run `make style`, and **don't** try the build, the test runs or the captures;
the lead runs them and sends failures back to you in this same task. Write the capture plan instead: for each frame ×
language, the exact launch arguments / test that renders it. Measure against the frame from the stored PNGs and the
`.tsx` reads where you can, and put your expected positions into `compare-n15-n16.md` with "to capture" in the result
column.

Worktree `/Users/tim.krebs/Development/Projects/ryft/app/.worktrees/direction-u1` (branch `feat/direction-u1`, stacked
on package C). Read `CLAUDE.md` first. **Don't commit, push, stash or touch git state.** The owner decided (D3): build
each screen 1:1 from its frame and design nothing yourself. Figma wins for the look, the spec for the behaviour; write
down any case where both can't hold. No new network paths: use the existing models, coordinators and read paths.

## Files you don't touch
`Ryft/Direction/Screens/Workout/*`, `Ryft/DirectionLive/DirectionLiveWorkout.swift`, `DirectionLiveTrainCatalog.swift`,
`RyftTests/DirectionOldLookSweepTests.swift`: another writer owns them right now.

## Traps (each made CI red before)
1. Every presentation ends its content with `presentedRoot()` (`PresentedRootTests`).
2. Every animation goes through the Reduce Motion helpers (`ReduceMotionScanTests`; Direction uses
   `directionValueAnimation`, `DirectionMotion` tokens and `reduceMotion ? nil : …`). No bare `withAnimation {}`.
3. SwiftLint and SwiftFormat apply to tests too (`make style`). No `as!`.
4. A warning is an error (`RYFT_STRICT_WARNINGS=YES`).
5. A test that pins a count changes with the feature (strings: `DirectionStringTableTests` pins the key count; search
   for the old number).
6. Run every test you write on the simulator.
7. No wall clock in tests; no dependence on the host's time zone or locale.
8. Every user-facing string goes into `Ryft/Direction/Resources/Direction.xcstrings` with English and German, "du" in
   German. **Edit the catalog in place, keep Xcode's formatting and key order, never re-serialise the whole file**;
   `git diff --stat` on the catalog stays small. `make lint` checks completeness. German says "Workout".
9. Every `xcodebuild` passes `-derivedDataPath build/DerivedData`; scratch goes to `build/scratch/`, never `/tmp`.
   Destination: `platform=iOS Simulator,id=B2BD91FE-119A-4E7D-B55F-71C4C94E9553` (private sim "RYFT U1", iPhone 16,
   393 × 852, iOS 27.2). Never `pkill` broadly.
10. No `navigationDestination(isPresented:)` inside a `NavigationStack(path:)`.
11. Copy: units never upper-cased; never a bare dash; never "0" for unknown; no sentence built from fragments.

## U1-1 · N15 Sync banner
Spec of the four variants (I read them from Figma): `docs/work/2026-12-17-direction-u1/n15-sync-banner.md`. You may
read the frames yourself with the Figma tools (file `MAChpyOXAIV6loMbRtzZx4`; frames `236:2402`, `236:2560`,
`236:2717`, `236:2872`; `get_screenshot` / `get_design_context`); store each frame's PNG as
`docs/work/2026-12-12-direction-ui/figma/frames/<id>.png` like the other reads, and read the `Strings` variable
collection for the banner's English and German copy (use it if the owner wrote it; otherwise propose German in the
existing catalog style and list it as a proposal).

The banner today: `Ryft/Direction/Components/Surfaces/DirectionCatchUpBanner.swift` (S built it without a frame, with
an upper-cased caption title, a "Synced to" column and a ring), its state `Ryft/Direction/Screens/DirectionSyncLine.swift`,
fed by `Ryft/DirectionLive/DirectionLiveSyncLine.swift` and `DirectionLiveCatchUp.swift`, shown by
`DirectionSyncBannerSlot`. Align it to the frames:
- Updating: Sleep-tint tile, cloud, "Updating", the 16 pt ring spinner trailing.
- Catching up: "Catching up 42 %" (the percentage formatted for the locale, from the served/derived fraction the code
  already has; without a fraction, show the frame's text without the number and no progress line — say what you chose),
  the 3 pt progress line under the text. **First import only** (spec §0.2/N15): check what `catchingUp` covers today
  and log it if it's shown in other cases.
- Offline: cloud tile, "Offline · data from HH:MM" (locale's clock; "data from" + the last sync time the line already
  has; without a time, the frame's text without the time part, from the catalog).
- Couldn't update: Strain-tint tile, info icon, "Couldn’t update · tap to try again"; **the whole banner is a button**
  that retries (prototype: it goes to Updating). Use the existing retry path the shell has (`DirectionShellActions.retry`
  / the refresh action in `DirectionLiveRoot`); 44 pt hit area; VoiceOver label + button trait.
- Keep the 0.4 s / 0.6 s presenter, the `banner` motion, the Reduce Motion behaviour and the VoiceOver announcement.
- Banner fill pure, radius 20, tile 38 radius 12, Body/M strong text, single line at default size; grows with Dynamic
  Type (stack under AX sizes, no truncation).
- Keep the tests that pin the banner (search `RyftTests` for `DirectionCatchUpBanner`, `DirectionSyncLine`,
  `sync.banner`, `data_catching_up`); update their expectations where the frame changes the copy, and add tests: the
  four variants' text in EN and DE, the error banner's tap calls retry, catching-up's percentage.

## U1-2 · N16 Today · No night
Frames (stored): `docs/work/2026-12-12-direction-ui/figma/frames/236-3031.{png,md,tsx}` and `238-2528.*`;
`docs/work/2026-12-12-direction-ui/figma/package-c-frames.md` lines 2850–3097 have the read.

An account **with a device** after a night without it (`recovery_missing: no_night`; `DailyScore.recoveryMissing`, which
package C added). Today today: `Ryft/Direction/Screens/DirectionMeasurements.swift` → `DirectionToday` (it does not get
`noNightData`; only the Recovery detail does). Build, from the frame:
- The **check-in banner** where the briefing is ("Morning check-in · Three questions, about 20 seconds." with the
  chevron) when the platform says a check-in is wanted (`needs_checkin` / the recovery check-in model's status; look at
  how the no-device Today, `DirectionNoDeviceToday` and `DirectionLiveNoDevice`, decides and reuse it). Its tap opens the
  existing check-in page (`DirectionRoute.morningCheckIn`). Note: `DirectionLiveRoot` loads the check-in status only for
  accounts without a tracker; extend that guard to a tracker account on a no-night day, with the same account and
  connectivity guards. No new endpoint.
- **Recovery card without a score is a plain white card**: "Recovery", "No night data", "Wear your device tonight, or
  check in for an estimate." (spec §0.3; German "Keine Nachtdaten" / "Trag dein Gerät heute Nacht oder mach den
  Check-in für eine Schätzung."). No number, no pill, no bars, no tint or light ellipses. Tap → Recovery detail (which C
  already shows as no-night).
- **Sleep card**: "Sleep", "No sleep recorded" and the primary button "Add sleep" (→ the existing Add sleep page,
  `DirectionRoute.addSleep`), when the night has no sleep.
- Strain as on any day. My Focus as on any day.
- **After the check-in** (`238:2528`): the banner "Check-in saved · Your estimate uses it until tomorrow morning." with
  the check tile; Recovery shows "Estimate" pill, the served estimate, "Range 61 – 75" (served range) and "From your
  check-in, last night and recent training."; reuse the no-device Today's components for this (`139:1468` is drawn the
  same way). Values come from what the platform serves (`recovery/status`, `source`); never sample numbers.
- VoiceOver: each card one element with name, value or the reason in words.
- Tests: a hosted or view-model test that a no-night day with a tracker shows the plain card and its copy, with and
  without `needs_checkin`, and after the check-in shows the estimate; a test that the check-in status is loaded for a
  tracker account only on a no-night day and never for another account (review class 3: account switch).

## Verify (both)
1. `make lint`, `make style`.
2. Build for testing with `RYFT_STRICT_WARNINGS=YES` (scheme `Ryft`, test plan `Unit`, the destination above).
3. Run: `PresentedRootTests`, `ReduceMotionScanTests`, every test class your diff touches, the tests you added, and every
   test class that uses a type you changed (`git grep -l -E '<TypeA>|<TypeB>' -- RyftTests`).
4. **Capture and compare**: render each N15 variant and both N16 states in the simulator, in English and German (use
   the Direction scenario / hosted-shot mechanism package C used: see `docs/work/2026-12-15-direction-c/r5-compare.md`
   and `Ryft/Direction/Scenario`). Save the PNGs under `build/scratch/u1-shots/` and write
   `docs/work/2026-12-17-direction-u1/compare-n15-n16.md`: one row per frame × language, the measured positions against
   the frame, and Matches / Fixed / Exception (with the reason). Fix what differs.
5. Re-read your own diff against the review classes: 2 stale state, 3 account switch, 6 failure paths, 7 flags (an
   unknown flag is off; flag off unchanged), 10 wording (copy matches the state, German complete, 44 pt, VoiceOver names
   the value). Say for each: tested (which test) or not applicable (why).

## Return
Files changed; the comparison table; decisions where Figma and the spec couldn't both hold; review classes; the last
line of `make lint`, `make style`, the build and each test run.
