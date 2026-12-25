# Direction companions

This is a native DEBUG pilot on the first-week branch. The release sign-in flow and
signed-in accounts have no companion data source. No SDK, capability, system prompt,
analytics event, new API call or durable preference is involved.

## Try it

- Use the Ryft scheme in Debug. In a signed-out test session add `-RyftDirection 1 -RyftCompanions -demoMode NO`.
  Get started offers six choices or an immediate skip before the existing week preview.
  The account shortcut and forced sign-in bypass the picker. Back keeps the choice within
  this attempt. Returning to Welcome drops it. Do not sign in to test the sample XP.
- With `-RyftDirection 1 -RyftCompanions -demoMode YES -RyftTab today` the demo starts
  without an active companion. Open Profile → Companion, choose a character, then
  simulate the step from level 9 to 10. Changing the character keeps the sample progress.
  With an eligible daily brief, dismiss the initial welcome card to see the illustration
  and open either the companion or the existing recovery detail. Text only keeps the
  standard brief. Off removes companion content from Today. Relaunch clears the sample.
- The “Choice to progress” preview in `CompanionStudio.swift` links the selection
  directly to a fixture day. The “Motion studio” preview provides phase selection,
  a shared timeline, slow motion, scrubbing, and all 30 forms. Only explicit taps play
  a single short gesture in the picker and profile. No continuously running thumbnail clocks.

## Today panorama

Open the Day panorama preview in CompanionDayStudio.swift. Select a character and
level, scrub from 05:00 to 23:00 or play the 30-second pass. In a demo session the
device clock controls the light. The 23:00 and 05:00 palettes meet across midnight.
The scene follows an active workout independently of the light. A missing or
interrupted daily brief, text-only mode and off keep the standard row.

The figure and level open the existing companion panel. Available actions lead to
recovery, load, sleep planning or the running session. Movement and water are hints.
Only the visible panorama loops. The picker and profile still require a tap.

CompanionPanoramaFigureTests samples each of the 180 CSV combinations at six
points, including the loop boundary. When build/DayReview exists, it also writes
contact sheets at 1.125 and 3.8 seconds. Keep continuous motion approval separate
from automated samples.

## Data boundary

The signed-out draft has an attempt ID, an optional character and an explicit decline.
It ends with the sign-in view. No unknown or returning account can inherit it. The
demo sample lives inside the existing owner boundary. Profile and Today share the
same binding. The one brief uses the original subtitle and recovery action. Normal
check-in, sync, calibration, welcome and missing-data states retain priority.

The example uses 480 XP at level 9 and 500 at level 10. Its bar measures the current
interval, so 80% becomes 0% toward 600. Only the simulation button advances it.
This is a fixture, not a proposed wire schema. The platform needs to establish
authenticated ownership, conflict rules and confirmed awards before any rollout.
See [API requests](../../API_REQUESTS.md#optional-direction-companions-open-2026-12-23).

## Verification

[Animationsmatrix.csv](Animationsmatrix.csv) preserves the supplied 180 acceptance
rows. The automated test reads all rows, compares the six characters, five stages and
six poses, renders at 0, 0.5, 1.3, 2.8, 3.8, 5.8 and 6 seconds, checks transparent
edges and compares both ends of each loop. Create `build/Companions/` before running
`CompanionTests` and `DirectionCompanionUITests` locally for contact sheets and captures.
The CSV stays open for manual motion approval. One frame and edge checks cannot
establish gesture quality at every instant.

The UI tests exercise welcome, all six choices, skip, back, existing account bypass,
demo profile, simulated level change, character swap, Today and Text only. The existing
week test runs without the switch. Hosted tests cover both languages, selected traits,
tap targets and a small AX3 layout. A physical-device pass for VoiceOver, Reduce Motion,
power use, backgrounding and Instruments remains open.

Outside this pilot are profile synchronization, mission tracking, real awards,
notification delivery and additional coaching surfaces. No new health write is made.
