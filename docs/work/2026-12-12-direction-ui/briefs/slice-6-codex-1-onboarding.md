# Slice 6 · Codex task 1: the onboarding sequence, the first start, and its captures

Read `briefs/slice-6-common.md` first (and the chain it names). Then the twelve frames (`.tsx`, `.md`, `.png`,
`.interactions.md`) and `decisions.md` D-L50–D-L55.

## Build

1. **Root.** `DirectionRoot` shows the onboarding when `store.start == .onboarding` and the shell when `.app`
   (`Ryft/Direction/Root/DirectionRoot.swift`; keep the relaunch-note branch and the unlock check exactly as they are).
   - Finishing (11 · Open Today) writes `direction.onboarded = true` through `DirectionDefaults`, sets
     `store.scenario` to `.device` after 7a or `.noDevice` after 7b, and sets `store.start = .app`. The swap is an
     opacity transition, `nil` animation with Reduce Motion (`Theme.Motion`-style helper or `reduceMotion ? nil : …`).
   - `reset()` and the controls' Start picker set to Onboarding both show Welcome at once with a fresh onboarding state
     (D-L52). Add `DirectionDefaults.onboardedKey` writes nowhere else.
   - Profile → Log out (`134:1501`) closes the Profile cover and sets `store.start = .onboarding` with a fresh state;
     no key written (D-L52). Remove its README inert row.
   - The controls sheet's verbatim note "Both start options open Today until onboarding arrives in slice 6." goes; the
     rest of that note stays.
2. **The twelve screens** of `slice-6-common.md`, exactly as drawn, in one `NavigationStack(path:)` with a value route
   enum; Welcome is the root. Back circle buttons pop; the back swipe works with the bar hidden (as slices 4–5 did).
   - Welcome: the sample cards (Recovery 82 %, Sleep 91 %, Strain 12.4, "Recovery is high"), the wordmark, the page
     dots (inert, one page drawn).
   - Account: the dark Sign in with Apple replica (D-L9) and the white Continue with Google button; both push Consent.
   - Consent: two check select rows holding state (D-L53).
   - Goal: five radio select rows, single choice, "Prepare for an event" selected at start.
   - About you: four drawn fields and the estimate card; inert (D-L53).
   - What do you wear: six check rows, multiple choice, Apple Watch and Garmin checked at start; Continue → 7a,
     "I don't have a device" → 7b.
   - 7a Connect Garmin directly, 7b RYFT works without a device, 8 Apple Health (the drawn Health Access card with its
     inert Turn On All and toggles), 9 Connected (counts from fixtures), 10 Notifications (two notification previews),
     11 All set (the timeline). Progress ticks exactly as each frame draws them.
   - Each screen has a light `#Preview` from fixtures, VoiceOver labels on every icon button and illustration that
     carries meaning, 44 pt targets, Dynamic Type with minimum heights.
3. **Tests** (`RyftTests/Direction/DirectionOnboardingFlowTests.swift`, plus updates elsewhere):
   - the route model: every forward and Back tap of the table, both branches, D-L51 (Back from 10 after 7b returns to
     7b; "Connect another device" pops to 6 with no duplicate);
   - finishing: after 7a the scenario is `device`, after 7b `noDevice`, `start == .app`, `direction.onboarded` is true
     in a test suite's own defaults; nothing else is written (compare the suite's keys before and after);
   - reset and the Start picker return to Welcome with the frames' selections; Log out returns to Welcome and writes no
     key;
   - the choices hold across a push and a pop;
   - one hosted test: a root with `-DirectionStart onboarding` shows Welcome, and with `app` shows Today.
   - Update every test that pins a count or a list (scenario/start tests, `DirectionPresentedRootTests`, the shot list,
     isolation scans; trap 7). Keep `DirectionNoSideEffectsHostedTests` and the T-tests green: they now render the
     onboarding for `start = onboarding`.
4. **Captures** as `slice-6-common.md` → Captures.
5. **README**: the "Not yet built" sentence about onboarding goes; add a short "Onboarding" paragraph in the style of
   the others (how to reach it: shake → Reset the prototype or Start: Onboarding; the branch at What do you wear; Open
   Today); add this slice's inert controls; add a "Not yet built" line: after "I don't have a device", Today shows the
   device fixtures until the No device screens arrive in slice 7.

## Before you finish
Run the gate (`slice-6-common.md` → Gate) until it passes, then read your own diff against the review classes
(3, 7, 8, 10 applicable; 1, 2, 4, 5, 6, 9 not: no data leaves the phone) and fix what you find.

## Report (under 400 words)
As `slice-2-common.md` → Report, plus: every inert control, every string key used that the frame shows, any drawn
string without a key, the frame values you could not take from the read, every new or changed test identifier, and the
last line of each gate step.
