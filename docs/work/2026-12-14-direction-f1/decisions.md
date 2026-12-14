# Direction F1, ticket A: decisions

2026-12-14 · ios-developer · branch `feat/direction-f1-view-data`.

- **System type only.** The Inter font, its licence, the CoreText registration, `DirectionTypeface`, the `directionTypeface`
  environment, `-DirectionFont` and the controls' Typeface picker are gone. `DirectionTextStyle` builds `.system(size:weight:)`,
  which is what the System choice drew before, so the System captures don't move. The picker's labels were verbatim (Debug
  controls), so no catalog key went with it. `-DirectionFont` is now an unknown argument: it still turns the prototype on (any
  `-Direction…` argument does) and chooses nothing.
- **One input struct per screen, built of plain values.** `DirectionTodayData` (with `DirectionNightData`), `DirectionTrainData`,
  `DirectionFuelData`, `DirectionHealthData`, `DirectionQuickAddData`, `DirectionRecoveryData`, `DirectionSleepDetailData`,
  `DirectionLoadData`, `DirectionAgeData`, `DirectionNutritionData` (Nutrition and Food quality share it, as their frames do),
  `DirectionMuscleData`, `DirectionActivityData`, `DirectionEffortData`, `DirectionNoDeviceData`, `DirectionProfileData`,
  `DirectionOnboardingData` and `DirectionStateData` (request ID, last sync, calibration nights, busy wait, last recorded night).
  Each has an explicit `init` (trap 12). `DirectionAppData` groups them for the shell.
- **Raw values in, formatting in the view.** Anything that depends on the render's locale (dates, decimals, percents, durations,
  clock times, the Recovery drivers' and Ryft Age factors' readouts) is computed by the screen from raw numbers, so a producer
  never needs the environment's locale. Strings a producer can fix (a briefing, a state word, a timeline title) are `String`s it
  looks up. The figure geometry the frames paint (bar heights, gauge bands and needles, hypnogram starts) stays in the inputs:
  it is the drawn data, and the byte comparison needs it unchanged. Ticket B turns the frozen-date keys into keys with arguments.
- **Formatting moved to the view layer.** `DirectionDetailFormat` (`Screens/DirectionDetailFormat.swift`) now also holds
  `integer`, `percent`, `dateLocale`, `dayLabel`, `monthDay`, `releaseDate` and `clock`. `clock` adds a time of day to
  1970-01-01 00:00 UTC instead of the fixture's day: in UTC both give the same `HH:mm`.
- **Screen state.** `DirectionScreenState` (view layer) has the ten states the shell draws. The Debug `DirectionScenario` keeps its
  14 cases and maps to it (`screenState`): announcement and What's new are the device screens plus `showsAnnouncement` /
  `showsWhatsNew`; signed out and the failed sign-in belong to the root and the onboarding.
- **The shell takes `DirectionContent` (the data plus the two bindings a page edits), `DirectionShellState` (screen state,
  loading, busy seconds, announcement, What's new, `generation`) and `DirectionShellActions`** (retry, countDown, settle, checkIn,
  finishEntry, dismissAnnouncement, logOut). Where it used to set `store.scenario = .device` it calls `settle`; the no-device
  Today tap calls `checkIn`. Pages inside keep the existing environment closures (`directionOpen`, `directionFinishEntry`, …).
- **`DirectionStateTiming` stays Debug.** The view layer gets `DirectionLoading`: which screens still load (`pending`, already
  empty unless the scenario is Loading), whether placeholders shimmer, a `run` number that names the timing (it replaces
  `ObjectIdentifier(timing)` as the `.task` id) and `appear(_:)`. The shell puts it in the environment for RYFT Plus and the
  skeletons, which used to read the store from it. The busy countdown and its retry moved into `DirectionScenarioStore.countDownBusy()`.
  `DirectionLoadingScreen` moved to the view layer with its skeleton rows; the shimmer duration is `DirectionStateMetrics.shimmerSeconds`.
- **Onboarding.** `DirectionOnboardingState` (a class) became `DirectionOnboardingFlow`, a value with the same navigation methods,
  edited through a binding. Its `run` replaces the object identity as the stack's `.id`: the store starts a new run where it used
  to build a new object (restart, failed sign-in). The flow's default choices are the frames' preselection.
- **Profile.** `DirectionProfileStore` moved to `Scenario/` (Debug) and produces `DirectionProfileInput`: the values, a binding to
  `DirectionProfilePreferences` and the `DirectionAppIconPicker` (view layer, with `DirectionSystemAppIcons`, the F2 adapter). The
  preferences have no defaults of their own any more; `DirectionProfileFixtures.preferences` is what Reset returns to.
- **The controls stay Debug through a hook.** `DirectionHostControls` (view layer) is a shake detector and a sheet as `AnyView`s,
  in the environment; `DirectionHostControlsModifier` replaces `DirectionShakeControls` and draws nothing without a host. The
  Debug root installs `.debug(store:)`. The shell's own controls sheet and shake responder use the same hook.
- **A defaults writer passes by reference.** T4's write rule allows a writer's call only in a Button action or in a function;
  the producer passes `store.finishOnboarding` unapplied, so the only call stays in the Open Today button's action.
- **`Root/`, `DirectionLaunchSequence` and `DirectionLog` stay Debug.** No view-layer file needs them. `DirectionQuickAddAnchor`
  moved from the launch overlay into the tab bar, which sets it. `DirectionTimingFixtures` stays in `Mock/`.
- **Generated vectors.** `scripts/direction-icons.py` no longer wraps its output in `#if DEBUG`; the four generated files changed
  only by those two lines, so `--check` agrees.
- **Previews.** Every lifted file's `#Preview` (and the dial's preview sample) is inside its own `#if DEBUG`. The onboarding's
  preview file keeps only its `import` outside, so the allowlist test reads it as lifted.
- **`DirectionDebugOnlyTests` is an allowlist** of `Mock/`, `Scenario/`, `Controls/`, `Root/`, `Components/Gallery/`,
  `Design/DirectionSpecimen.swift` and the five `Launch/` files. Listed: wrapped whole. Not listed: must not be wrapped whole.
  A third test fails when a listed path matches no file.

## Ticket B

- Rename the 59 used format keys for the value or phrase they present. The format manifest still indexes each
  entry by its Figma export key and checks the original English and German samples. The optional `key` field
  names the emitted entry, and the generator rejects duplicate output keys. The fixture supplies the daily
  briefing and the sample workout and meal copy. Closed-set labels and the onboarding illustrations keep their
  translations. The catalog has 611 keys.
- Removed catalog keys are `activity_search_sample`, `avatar_initials`, `profile_device_id`, `profile_name`,
  `profile_sources`, `sample_email`, `sample_time_zone`, `sat_dec_12` and `sign_in_providers`. The unreferenced
  date entry was redundant. The other values come from fixture-backed inputs and are shown verbatim.
- Figma has no Coming soon frame. Direction uses a small, muted, monospaced tag made from its existing
  light-mode tokens. Marked entries remain visible with a 44 pt minimum area. They have no tap action or
  button trait, and their VoiceOver labels end with “Coming soon” or “Demnächst”. The shell puts the
  configured areas from `DirectionShellState` into the environment because availability applies across screens
  and presentations. An omitted or unrecognized area leaves the entry available. The gate applies to user
  entry points, so an already selected tab or presented destination stays available to the capture harness.
  Account deletion, consent withdrawal and opt-out controls stay available.
- `fuel` marks the Fuel tab and Quick Add’s Log meal, Scan barcode and recent meal entry. Diary access needs
  its own rollout flag and is outside this beta.
- `nutrition` marks Fuel’s Daily balance card and the Nutrition score card leading to Food quality.
  Nutrition and food quality scores require the protected Nutrition pilot and enough data (data map §3.1).
- `plus` marks the Profile RYFT Plus banner because the contract says the Plus routes are not served yet.
- `ryftAge` marks the Trends tile in Health because the contract describes `/v1/age` as not served yet.
  The age, range and factor figures are samples (data map §3.1).
- `garmin` marks the Garmin row in Profile’s Devices and sync and the direct Garmin action in onboarding.
  The wearable picker marks the direct-connection subtitle and keeps the Garmin checkbox selectable.
  Direct Garmin is a later provider rollout. Apple Health remains available, including for a Garmin wearable.
- Lead fixes after the German pass: the tab bar caps the Coming soon tag like its label and shrinks it to one line
  ("Demnächst" overflowed at AX3); Quick Add tiles fill their grid row, so a tagged tile no longer leaves its row
  ragged. Captures: 61 of 136 English differ from `origin/main`, all at a marker except sub-visible render noise
  (onboarding back-button shadow, the Recovery card gradient dither); navigation tests that pass through Fuel or Plus
  start with no markers.
