## 2026-12-22 · RYFT mark and cold-start reveal

Branch `feat/ryft-mark`

### Done
- **Device approval.** The owner tested V4 on iPhone and approved the light launch and looping Welcome.
- **Icons.** The three approved PNGs fill all nine icon slots and the three picker previews, byte-identical to
  `docs/brand/ryft/AppIcon.appiconset/`. A chosen icon fills its Any and Dark slots; every Tinted slot is Tinted.
  `make icon` reproduces them.
- **Wordmark.** `DirectionWordmark` is generated from `docs/brand/ryft/RYFT-Ink.svg` (284 × 67); the generator
  normalises the view box origin and the translations. Every Direction consumer goes through `DirectionWordmarkView`
  and keeps the aspect. The legacy marks are unchanged.
- **Reveal.** [ADR 0017, Direction amendment](../adr/0017-launch-sequence-is-a-root-overlay-that-never-gates-startup.md#direction-amendment--2026-12-22)
  records the owner's revised timing decision. Every eligible full-motion cold start plays the complete
  2.96 s sequence from the first visible frame. Reduce Motion, Low Power Mode and VoiceOver keep their
  existing fades and process-relative deadline. Resolved legacy behaviour is unchanged.
- **Readiness.** The mounted root targets the first local Today frame or lasting destination within
  1.5 s of process start. Readiness never extends or shortens the full-motion reveal.
- **Measurement.** Foreground Direction and pending launches report actual content and removal milliseconds
  in `dev.timkrebs.ryft` / `launch`, with `-1` for missing values. Explicit Debug `-RyftLaunchSequence play`
  is a visual preview from the first frame and emits neither sample. Release keeps the process origin.

### Earlier deadline correction checks
- 253 tests in 24 suites passed on the dedicated RYFT mark simulator. This includes launch policy, timing,
  drawing, interruptions, accessibility, hosted destinations and source scans. The full Unit plan was not rerun.
- All 36 hosted captures at 1179 × 2556 matched the earlier PNGs byte for byte, including the first-run
  splash at 1.81 s. The test clock pins these frames. They do not measure cold-start performance.
- Standalone Swift checks passed 143 tests in 11 suites. Evidence is in `build/evidence/t2/headroom/`.
- `git diff --check`, the Direction vector check and scoped SwiftFormat passed. The queued `make lint` and
  Release rebuild were left unrun due to host memory pressure.

### Before the deadline correction (Simulator, iPhone 18 Pro, iOS 27.2)
- Debug test build: no warnings in our code. Release build: succeeded, no warnings in our code.
- 355 tests in 29 suites (launch, reveal, icons, scans, live hosted) passed on the initial implementation. The whole Unit
  plan was stopped by the session's time limit after 4,500 tests with no failure; it did not finish.
- `make lint` and `make style` passed.
- 36 hosted frames (9 moments × English and German × default and AX5) in `build/evidence/t2/frames/`.
- In Debug demo runs without a cached day, content arrived at 2,845–2,997 ms from process start and playback
  skipped. The previous forced-play harness recorded 2,040–2,143 ms to removal from app initialization.
  Those historical values cannot establish current process-start performance.

### Open
- Actual post-correction cold-start times on an iPhone, cached-day readiness and VoiceOver focus on device
  remain unverified. A busy main thread can delay removal beyond its scheduled deadline.
- The initial reviewers did not re-review round 2 or the deadline correction.

### Blocked on the owner
- None. The owner removed the two-second ceiling for all eligible full-motion cold starts.

## 22 December · Welcome motion

Live sign-in and the Debug onboarding fixture share one looping stage. The launch model owns
one claim across scenes and sign-in identities. The clock starts on active, uncovered Welcome.
Leaving the screen or losing activity ends the run. Reduce Motion, VoiceOver and Low Power Mode
consume the claim with a static dial. Both actions remain available during playback.

The six Figma poses use the existing approved first-page copy and the new vector RYFT mark.
The three 1.5 s pillar turns remain. Sleep departs the centre on a new bearing, putting its dot
at 120° in the Strain pose. From 5.4 to 7.0 s all three arms turn 44° clockwise, 120° apart.
Their speed falls continuously from 80°/s to zero. The initial gather has a 30 ms stagger.
At 6.26 s the arcs share the same radius and sweep. The tile enters as the ring expands to rest.
The former second and third screenshot names remain aliases for the Sleep and Strain poses.

The dial holds until 8.5 s. The centre tile fades and shrinks over 360 ms as the ring unlocks.
The coloured arcs unwind into their original slanted pills by 10.1 s. After a 300 ms pause the
cycle repeats at the 0.9 s pose. The 9.5 s loop uses one monotonic start and no timer. Only the
first pass grows the pills. Navigating away freezes the departing pose during the push.
The logo clears before the Welcome header appears. Both use dark ink on the light launch surface.

The five unused keys remain in the catalog and generator inputs pending separate string work.

- `understand_your_nights`
- `see_how_long_and_how_well_you_slept_and_when`
- `train_and_eat_for_the_day_you_have`
- `log_workouts_and_meals_in_seconds_ryft_sets_`
- `welcome_page_position`

### Additional device checks

Quantitative frame times and a full accessibility pass remain open. Check both actions during playback, returning from Account
and resuming after backgrounding. Confirm the dial from first appearance with each reduced setting,
heading-first VoiceOver focus, German copy and scrolling at the largest text size with fixed buttons.

### Earlier Welcome verification before iPhone feedback

Four standalone Swift geometry and timing tests passed. The hosted Welcome test source type-checked
against the simulator app module after moving its scene fixture to file-visible scope. All 16 touched
Swift files passed SwiftFormat, with no SwiftLint source warnings. String and vector checks passed.

The hosted run on RYFT mark verified cover gating in both roots, skipped-cover Debug playback,
one exact playback deadline, no replay after scene changes or root recreation, both actions during
playback and no timeline sampling at rest. The SwiftUI timeline recorded 380 update intervals,
median 16.67 ms and p95 16.74 ms. Device presentation times remain unmeasured.

Local evidence under `build/evidence/welcome/` includes 28 Welcome PNGs in `frames/`, 36 launch
PNGs in `reveal/` and 20 live onboarding captures in `live/`. English and German at default and
AX5 each have six distinct poses and a matching static dial from a reduced playback claim.
The provider test assumed the CTA scrolled with the copy. Its replacement checks on-screen bounds
below the scroll area, button traits, target size, activation and the same two providers.

The 136-test run in 20 suites had one failing test across its three auth entries. After correcting
that test, all 13 tests in the focused rerun passed, including all three entries. See
`welcome-final.log` and `welcome-live.log` in the same evidence folder.

### Earlier checks after the first iPhone review (V2)

The earlier 1,480 ms reveal held the complete word for 380 ms. The DEBUG preview alone got
a fresh budget at its first frame, bounded by the existing cold-start timeout while waiting. The
animated path scaled to fit at least 1,050 ms. Reduced playback kept its previous timing.

Welcome shared one 6,750 ms duration between its drawing and the cancellation deadline. Incoming
labels wait for the previous label to clear. As each stroke gathers, its orbit velocity carries into
the opening arc. A short tangent keeps the round cap valid below 0.001 pt of arc length.

The native checks under `build/evidence/motion/` found no empty outlines or intersections in 1,621
samples at 240 Hz. The largest outline edge shift in the final 60 Hz frame was 0.113 pt, then zero.
At the R's final path switch the 2× coverage comparison found no changed pixels. The three white
letters fit inside the completed wipe before the clip is removed.

The final Debug simulator run passed 157 tests in 15 suites on RYFT mark. See
`build/evidence/motion/motion-final.log`. It recorded 406 SwiftUI update intervals with a 16.67 ms
median and 16.70 ms p95. These measure simulator timeline updates. Device frame presentation
and actual process-start latency still need separate measurement. The new captures are in
`build/evidence/motion/frames/` (28 Welcome PNGs) and `build/evidence/motion/reveal/` (36 launch PNGs).

### Second iPhone review (V3)

The dedicated Debug simulator run passed 160 tests in 15 suites before the final Welcome adjustment.
See `build/evidence/motion-v3/motion-v3-final.log`. The 36 launch exports in `reveal/` include the
retimed intermediate poses. Compared with V2, 32 PNGs matched byte for byte. Each of the four morph
captures differed by one channel level at 11 of 3,013,524 pixels. These pinned samples verify the
drawing. They cannot establish process-start latency on a device.

The final drawing checks sampled 1,681 frames at 240 Hz. No empty strokes, stroke collisions or
visible tile intersections occurred. Sleep left the centre clockwise. Each arm slowed in all 384
intervals from 5.4 to 7.0 s. The largest outline edge shift over the final 60 Hz frame was 0.0017 pt
or less, then zero. See `spin.log`, `glide.log` and `film-final.log` in the same folder.

The focused retest passed all 17 tests in both Welcome suites (`welcome-clockwise.log`). The
419 simulator timeline intervals had a 16.67 ms median and 16.73 ms p95. These are SwiftUI updates,
not device presentation times. Of the 28 PNGs in `welcome-final/`, only Strain and assembly changed
from V2. In English and German at default and AX5, the resting dial and reduced frame matched exactly.

### Welcome loop and light reveal (V4)

The first run passed 165 of 166 tests across 16 suites. A recreation test observed a clock read
across two hosted windows. It now unmounts Welcome explicitly, checks that the timeline stops
and verifies the recreated screen makes no further clock reads. The focused retest passed all
33 tests in five suites, including the frozen departure, both controls, dark-window launch colours
and the word-first exit into live and Debug Welcome. See `build/evidence/motion-v4/handoff.log`.

The same folder contains `loop.log` and `geometry.log`. At 240 Hz all 4,777 samples across two
loop joins were free of intersections between strokes and with the visible tile. The simulator
sampled 660 SwiftUI update intervals across the first join (16.67 ms median, 16.72 ms p95).
The 40 Welcome PNGs in `final/frames/` preserve all 28 earlier V3 references byte for byte,
including the reduced dial. The returned pills match the opening pose. The 40 PNGs in
`final/reveal/` include the exit into Welcome in English and German at default size and AX5.
