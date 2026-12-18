# N15 Sync banner and N16 Today without a night

Coordinates are in screen-relative points on the 393 × 852 frame. The PNG exports are 409 × 868 with an 8 pt border on each side. The reference positions come from the Figma design context and stored PNGs. The app positions below are layout targets.

| Figma frame | Language | Reference → app target | Hosted capture | Result |
| --- | --- | --- | --- | --- |
| [236:2402 · Updating](../2026-12-12-direction-ui/figma/frames/236-2402.png) | EN | Banner (14,164) · 365 × 58, tile (24,174) · 38 × 38, label (74,185), ring (347,185) · 16 × 16, briefing y230 | `236-2402-en.png` | to capture |
| [236:2402 · Updating](../2026-12-12-direction-ui/figma/frames/236-2402.png) | DE | Same positions, with “Wird aktualisiert” | `236-2402-de.png` | to capture |
| [236:2560 · Catching up](../2026-12-12-direction-ui/figma/frames/236-2560.png) | EN | Same banner and tile, label (74,177), track (74,202) · 289 × 3, 42% fill ≈ 121 pt, briefing y230 | `236-2560-en.png` | to capture |
| [236:2560 · Catching up](../2026-12-12-direction-ui/figma/frames/236-2560.png) | DE | Same positions, with locale spacing for “42 %” | `236-2560-de.png` | to capture |
| [236:2717 · Offline](../2026-12-12-direction-ui/figma/frames/236-2717.png) | EN | Same banner and tile positions, label (74,185), briefing y230. en-US uses 7:12 AM | `236-2717-en.png` | to capture |
| [236:2717 · Offline](../2026-12-12-direction-ui/figma/frames/236-2717.png) | DE | Same positions, with “Offline · Daten von 07:12” | `236-2717-de.png` | to capture |
| [236:2872 · Couldn’t update](../2026-12-12-direction-ui/figma/frames/236-2872.png) | EN | Whole banner (14,164) · 365 × 58 is the button. Tile (24,174), label (74,185), briefing y230 | `236-2872-en.png` | to capture |
| [236:2872 · Couldn’t update](../2026-12-12-direction-ui/figma/frames/236-2872.png) | DE | Same positions, with “Nicht aktualisiert · tippe zum Wiederholen” | `236-2872-de.png` | to capture |
| [236:3031 · Morning check-in](../2026-12-12-direction-ui/figma/frames/236-3031.png) | EN | Banner y164, Recovery/Strain y232 · 180 pt, no-night heading y276, Sleep y422 · 96 pt, Add sleep (227,464) · 134 × 40, My Focus y528 | `236-3031-en.png` | to capture |
| [236:3031 · Morning check-in](../2026-12-12-direction-ui/figma/frames/236-3031.png) | DE | Same surface positions, with the localized instruction wrapping within Recovery | `236-3031-de.png` | to capture |
| [238:2528 · Check-in saved](../2026-12-12-direction-ui/figma/frames/238-2528.png) | EN | Same surface positions. Estimate pill (122,245) · 58 × 20, score (28,267), explanation (30,358). The range slot at y334 is empty | `238-2528-en.png` | to capture |
| [238:2528 · Check-in saved](../2026-12-12-direction-ui/figma/frames/238-2528.png) | DE | Same positions, with the localized estimate label and explanation | `238-2528-de.png` | to capture |

The sampled N15 tiles are `#ECE9FC` for Updating and Catching up, `#F2F2F4` for Offline and `#FFE9E2` for Couldn’t update. All four glyphs use Carbon. The progress line uses Sleep over Hairline. N16 uses the existing check-in banner tiles, `#E7FC9B` for due and `#DCF0E6` for saved.

## Decisions and exceptions

- The previous catch-up derivation also covered queued uploads and pending scores after backfill. Catching up now requires an active first-import phase. Regular sync keeps its existing lifecycle. An unavailable or invalid fraction gives “Catching up” and no progress line.
- The Offline clock follows the selected locale, including the US 12-hour clock. It includes a localized date once the shell’s clock and time zone put the last sync on an earlier day. With no timestamp, the banner says “Offline.” The retry button uses the existing refresh coordinator and follows the presenter’s 0.4 s settle and 0.6 s minimum display.
- Figma’s bound English strings match the banner copy. The bilingual catalog already supplies “Wird aktualisiert” and “Offline · Daten von %1$@.” Figma’s variable definitions exposed the active English mode, and the approval policy blocked the read of the German mode. The German copy in the app is “Wird nachgeladen,” “Wird nachgeladen %1$@,” “Offline,” and “Nicht aktualisiert · tippe zum Wiederholen.”
- `RecoveryStatus` carries a check-in recovery score and qualitative confidence. It has no range bounds, so the estimate card omits “Range 61 – 75.” The hosted fixture’s 68 is confined to the capture. The chart and sample values in No-device Today supply no live estimates.
- The plain Recovery card uses the frame’s full instruction when Today shows the morning check-in button. Otherwise it gives the device instruction alone. Recovery detail reuses the served estimate shown on Today after check-in.
- Tracker Today without cached measurements keeps its skeleton while the displayed day is scoring or waiting for sleep. The status identifies which one applies. Catching up remains reserved for the first import.
- N16 keeps the existing live Strain score and target units and the live My Focus content. The Figma Strain uses percent of target and its Focus card adds the prototype subtitle. The existing cloud vector supplies the N15 glyph in the app. Geometry and glyph parity remain to be confirmed in the simulator.

## Hosted capture command

The Package C hosted renderer gives each case a 393 × 852 window with 59/34 pt safe area insets and writes a 3× PNG. `captureN15N16(_:language:)` runs the six frame fixtures in the table for each of `en_US` and `de_DE`, using UTC and default Dynamic Type. The Updating arc can be at any point in its rotation. The marker opts into the capture. Run from this worktree after building for testing.

```sh
destination='platform=iOS Simulator,id=B2BD91FE-119A-4E7D-B55F-71C4C94E9553'
RYFT_STRICT_WARNINGS=YES xcodebuild build-for-testing -scheme Ryft -testPlan Unit \
  -derivedDataPath build/DerivedData -destination "$destination"

mkdir -p build/scratch/u1-shots
touch build/scratch/u1-shots/enabled
xcodebuild test-without-building -scheme Ryft -testPlan Unit \
  -derivedDataPath build/DerivedData -destination "$destination" -parallel-testing-enabled NO \
  '-only-testing:RyftTests/DirectionPackageCCaptureTests/captureN15N16(_:language:)'
rm build/scratch/u1-shots/enabled
```

Compare the captured PNGs after accounting for the reference’s 8 pt border. Replace each result with Matches, Fixed or Exception once verified.

## Simulator test selection

Use `-only-testing:RyftTests/<suite>` with the same scheme, test plan, destination and derived data path.

- `PresentedRootTests`, `ReduceMotionScanTests`, `DirectionIsolationTests`, `DirectionLiveSourceTests`, `DirectionStringTableTests`
- `DirectionSyncLineTests`, `DirectionLiveCatchUpTests`, `DirectionLiveInputsTests`, `DirectionLiveRefreshTests`
- `DirectionLiveNoDeviceTests`, `DirectionLiveMeasurementTests`, `DirectionTodayLayoutTests`, `DirectionLiveHostedTests`, `DirectionLiveProfileTests`, `DirectionPackageCCaptureTests`, `DirectionComponentCatalogTests`
- `DirectionOldLookSweepTests` joins this selection when the concurrent writer’s file is in the build.

## Review classes

| Class | Diff review and test coverage awaiting simulator execution |
| --- | --- |
| 2 · Stale state | `trackerWithoutValuesShowsOnlyTheShownDaysPendingState` checks both statuses and ignores another day. `pendingDaysAfterFirstImportDoNotBringBackTheBanner` checks that the scoring push clears today's pending state. `trackerNoNightShowsThePlainRecoveryAndTheServedEstimate` checks that the estimate stays on its wake day. |
| 3 · Account switch | The check-in task ID includes `AccountBinding` and the day. `trackerStatusTaskRestartsForAnotherAccountOnTheSameNoNightDay` checks that the task starts for B while A's request is held. `accountChangeClearsThePreviousAccountsTimestamp` covers N15 inputs. |
| 6 · Failure paths | `trackerNoNightDoesNotInviteACheckInAfterAFailedRead` checks the plain instruction after a failed initial read and a failed refresh with a cached prompt. `errorBannerActivatesTheShellRetry` and `retryCanShowUpdatingWhileThePreviousFailureIsStillKnown` cover retry. |
| 7 · Flags | The new Today branch is under the existing Direction root. `trackerNoNightHidesCheckInWithAnOffOrUnknownFlag` covers flag-off and missing recovery flags. `latestNoNightHidesTheNumbersInBothSurfaces` keeps the legacy Today checks. |
| 10 · Wording | `offlineBannerUsesTheDateOnceTheShellClockPassesMidnight` checks EN and DE across midnight in the shell's time zone. `trackerNoNightShowsThePlainRecoveryAndTheServedEstimate` checks the action and instructions, 44 pt targets and VoiceOver. `everyKeyIsComplete` checks catalog coverage, including `today_updating_scores` and `today_waiting_for_sleep`. |
