# Direction week motion coverage

## Integrated changes on 4f26640f

The candidate adds these interactions to the frozen T6 work below.

- Today’s My Focus press, workout selection marks and Add, and check-in ratings use the 105 ms selection timing.
- The Health focus caption, exercise count and confirmed sport label crossfade in 90 ms. The sport label waits for the picker to close.
- The goal and icon choices build once, within 460 ms. Search results and long lists stay still.
- Recovery’s driver rows fade in once on the real detail page. Manage opens and closes in 230 ms.
- The preview advances through four segments. Setup keeps About You together in segment 1, Wear in 2 and connection or crash reporting in 3. Individual profile questions change the title and content within the first segment.
- Existing Welcome, tab, sync, workout and recording motion stays in place. Check timing, reduced motion and accessibility on the [device checklist](device-checklist.md).

---

## Frozen wt-week snapshot, ticket T6

The rest of this report describes the source snapshot before integration. Its coverage gaps refer to that snapshot.

State of `feat/direction-week` in `build/wt-week`, 2026-12-23, uncommitted. This note says where the week's motion language
(plan.md, decision 2) now runs in the live Direction app, where it does not, and why. "Not covered" is a result, not a gap in
the note.

## What changed

Six shared controls, one new design file, no screen file. Every change is on a control's own drawing and is keyed to one
value, so nothing plays when a control appears or scrolls back into view.

| Control | Before | Now |
|---|---|---|
| `DirectionToggleStyle` (every switch, also inside `DirectionSettingsRow`) | `DirectionMotion.select`, 150 ms ease-in-out, off under Reduce Motion only | `directionSelectionStep(isOn)`: 105 ms ease-out |
| `DirectionSegmentedSwitch` | `DirectionMotion.select`, 150 ms, off under Reduce Motion only | `directionSelectionStep(selection)`: 105 ms ease-out |
| `DirectionSelectRow` (radio and check) | no animation: outline and mark swapped at once | 105 ms on the mark and on the outline, as `DirectionChoiceCard` has it |
| `DirectionFilterChip` (pills, dot chips, the Health focus tiles) | no animation | 105 ms on the chip's face: fill, label ink, outline |
| `DirectionActionButton` with its own disabled palette (`disabledOpacity: 1`) | grey and Volt swapped at once | 105 ms, keyed to the palette it is given |
| `DirectionDisclosure` | `DirectionMotion.collapse`, 250 ms ease-in-out, for the group and for the scroll that reveals it | `DirectionMotion.Week.followUp`: 230 ms ease-out, both |

New: `Ryft/Direction/Design/DirectionMotion+Controls.swift` with `DirectionMotion.Week.followUp(reduceMotion:)` and the
modifier `View.directionSelectionStep(_:)`. Nothing in `DirectionMotion.swift` or `DirectionMotion+Week.swift` was edited.

The reduced form is now `DirectionInteractionMotion().reduceMotion` on all six: Reduce Motion, VoiceOver, Low Power or the
quiet flag show the final state at once. For the switch and the segments this is wider than before (they used to animate
under VoiceOver and in Low Power Mode).

Not changed by any of this: layout, sizes, hit areas, haptics, accessibility labels, values and traits, and when an action
runs. No hit testing is delayed or switched off.

## Decisions a reviewer should know

1. **The button.** Only a button that is handed its own disabled palette changes in 105 ms. Those are the journal's Save,
   Add activity's Save and the week pages' primary action (T1's bar already animated that one from outside; the step is
   the same). The 60 % dim of every other `DirectionActionButton` is unchanged and still swaps at once. Reason: that dim
   is also what a save in flight and the workout's "finishing" produce, and the workout has its own change token on
   `feat/direction-motion-a` (`workoutChange`). Covering the dim is a one-line change in `DirectionActionButton`
   (key the step to `isEnabled`), but it would also ease those request states. That is a call for the lead.
2. **The step is keyed to the palette, not to `isEnabled`.** A save that disables the button without changing its colours
   (the journal while it writes, Add activity once it has finished) stays an instant swap, so there is no cross-fade of
   two identical buttons.
3. **No staggered appear in the live app.** See "Staggered lists" below.
4. **The disclosure has no token of its own in the recording.** I mapped it to the follow-up (230 ms, ease-out) without
   the 320 ms wait, because nothing draws before it. It is 20 ms shorter than before and starts at once; the curve is the
   visible difference.
5. **Written as `reduceMotion ? nil : …`.** `ReduceMotionScanTests` proves that form without an allowlist entry, so the two
   calls in the disclosure and the one in the modifier ask the helper for its animation with `reduceMotion: false`.

## Survey

Every place under `Ryft/Direction/Components`, `Ryft/Direction/Controls`, `Ryft/Direction/Screens` and `Ryft/DirectionLive`
that animates a state change, with what it uses today. Class **a**: a shared control's selection, enable or state swap that
should speak the language. Class **b**: approved custom motion, a timer, a clock, sync progress, or system navigation and
sheets. Class **c**: not worth touching. `Ryft/Direction/Controls` holds only the Debug controls sheet and the shake
responder; neither animates anything.

### Components

| Place | File | Today's token | Class | Done |
|---|---|---|---|---|
| Switch thumb and track | `Components/Controls/DirectionToggleStyle.swift` | `select` 150 ms | a | moved to the 105 ms step |
| Segment thumb, label weight and ink | `Components/Controls/DirectionSegmentedSwitch.swift` | `select` 150 ms | a | moved to the 105 ms step |
| Select row outline, radio and check mark | `Components/Controls/DirectionSelectRow.swift` | none | a | 105 ms step added |
| Chip fill, ink, outline | `Components/Controls/DirectionFilterChip.swift` | none | a | 105 ms step added |
| Action button, enabled and disabled look | `Components/Controls/DirectionActionButtons.swift` | none | a | palette buttons only; the 60 % dim is left (decision 1) |
| Press feedback (`DirectionPressStyle`) | same file | press at once, release `select` 150 ms | c | left: feedback, not a selection. Used by Quick Add, the score zoom and the choice card |
| Disclosure group and its scroll | `Components/Controls/DirectionDisclosure.swift` | `collapse` 250 ms | a | moved to `Week.followUp` 230 ms |
| Choice card outline and radio | `Components/Controls/DirectionChoiceCard.swift` | `Week.selection` | a | T1's, not edited |
| Stage indicator | `Components/Controls/DirectionStageIndicator.swift` | `Week.titleCrossfade` | a | T1's, not edited |
| Tab bar active item | `Components/Controls/DirectionTabBar.swift` | none | b | not edited (tab bar; file changed by the motion branch) |
| Pull to refresh settling | `Components/Controls/DirectionPullToRefresh.swift` | `banner` 250 ms | b | not edited |
| Field's value overlay on focus | `Components/Controls/DirectionLabeledField.swift` | none | c | left |
| Usual-range marker settling | `Components/Instruments/DirectionUsualRangeRuler.swift` | `DirectionGaugeMotion.reveal` 400 ms | b | not edited |
| Ring, bars, bar rows, numbers | `Components/Instruments/DirectionScoreRing.swift`, `DirectionBars.swift`, `Components/Surfaces/DirectionBarRows.swift` | `DirectionValueMotion` 240 ms, numeric text | b | not edited (value roll-ups) |
| Sleep dial | `Components/Instruments/DirectionSleepDial.swift` | removes animation under Reduce Motion | b | not edited |
| Catch-up banner copy, progress, sweep | `Components/Surfaces/DirectionCatchUpBanner.swift` | opacity content transition, `DirectionValueMotion`, `TimelineView` | b | not edited (sync progress) |
| Workout pill clock | `Components/Surfaces/DirectionWorkoutPill.swift` | `TimelineView` each second | b | not edited |
| Launch fade | `Components/Surfaces/DirectionFade.swift` | linear fade under Reduce Motion | b | not edited |

### Screens

| Place | File | Today's token | Class | Done |
|---|---|---|---|---|
| Sheets, covers, workout start, tab paths | `Screens/DirectionAppShell.swift` | `presentation` 280 ms, `overlay` 200 ms, move and opacity transitions, `withTransaction(disablesAnimations)` | b | not edited (tab container, covers, system navigation; file changed by the motion branch) |
| Sync line in and out | `Screens/DirectionSyncLine.swift` | `bannerTransition` | b | not edited |
| Splash wait fade | `Screens/DirectionSplash.swift` | own fade | b | not edited |
| Welcome card in and out | `Screens/Today/DirectionToday.swift` | `banner` in, `collapse` out, move and opacity | b | not edited |
| Score entrance | `Screens/Today/DirectionScoreMotion.swift` | `DirectionGaugeMotion.reveal` with slot delays | b | not edited |
| Score and tile numbers | `Screens/Today/DirectionTodayScores.swift`, `Screens/Health/DirectionHealthTiles.swift`, `Screens/Health/DirectionHealth.swift` (RYFT Age), `Screens/DirectionDetailFormat.swift` | numeric text, 240 ms | b | not edited |
| Trend scrubbing | `Screens/Health/DirectionTrendInspection.swift` | no animation; the tick is off when quiet | c | left |
| Recording pause, review, clock | `Screens/Activity/DirectionRecordingPage.swift` | `overlay` 200 ms, `TimelineView`, `withTransaction` | b | not edited (outdoor recording) |
| Pushes, pops, dismissals | `Screens/Details/DirectionDetailPage.swift`, `Details/SelectActivity/DirectionSelectActivity.swift`, `Profile/DirectionProfile.swift`, `DirectionProfilePage.swift`, `DirectionRyftPlus.swift`, `DirectionDirectConnection.swift`, `Train/DirectionTrainBrowser.swift` | `withTransaction(disablesAnimations)` around system navigation | b | not edited |
| Scroll to a Profile row | `Screens/Profile/DirectionProfile.swift` | `quick` 250 ms | c | left |
| "Manage" expanding on a direct connection | `Screens/Profile/DirectionDirectConnection.swift` | `collapse` 250 ms | a | **not moved**: the file is changed by `feat/direction-activity-garmin` |
| Loading shimmer | `Screens/States/DirectionSkeleton.swift` | repeating shimmer | b | not edited |
| Workout sheets, rest, focus, summary, confirmation | `Screens/Workout/DirectionWorkout.swift` | `presentation`, `overlay`, `workoutSlide` 300 ms, sync-banner duration, transitions, `TimelineView` | b | not edited |
| Set confirmation pulse | `Screens/Workout/DirectionWorkoutControls.swift` | `phaseAnimator` with `select` | b | not edited |
| Journal day chooser in and out | `Screens/NoDevice/DirectionJournalDayChooser.swift` | scrim opacity, move from the bottom | b | not edited (a sheet's presentation) |
| Journal settings overlay | `Screens/NoDevice/DirectionJournalSettings.swift` | `overlay` 200 ms, opacity | b | not edited (also changed by the motion branch) |
| Week pages: stage crossfade, option build-up, charts, lead, highlights, first step | `Screens/Onboarding/DirectionStagePage.swift`, `DirectionPreviewPages.swift`, `DirectionPreviewExamples.swift`, `DirectionPreviewWeekPage.swift`, `DirectionAboutYouPages.swift` | the `Week` tokens and helpers | a | T1's and T3's, not edited |
| Intro progress segments | `Screens/Onboarding/DirectionIntro.swift` | `select` 150 ms | a | **not moved**: `Screens/Onboarding` belongs to other tickets |
| Completion steps | `Screens/Onboarding/DirectionOnboardingCompletion.swift` | `quick` 250 ms | b | not edited |
| Welcome loop, interlude | `Screens/Onboarding/DirectionOnboardingWelcome.swift`, `DirectionInterludes.swift`, `DirectionWelcomePicture.swift` | `TimelineView`, `Reveal.step` | b | not edited |
| Route art | `Screens/Onboarding/DirectionActivityRouteArt.swift` | `presentation` at 0.42 speed, `Reveal.step` | b | not edited (E's) |
| Onboarding pushes | `Screens/Onboarding/DirectionOnboarding.swift`, `DirectionOnboardingActions.swift` | `withTransaction(disablesAnimations)` | b | not edited |

Empty, error and content states: `DirectionMotion.stateSwap` exists, and nothing uses it. Every state message swaps at once
today, so there was nothing "already animating" to move.

### DirectionLive

| Place | File | Today's token | Class | Done |
|---|---|---|---|---|
| Sync line and pull-hide | `DirectionLive/DirectionLiveRoot.swift` | `bannerChange` | b | not edited |
| Account switch, recording cover | `DirectionLive/DirectionLiveRoot.swift`, `DirectionLiveRecording.swift` | `transaction` without animation, `withTransaction` | b | not edited |
| Journal pages and day chooser | `DirectionLive/DirectionLiveJournal.swift` | `presentation` 280 ms, `overlay` 200 ms | b | not edited (page and sheet presentation) |
| Effort overlay after a workout | `DirectionLive/DirectionLiveWorkout.swift` | `presentation`, opacity | b | not edited |
| First-run step change | `DirectionLive/DirectionLiveGates.swift`, `DirectionLiveTrackers.swift` | `quick` 250 ms with the onboarding transition | b | not edited (owned by other tickets) |
| Sign-in path | `DirectionLive/DirectionLiveSignIn.swift` | `withTransaction(disablesAnimations)` | b | not edited (owned by T2) |

## Coverage by section

"Uses the language" names only what the user can see change in 105 ms or 230 ms on that screen today.

### Today
- **Uses the language:** nothing. Today has no switch, segment, select row, chip or disclosure.
- **Left on purpose:** the score entrance, the numbers' roll-up, the welcome card's slide, the sync line, pull to refresh,
  the tab bar, the score zoom's press feedback.
- **Not covered:** an announcement card leaving (it goes at once, as before). "What's New" has no disabled action.

### Recovery
- **Uses the language:** nothing. The detail page has no selection control.
- **Left on purpose:** the usual-range marker's settle and the numbers.
- **Not covered:** the charts. No chart in the live app uses the chart reveal; it runs on the onboarding examples only.

### Sleep
- **Uses the language:** the "Biometrics" disclosure on the sleep detail (230 ms, ease-out, with its scroll). Switches on the
  bedtime and wind-down pages (see settings).
- **Left on purpose:** the sleep dial, the stage bars' value animation, the numbers.
- **Not covered:** Add sleep's Save (60 % dim, at once); the stage chart has no reveal.

### Strain
- **Uses the language:** the cardio-details disclosure on the load page (230 ms).
- **Left on purpose:** the load dial and the numbers.
- **Not covered:** the effort page: its scale is a custom drag control, and its Save has the 60 % dim.

### Health
- **Uses the language:** the "My focus" tiles (`DirectionFilterChip`): Cloud to Volt in 105 ms.
- **Left on purpose:** trend scrubbing, RYFT Age's number, the tiles' numbers.
- **Not covered:** the card under the tiles swaps its content at once, as before. Trend charts have no reveal.

### Train
- **Uses the language:** muscle groups: the Sets and Freshness segments and the muscle chips with a dot. Select activity: its
  chips.
- **Left on purpose:** the Train feed (a scrolling list), history paging (system navigation).
- **Not covered:** rows of the feed and of the history; the history's disabled arrows (plain buttons, at once).

### Workout
- **Uses the language:** only what a shared control draws itself: the "Apple Health" switch on the summary, the "also change
  the plan" switch in the picker, the kind radio rows of a custom exercise.
- **Left on purpose:** everything the workout animates: the slide, the cover, rest, finish and focus sheets, the set
  confirmation, the clocks, the pill, the effort overlay. The motion branch gives it `workoutChange`.
- **Not covered:** the picker's rows and their pick mark (a lazy list with its own drawing), its Add button and the finish
  sheet's buttons (60 % dim).

### Journal
- **Uses the language:** each habit's No and Yes segments (105 ms) and Save turning from grey to Volt with the first answer
  (105 ms): the selection and the button it enables change together. In journal settings: the habit and reminder switches
  and the reminder kind's radio rows.
- **Left on purpose:** the day chooser coming up and leaving, page changes, the settings overlay's fade.
- **Not covered:** the count steppers and their disabled look; the day chooser's check mark; "Skip today" dimming while
  the journal saves.

### Profile
- **Uses the language:** the goal page's radio rows (sample and live), the app icon rows, the report form's category rows
  and its diagnostics switch, "Strength workouts" under data sources.
- **Left on purpose:** pushes and pops, the scroll to a row, RYFT Plus.
- **Not covered:** "Manage" on a direct connection (still 250 ms ease-in-out; file changed by the Garmin branch); Save in
  the profile editor and Send in the report form (60 % dim); the goal and app icon pages do not build up.

### Settings
- **Uses the language:** every switch row, because `DirectionSettingsRow` draws the shared switch: notification categories,
  the wind-down reminder, auto-advance, save to Apple Health, large numbers in the sample profile.
- **Left on purpose:** system navigation.
- **Not covered:** units and language are read-outs, so there is no option list. The notification page does not build up.

### Activity
- **Uses the language:** Add activity's Save turning from grey to Volt (105 ms); the sport picker's filter chips; the
  "Live Activity" switch on the recording page, because it is the shared switch (see "For Tim on a device").
- **Left on purpose:** the recording (pause, clocks, review), the route art, the location page.
- **Not covered:** the sport picker's rows, their check mark and any build-up (file changed by the motion branch, and the
  list is filtered while it scrolls).

### Sheets
- **Uses the language:** what a sheet holds of the controls above. The morning check-in's entry pills are filter chips, so
  they change in 105 ms.
- **Left on purpose:** system presentation and detents, the confirm sheet, the custom overlays (journal day chooser, journal
  settings, the workout's sheets).
- **Not covered:** Quick Add's tiles (no selection, and no build-up: a lazy grid in a file the motion branch changes); the
  check-in's Save (60 % dim).

### Onboarding
- **Uses the language:** T1's and T3's pages by their own code. Through the shared controls, without any edit there: the
  consent rows' check marks, the milestone's goal rows, the stage bar's primary action (a palette button).
- **Left on purpose:** the Welcome loop, the interlude, the route art, the first-run step transition, completion.
- **Not covered by this ticket:** everything written in `Screens/Onboarding` and the live onboarding files. The intro's
  progress segments still use 150 ms.

## Staggered lists

Not applied anywhere in the live app by this ticket. The brief named the goal, units and notification pages, the sport picker
and Quick Add. Checked one by one:

| List | File | Why not |
|---|---|---|
| Goal page (sample and live), app icon page | `Profile/DirectionProfilePage.swift`, `DirectionProfileLivePages.swift` | both changed by the motion branch (62 and 47 lines); a build-up needs an index and a flag per list, which is more than a one-line additive change |
| Notification page | same files | same; and its rows are switches in grouped cards, not single options |
| Units | same file | read-outs only, no options |
| Sport picker | `Activity/DirectionSportPicker.swift` | changed by the motion branch; grouped rows that are filtered by search while the list scrolls, so a build-up would play again |
| Quick Add | `QuickAdd/DirectionQuickAdd.swift` | changed by the motion branch (45 lines); a lazy grid |
| Report form categories, custom exercise kinds | `Profile/DirectionReportForm.swift`, `Workout/DirectionWorkoutPicker.swift` | no collision, but they are two or three rows in the middle of a form; building up only them would leave a hole in a page that is otherwise there at once |

Once the motion branch is merged, the goal and app icon pages are the clean candidates: each is one `ForEach` of select rows
on a page that is built once. `directionStaggeredAppear(index:count:active:)` is ready for them.

## Collisions

`diff -rq` against `build/wt-pr275` (`feat/direction-motion-a`) and `build/wt-pr276` (`feat/direction-activity-garmin`), and
`git diff` of both branches against their merge base: the six control files I edited are identical in both worktrees
(`DirectionDisclosure.swift` does not exist yet in `wt-pr275`, whose base is older). No file that either branch changes was
edited. `DirectionTokenTests.swift` is changed by the motion branch in another test (`contrastFigures`), not in the lines I
touched.

## Tests

- New: `RyftTests/Direction/DirectionWeekMotionTests.swift`. The recording's values; every helper nil when reduced; the
  modifiers drawing the final state when reduced (rendered); the four conditions folding into the reduced form; which
  controls take the step; the approved-motion files naming none of the week's helpers; no build-up beside a lazy container;
  and a scan that fails on any `.animation(` without `value:` in `Ryft/Direction` and `Ryft/DirectionLive`, with planted
  cases.
- Changed: `DirectionTokenTests.controlAndPresentationMotion` pinned `DirectionMotion.select` in the switch and the segments.
  It now pins the step there. The token itself is still pinned at 150 ms (the press feedback uses it).

## For Tim on a device

Timing cannot be judged in the simulator. Worth a look:

1. A switch and the journal's No and Yes at 105 ms ease-out instead of 150 ms ease-in-out: quick enough, not abrupt?
2. A radio row (Profile, goal): the mark and the outline fading in 105 ms where they used to jump.
3. The journal: answer the first habit and watch Save turn Volt together with the segment.
4. A disclosure on the sleep detail and on the load page: opening and closing at 230 ms ease-out.
5. The "Live Activity" switch on the outdoor recording page. It is the shared switch, so it is 45 ms quicker than what was
   approved with the outdoor work. Nothing else on that page changed.
6. Add activity: if a validation line appears in the same moment Save changes colour, check that Save does not glide while
   the rest of the form jumps. The step is on the button, and a button that moves in the same update moves with it.
