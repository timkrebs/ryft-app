# Plan: the Direction prototype, slices 1–10

Source of truth: `owner-prompt.md`, amended by D-A0 in `decisions.md` (no push, no PR; the device is the acceptance
test). Branch `feat/direction-ui`, worktree `app/.worktrees/direction-ui`, one local commit per slice, one lead
session per slice (D-A1). Entry design: `entry.md`. Figma index: `figma/frames.md`, call log: `figma/calls.md`.

## Rules for every slice

- **Writes** only in the owner prompt's paths: `Ryft/Direction/**`, `RyftTests/Direction/**`, this folder,
  `docs/status/2026-12-12-direction-ui.md`, `scripts/direction-*`. Slice 1 may also touch the files listed in
  `entry.md` §2.6 and nothing else.
- **No screen without its read frame** (`figma/frames.md` Status = read). Values come from `figma/frames/<node>.tsx`/`.md`
  and `figma/components/*`; never eyeballed. Where the read and `handover.md` differ, the read wins, and the difference
  goes into `decisions.md` (deltas and states: D-L6).
- **Gate** on the slice commit, last line of each quoted in the slice report:
  1. `make lint`
  2. `make style`
  3. `xcodebuild build-for-testing` with `RYFT_STRICT_WARNINGS=YES`, `-derivedDataPath build/DerivedData`
  4. the Unit test plan, once per commit
  5. a Debug build for a device: `-destination 'generic/platform=iOS'`, so the head architect can install it
  6. from slice 2 on: `make direction-shots` and `scripts/direction-compare.py` for the slice's frames.
     - Every screen is captured in English and German; the four tabs also at AX3.
     - Every pair is read. What differs by more than 1 pt, or by any colour, is fixed and captured again.
     - The German captures are checked for truncated, clipped or overflowing text.
     - Every screen gets one line in `compare.md`.
- **Every screen and component** in a slice:
  - has a light `#Preview` with fixture data;
  - has a VoiceOver label on every ring, dial, chart and icon button;
  - has 44 pt hit areas;
  - honours Reduce Motion;
  - scales with Dynamic Type, and every height that holds text is a minimum.
- **Navigation is built only from a read tap target**: the handover's §5 or a `get_interaction_context` read. Until
  that read exists, the control is inert and listed in the README.
- **Timed states** (the 1.6 s loading, the Busy countdown) take their time from an injected clock. Captures and tests
  hold them in a fixed state; no test waits on the wall clock.
- **Traps** that matter here (brief, App part):
  - Every presentation ends in `.directionPresented()`, which `DirectionPresentedRootTests` mirrors (D-L11 O2).
  - Every animation goes through Reduce Motion (`reduceMotion ? nil : …`; no `phaseAnimator`, `keyframeAnimator` or
    `TimelineView(.animation)`).
  - No wall clock in tests: fixtures carry a frozen day.
  - No `navigationDestination(isPresented:)` inside `NavigationStack(path:)`.
  - Hosted tests own their keyboard.
  - Every test that is written is also run.
  - Every `xcodebuild` uses `-derivedDataPath build/DerivedData`.
- **Isolation**: nothing in `Ryft/Direction/` names an app type or imports a side-effect framework (T4); every file is
  whole-file `#if DEBUG` (T7). Every type is prefixed `Direction…`, so the gate scans that match on whole words (for
  example `ScoreRing`, `MetricTile`) never fire.
- **Numbers**: fixtures only; doubles through `served(digits:)` / `servedPrecision(_:)` (D-L11 O3); integers through
  `formatted()`. Strings: table `"Direction"` only (T5).
- **Review** per slice, in parallel and read-only: the code-reviewer and the ui-validator. The ui-validator judges
  against the Direction frames, not ADR 0031. Findings go to `review.md`; blocking ones go back to the writer and are
  verified again.
- **Return** `READY FOR DEVICE`: the branch, the full SHA, and a 3–8 step device checklist in plain English (brief →
  "Device first").
- **Codex prompts** start with the traps and the review classes, tell Codex to run `make lint` and `make style`
  itself, to pass `-derivedDataPath build/DerivedData` to every `xcodebuild`, to use `build/scratch/`, never `/tmp`,
  and to write no attribution lines. Before the commit, Codex reads its own diff against the review classes.

Review classes for this branch:
- **Applicable:**
  - 3 (account switch): the prototype never touches the account.
  - 7 (flags, rollouts and config): the Debug switch.
  - 8 (secrets and logs): Direction logs under its own subsystem.
  - 10 (what the user reads): copy, German, 44 pt targets, VoiceOver.
- **Not applicable, because no data leaves the phone and nothing is queued:** 1, 2, 4, 5, 6 and 9.
- Each slice report lists all ten.

## Slices

### Slice 1 · Foundation (writer: ios-developer; tests: test-engineer; reviews: code-reviewer, ui-validator, security-privacy-reviewer on the seam tests; strings: localization-editor)

Frames: none drawn as screens. Values come from `figma/tokens.md`, `type.md`, `effects.md`, handover §1/§2 and the
component reads (#9–#39).

Acceptance criteria:
1. **Tokens.** `Ryft/Direction/Design/` holds:
   - the nine colours plus `#C9C9CF`;
   - spacing, radii, heights and stroke widths (§1);
   - the effects Glass, Sheet and Float (D-L7).
   `DirectionTokenTests` pins every value to the tables in handover §1 and `figma/tokens.md`. No literal colour or font
   size outside `Design/` (a scan test).
2. **Type.** Every `Direction/*` style in §2, with size, weight, tracking in % of size, and the fixed line heights
   (Title/Large 34, Body/L paragraph 22, Label/paragraph 18).
   - One switch: System or Inter (D-L16).
   - The styles scale with Dynamic Type. Each is mapped to one `Font.TextStyle` for scaling, and
     `DirectionTypeTests` pins that mapping too.
   - `DirectionTypeTests` pins the whole table.
3. **Icons.** The 61 icons of `icons.json` become template vector `Shape`s, generated by `scripts/direction-icons.py`
   (a `make direction-icons` target, regenerable, idempotent). A test checks that there are 61, that every key builds a
   non-empty path, and that the generated file matches the JSON.
4. **Wordmark.** A vector asset once it is exported (D-L14). Until then the slice lists it as open, not as a font.
5. **Strings.**
   - `scripts/direction-strings.py` generates `Ryft/Direction/Resources/Direction.xcstrings` (table `Direction`,
     527 keys, en + de) from `strings.json`.
   - Every entry that contains a sample value becomes a format string with typed placeholders, and plurals become
     variations.
   - `make lint` checks it, through `lint-strings.py`. `sync-strings.py` refuses a Direction key in `Localizable`.
   - No sentence is built from fragments.
   - The language follows the system and the per-app language setting.
   - The German review (`strings-review.md`, D-L18) is applied as D-L18 says, and every change goes into
     `decisions.md`.
6. **Entry** exactly as `entry.md` §2:
   - the third host in `AppLauncher` with `DirectionSwitch`, `DirectionHostApp`, `InertBackgroundTasks` and
     `DirectionRoot`;
   - the shake → controls sheet: scenario, start, typeface, "Reset the prototype", "Open the current app";
   - the launch arguments `-RyftDirection`, `-DirectionScenario`, `-DirectionStart` and `-DirectionFont`;
   - the Profile Debug row;
   - the Debug network tripwire (O7), allowed in T2 by name;
   - `direction.` defaults only.
   Until slice 3, the root shows a Debug specimen of tokens, type and icons (verbatim text, Debug only).
7. **Scenario store.** All 14 scenario names of the owner prompt, the first-start rule (onboarding, then Today) and
   in-memory control state. A test covers parsing, defaults and reset.
8. **Seam tests.**
   - T1–T7 and T9 from `entry.md` §3, as amended by its security review.
   - `DirectionPresentedRootTests`, and the one exclusion in `PresentedRootTests`, with a comment that names the owner
     prompt.
   - The security-privacy-reviewer reviews these tests.
9. **Captures.**
   - `make direction-shots`, modelled on `ui-shots`: 393 × 852 at 3x, Inter, English and German, AX3 for the tabs, from
     a scenario. It writes `build/direction-shots/`.
   - `scripts/direction-compare.py` follows D-L5:
     - it crops the 8 pt border and compares at 1x;
     - it checks exact colour on sampled flat fills, not on antialiased edges or text;
     - it checks position and size within 1 pt from detected element edges;
     - it writes a side-by-side and a difference image;
     - it leaves the status bar and the home indicator out.
     It has a `--self-test` (via `python3 -m unittest`).
   - Both run on the specimen.
10. **Device.** The Debug device build succeeds. Checklist:
    - before the session, turn on the App Privacy Report (T8); afterwards RYFT shows no network domain for that time;
    - launch, and the prototype appears;
    - shake, and the controls open;
    - switch the typeface;
    - "Open the current app" → close → reopen: the normal app, still signed in;
    - Profile → Debug row → reopen: the prototype again.

### Slice 2 · Components (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: the 31 component reads `figma/components/*` (#9–#39), plus the 31 component screenshots read at the start of
this session (D-L3).

Acceptance criteria:
- All 56 components (6 sets with 31 variants, and 25 masters) are views under `Ryft/Direction/Components/`, named as
  handover §4 proposes with the `Direction` prefix.
- Each has a `#Preview` in light with fixture data, and a capture compared with its Figma component within 1 pt and
  exact colour.
- The tab bar has the four active states and Quick Add.
- Circle buttons have a 40 pt visual and a 44 pt hit area.
- The Select row has 8 variants. The toggle uses the system `Toggle`, styled.
- The Sign in with Apple button is a replica (D-L9).
- Instruments (ruler, ring, dial, sleep dial, trend, bars, week day) are drawn with `Canvas`, shapes or Swift Charts,
  from their sample values.
- The sleep dial can be dragged; this is state only.
- VoiceOver labels on every instrument and icon button.

### Slice 3 · Tabs (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: Today `116:494`, Train `116:770`, Fuel `116:1024`, Health `116:1295`, Quick Add `125:483`; German
`148:1649`, `148:1774`, `148:1864`, `148:1958`, `148:2092`. All read (#43–#62).

Acceptance criteria:
- The four tabs and the tab bar, with Quick Add as a sheet over any tab (system sheet, `Direction/Sheet` look, the
  height drawn).
- The avatar opens Profile as a sheet; Profile itself comes in slice 5, so until then the avatar is inert and listed in
  the README.
- The `device` scenario's fixtures are taken from the frames.
- Captures in English and German, AX3 for the four tabs, and one `compare.md` line per screen. The German frames are
  compared too.
- Deltas and states follow D-L6.

### Slice 4 · Details (writer: Codex; reviews: code-reviewer, ui-validator)

Frames:
- Recovery detail `133:841`, Sleep detail `125:761`, Train · Load `133:956`, Muscle groups `133:1101`, Select activity
  `133:1278`, Effort `133:1415`, Nutrition score `134:914`, Nutrition · Quality `134:1024`, RYFT Age `134:1165`.
- German: `148:2353`, `148:2495`.

All read (#63–#84).

Acceptance criteria:
- Each detail is pushed from its card, and the system back swipe works.
- The Effort ruler and the Select activity chips hold their state.
- The muscle figures come from the exported vectors (D-L14). Until they exist, the capture of that screen is a recorded
  difference.

### Slice 5 · Profile (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: Profile `134:1268`, Profile · More `134:1384`, RYFT Plus `134:1505`, and the 16 pages in `figma/frames.md`
rows 18–33 (read in batch 4).

Acceptance criteria:
- Profile is a sheet behind the avatar, and its rows push their pages. Advanced sits under Devices and sync.
- Toggles and select rows hold their state.
- Bedtime and wake uses the sleep dial.
- RYFT Plus shows the prices as drawn. There is no StoreKit (T4).
- Rows whose target is not drawn are inert and listed in the README.

### Slice 6 · Onboarding (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: `132:591` … `132:1262`, 12 screens (read in batch 4).

Acceptance criteria:
- The sequence runs as the Figma connections show, branching at "What do you wear": 7a → Today (`device`), 7b → Today
  (`noDevice`).
- The first start begins here; later starts open the app.
- 8 · Apple Health is a drawn stand-in. The real HealthKit sheet is never presented.
- Sign in with Apple and Google are replicas (D-L9).

### Slice 7 · No device (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: `139:1231`, `139:1318`, `139:1376`, `139:1468`, `139:1547`, `139:1636`.

Acceptance criteria:
- The flow runs Today (morning) → Morning check-in → Today (checked in), and Add sleep works.
- The three questions hold their answers.
- On the sleep dial, dragging a handle changes bedtime, wake time and the duration. This is the user's entry, not a
  score.
- The estimate and its range are fixture values: nothing is computed on the phone.

### Slice 8 · States (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: rows 52–76 of `figma/frames.md`, 25 screens.

Acceptance criteria:
- `loading` shows each screen's loading state for 1.6 s on first appearance, then its content. It never shows a blank
  screen or a blocking spinner.
- `calibrating`, `offline`, `empty` (5 screens) and the five error scenarios each show their frame.
- Error · Busy shows a countdown and stays signed in.
- The Request ID appears under Details.

### Slice 9 · Announcements (writer: Codex; reviews: code-reviewer, ui-validator)

Frames: `157:1782`, `157:1948`; German `157:2137`, `157:2265`.

Acceptance criteria:
- `announcement`: the card sits between the briefing and the score cards, and the cards below move down by 140. A tap
  opens Bedtime and wake. Close removes the card for this run.
- `whatsNew`: the sheet. Close, "Continue" and a tap on the dimmed ground return to Today.
- These are scenarios only, with no mechanism behind them.

### Slice 10 · Finish (lead)

- The full capture set in English and German.
- `compare.md` complete: one line per screen, either matching or with its remaining differences and reasons.
- `README.md` as the owner prompt's "Finish" asks, plus the notes from `entry.md`:
  - R2, R3 (install over a TestFlight build no newer than the branch's `main`), R6, R9 and S5;
  - the inert controls;
  - what was verified on the simulator only.
- `docs/status/2026-12-12-direction-ui.md`.

## Figma

- **Day 1** (2026-12-12), up to #180:
  - discovery, all 31 component reads, slices 3–6 and their German frames, slice 7;
  - as many slice 8 frames as the budget allows.
  - `figma/frames.md` shows the state.
- **Day 2**, about 100 calls:
  - the rest of slice 8: 16 frames, 32 calls;
  - slice 9 with its German frames: 8 calls;
  - the 31 component screenshots (D-L3);
  - `get_interaction_context` on the frames whose taps the handover does not name, about 25 calls. The design
    context reads flag interactions but carry no destination (`figma/connections-batch-4.md`). Mainly onboarding,
    Profile, Quick Add and the no-device flow.
- **Screenshots** are 1x by Figma's design (D-L5). **Vector assets** need network access that no agent here has
  (D-L14), so they are on the Needs-you list.

## Risks

| Risk | Mitigation |
|---|---|
| The glass blur differs from Figma's (no public blur radius on iOS) | D-L7: a blurred copy of the content behind the bar, measured in slice 1; the difference goes in `decisions.md`. |
| Figma's references are 1x only | D-L5: compare at 1 pt = 1 px; judge type rendering by eye on the 3x capture. |
| Vector assets expire about 2026-12-19 | Needs you: allow the download or export by hand; re-reading costs Figma calls. |
| A second asset catalog in the synchronized folder (entry R10) | Icons as code `Shape`s; only the wordmark and body figures need a catalog. If the build does not pick it up, that is a stop reason. |
| The Debug build installs over a newer TestFlight build (entry R3) | The README says so. A side-by-side install needs a bundle ID change in Xcode (owner). |
| `check-accent-use.py` or `check-rounding.py` trip; neither may be changed | D-L11 O3 and D-L12. If either trips anyway, it is a stop reason. |
| Disk: 20–40 GB per worktree build | Build only into `build/DerivedData`; run the Unit plan once per commit. |
