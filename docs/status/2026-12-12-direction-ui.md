# Direction prototype status · 2026-12-14

PR: "design: the Direction prototype (Debug only) and the new app icon", from `feat/direction-ui`. The owner tested
the whole app on his iPhone at `981bcf9d` on 2026-12-14 ("alles funktioniert, mach weiter"), which was his condition for
the push (2026-12-12). He decided on 2026-12-14 to merge the prototype as the base. Direction becomes the app's only
UI behind a remote flag in later PRs; this PR stays Debug-only. The merge is the owner's.
[D-A0](../work/2026-12-12-direction-ui/decisions.md#head-architect-2026-12-12)

## Slice 11 · Ready for main (2026-12-14)

Done:
- `origin/main` was still `3514b601`, so no merge was needed.
- The system launch screen is `Background` again, as on `main`, and `DarkOnlyTests` is `main`'s. The unused
  `DirectionCloud` colour set is removed. In the prototype, the system launch shows `Background` before the Cloud
  overlay.
- ADR 0031 §5 amended: the app icon is the wordmark icon (Figma `168:2327`, Dark `168:2332`, Tinted `168:2337`),
  pinned by `make icon` and `AppIconTests`.
- Changelog fragment `changelog.d/feat-direction-ui.md`.
- Release (simulator, unsigned) builds; `DirectionRoot` appears 0 times in the Release binary (`strings`), and 5 times
  in the Debug dylib.

Verified on the simulator only (fresh iPhone 17 Pro, iOS 27.2): `make lint` and `make style` exit 0. The strict
build-for-testing succeeds. 289 tests in 40 suites pass: all Direction suites, `PresentedRootTests`,
`ReduceMotionScanTests`, `DarkOnlyTests`, `AppIconTests`, `HostedWindowTests` and `RyftNavigationTests`. On an older
iPhone 17 Pro simulator, the keyboard test and the launch touch test failed in the same way alone. On a fresh one they
pass, so the cause is the simulator's state.

Open:
- The Direction string catalog (`Direction.strings`, `.stringsdict`) and `DirectionInterVariable.ttf` with its licence
  are in the Release bundle. Excluding them is an Xcode build-setting step (owner).
- The remaining integration items in the README: the Resume Workout guard, the tab-label cap at `.xxxLarge`, and the
  hosted-window queue change checked with the normal app's suite.

## Done

| Work | Commit | Subject |
|---|---|---|
| Slice 0 | `2a40cb1bab2437381db2120ae9f9a135991742f8` | docs: the Direction prototype, slice 0 (read and plan) |
| Slice 1 | `54a4b15138bf010c46072fcbc89d507467cd3b49` | design: the Direction prototype, slice 1 (foundation) |
| Slice 2 | `9a6eaea8d669a3e63f3bc29e02adb62ffdcfd318` | design: the Direction prototype, slice 2 (components) |
| Slice 3 | `be50df2546f104be3f2d0c22bcc790ec184ab1f2` | design: the Direction prototype, slice 3 (tabs) |
| Slice 4 | `acbeb17760c0cc3bc5a64270404d6665b82e8210` | design: the Direction prototype, slice 4 (details) |
| Slice 5 | `4c7fd698a48684ef007f7858a4193ec0cce2c6f0` | design: the Direction prototype, slice 5 (profile) |
| Slice 6 | `5d51683ea57676b9bc82da1f373484fd45448ac6` | design: the Direction prototype, slice 6 (onboarding) |
| Review fixes | `1e7cdc96f6805b14a80064c3680759a19dbebb50` | design: the Direction prototype, fixes from the review of slices 1–5 |
| Slice 7 | `4f2a5457a0fb3c61dcd8b9cbd3a61e180a5cf3da` | design: the Direction prototype, slice 7 (no device) |
| Slice 8 | `5239b4e8a83fbe2cc8936be430940cbe06a382e1` | design: the Direction prototype, slice 8 (states) |
| Slice 9 | `290381f568a9ab195bdb457942b0af30b506e36e` | design: the Direction prototype, slice 9 (announcements) |
| Owner follow-up | `939d98d02a8883a5c6177f0c4d91de3995aafeca` | design: the Direction prototype, Welcome carousel, app icon and launch |
| Owner’s Xcode step | `270cc357717bb76d2ebb4ddcec44c270fae7cfa9` | build: include all app icon assets (the owner's Xcode step) |
| Slice 10 | `c94d8ba865fb5a01e54c9787f642bbe394992ebc` | design: the Direction prototype, v7 inputs, strings and launch curves |
| Slice 10 handoff docs | this commit | Comparison, iPhone instructions and status |

## Verified

- **Gate on `c94d8ba8`.** `make lint` exited 0. `make style` exited 0 with pre-existing warnings outside
  Direction. Strict build-for-testing ended with `TEST BUILD SUCCEEDED`. The strict Debug build for iPhone ended
  with `BUILD SUCCEEDED`.
- **Simulator only.** The scoped gate passed 277 tests in 38 suites on iPhone 15 Pro, iOS 27.2. It covered all
  Direction suites plus `PresentedRootTests`, `ReduceMotionScanTests`, `AppIconTests` and `HostedWindowTests`.
  [Scoped result](../../build/scratch/s10-unit-scoped.xcresult)
- **Captures.** The same simulator produced 241 PNGs, including the Welcome carousel in English and German and the
  launch stills. Of those, 236 match the pre-session baseline byte for byte and five changed. Each German Welcome
  page has two headline lines and three subtitle lines, and all text fits.
  [Full comparison](../work/2026-12-12-direction-ui/compare.md#slice-10--the-full-set-2026-12-13) · [Capture results](../../build/scratch/s10-shots/results.md)
- **Device.** The Debug device build succeeded. Physical iPhone acceptance is pending.
- **Code review.** No blocking findings. Finding 1 was fixed with a `DirectionSources` check for both overlay
  call sites. The phase owns the duration and the test keeps just the needed expectations.

## Open

- The full Unit plan exceeded the tool’s 20-minute limit and was stopped. The passing scoped run is the verified
  result for this commit.
- The Slice 10 UI validation review is pending. [Comparison](../work/2026-12-12-direction-ui/compare.md#slice-10--the-full-set-2026-12-13)
- The production integration tasks are recorded for later. [Integration items](../work/2026-12-12-direction-ui/README.md#the-integration-items)

## Blocked on the owner

- Merge the PR.
- In Xcode, exclude the Direction string catalog and font from Release (D-L13).
- Done 2026-12-14: the device acceptance pass at `981bcf9d` and the decision to push.

## History by slice

## Slice 0 · Read and plan (2026-12-12)

Done:
- The owner's four inputs committed unchanged: `owner-prompt.md`, `handover.md`, `strings.json` and `icons.json`.
- `entry.md`, the side-effect inventory and the launch design, with the security-privacy review folded in.
- `plan.md` with slices 1–10, and `decisions.md`.
- The Figma reads under `figma/`, 178 calls today:
  - all 56 components (design context);
  - tokens, type and effects;
  - the frame index `frames.md`;
  - the call log `calls.md`;
  - 67 of the 87 frames: slices 3–7 complete, the first 9 of slice 8, and the 7 German frames of slices 3 and 4.
- The German review of `strings.json` (`strings-review.md`).
- No app code.

Open:
- The remaining Figma reads on the next day, about 100 calls (`plan.md` → Figma):
  - 16 state frames;
  - the 2 announcement frames and their 2 German versions;
  - the 31 component screenshots;
  - the tap targets the handover does not name.
- The vector assets: the wordmark, the muscle figures and four glyphs (D-L14).

Blocked on the owner:
- Downloading or exporting the vector assets (D-L14). Answered by D-A6.
- Which TestFlight build is on the iPhone (`entry.md` R3). Answered by D-A8.

## Slice 1 · Foundation (2026-12-12)

Done (local commit, not pushed):
- Tokens, the type scale with the System/Inter switch, glass, sheet and float under `Ryft/Direction/Design/`.
- The 61 icons, the wordmark, the body figures and four glyphs, generated as vector `Shape`s by
  `scripts/direction-icons.py` (D-A7).
- `Direction.xcstrings`: 527 keys in English and German, 60 formats and 18 plurals, generated by
  `scripts/direction-strings.py`. 9 German corrections are applied (D-L24).
- The entry as `entry.md` §2 designs it: the third host in `AppLauncher`, inert background tasks, the network
  tripwire, the switch, the scenario store, the shake → controls sheet, and the Profile Debug row.
- The seam tests T1–T7 and T9, plus the token, type, icon, scenario, string and literal-scan tests.
- `make direction-shots` and `scripts/direction-compare.py`, both run on the specimen.

Verified on the simulator only:
- Launch into the prototype; `-RyftDirection 0` opens the current app.
- The first shake opens the controls.
- The typeface switch and the specimen's colours.

Open:
- The device checklist (T8, and the shake after the sheet closes).
- D-L16's width check (slice 3).
- The glass blur against Figma (slice 2).

## Slice 2 · Components (2026-12-12)

Done (local commit, not pushed):
- All 56 components (31 variants in 6 sets, plus 25 masters) under `Ryft/Direction/Components/`, written by Codex in
  three tasks by family: controls, surfaces, instruments. Each has a light `#Preview`.
- The tab bar with its four active states and Quick Add. Circle buttons: a 40 pt visual with a 44 pt hit area.
- The 8 select-row variants. The toggle is a styled system `Toggle`, and the Sign in with Apple button is a replica
  (D-L9). The sleep dial can be dragged.
- `DirectionComponentCatalog` lays out each set as Figma does. Each set is captured at its own size and compared with
  `direction-compare.py --component` (D-L31).
- 16 prototype-only string keys in `scripts/direction-strings-extra.json` (D-L29); the table now has 543 keys.
- Compare (`compare.md`):
  - 16 variants match.
  - 28 differ for an accepted reason: the glass and baked shadows (D-L7), text runs 2–4 pt narrower (Inter revision,
    unexplained), and the metric tile's D-L6 dot.
  - 12 have no reference yet.
- Reviews: the code-reviewer and the ui-validator, no blocking finding; all 11 should-fix findings fixed (`review.md`).

Verified on the simulator only: every capture and hosted test (iPhone 15 Pro for captures, iPhone 17 Pro for the Unit
plan). The components aren't reachable on the device yet: the root still shows the specimen until slice 3.

Open:
- 12 component screenshots, under 2026-12-13's Figma budget (D-L30). Their components are built and stay "reference
  unread" until then.
- The text-width difference of 2–4 pt against Figma's Inter. It doesn't occur with the default System typeface.

## Slice 3 · Tabs (2026-12-12/13)

Done (local commit, not pushed):
- The prototype root now opens the app: Today in the `device` scenario, the four tabs with the glass tab bar, and Quick
  Add as a system sheet over any tab. Its "Log meal" opens Fuel (Figma tap read). The specimen moved behind a
  "Specimen" row in the shake controls.
- Inter as the variable font (D-A9), registered at runtime for the prototype only, with optical size fixed at 14
  (D-L33, measured against 48 Figma runs). Text that slice 2 accepted as 2–4 pt narrow is now within 0–2 pt; 5
  component sets that differed now match.
- Fixtures from the frames in `Ryft/Direction/Mock/`, frozen day 2026-12-12. 16 new prototype string keys (D-L29).
- Figma, 2026-12-13: calls #199–#216. The 12 remaining component screenshots and the tap reads of the four tabs and
  Quick Add.
- Compare (`compare.md`): 17 of 31 component sets match. The 10 default app screens differ only for accepted reasons:
  Inter rendering, glass and shadows (D-L21), vectors (D-L14), D-L6 deltas, the iOS 26 floating sheet. German and AX3
  are checked for fit.
- Reviews: code-reviewer and ui-validator, nothing blocking. The 13 should-fix findings and the nits are fixed, except
  one nit that is kept on purpose (`review.md`).

Verified on the simulator only: captures (iPhone 15 Pro), hosted tests and the Unit plan (iPhone 17 Pro). The device
build succeeds; the owner's iPhone is the acceptance test.

Open:
- Not built yet: onboarding (slice 6, so the app starts in the tabs), Profile behind the avatar (slice 5), detail
  pages behind the cards and Quick Add's Start workout / Add activity (slice 4), Add sleep (slice 7). The README lists
  every inert control.
- Scenarios other than `device` show `device`'s content until slices 7–9.

## Slice 4 · Details (2026-12-13)

Done (local commit, not pushed):
- The nine detail pages under `Ryft/Direction/Screens/Details/`, with fixtures from their frames. Codex wrote them in
  three tasks: the pushed pages, then the covers, then the review fixes.
- Navigation from the Figma tap reads (calls #217–#226, D-L37):
  - Six pages are pushed in each tab's own stack, with the system back swipe: Recovery detail, Sleep detail,
    Train · Load, RYFT Age, Nutrition score and Nutrition · Quality.
  - Three are full-screen covers: Muscle groups, Select activity and Effort.
  - Quick Add's Start workout and Add activity open Select activity, and its Most frequent rows open Effort.
  - Effort's Close, Save and Skip end on Train.
- Muscle groups is built with the generated body figures and the state colours from the frame's tokens (D-L40). It is
  compared like any other screen.
- State held in memory: the Effort ruler (tap and horizontal drag, adjustable for VoiceOver), the Select activity
  chips, and Muscle groups' segmented switch and chips.
- Every number follows the current locale (D-L38). 13 new prototype string keys (D-L29).
- Reviews: the code-reviewer and the ui-validator, plus Codex's compare. All 16 findings were fixed in one task and
  checked again on new captures (`review.md`).

Verified on the simulator only: the captures (iPhone 15 Pro, iOS 27.2), the hosted navigation tests and the Unit plan.
The Debug device build succeeds, and the owner's iPhone is the acceptance test.

Open:
- Still inert: Profile (slice 5), Add sleep (slice 7), and the detail pages' controls whose target is not drawn (see
  the README).
- Effort has a label only for 7 (D-L39).

## Slice 5 · Profile (2026-12-13)

Done (local commit, not pushed):
- Profile, RYFT Plus and the 16 Profile pages under `Ryft/Direction/Screens/Profile/`, with fixtures from their frames.
  Codex wrote them in two tasks, then one fix task after the captures and the reviews.
- Navigation from the Figma tap reads (calls #227–#246, D-L43):
  - The avatar on every tab opens Profile as a full-screen cover; Close returns to that tab.
  - Profile and Profile · More are one scrolling page; "General", the More strip and "Data" scroll it (D-L44).
  - The 16 pages are pushed inside the cover, with the system back swipe; Devices and sync pushes Apple Health and
    Advanced; the three Legal rows open one Legal text page (D-L45).
  - RYFT Plus is a second cover; Close, Continue and Restore purchases return to Profile. Prices as drawn, no StoreKit.
- State held in memory for the run (D-L46): every toggle, select row, the plan choice, and bedtime and wake. Reset
  returns the frames' values. Nothing changes the system, the account, HealthKit or the app's language.
- Bedtime and wake: dragging a dial handle moves the time in 5-minute steps; the duration, the rows and Profile's row
  follow (D-L47).
- Slice 4 leftover: the Sleep detail's stage tracks moved down 1⅓ pt and now match the frame exactly.
- Reviews: the code-reviewer and the ui-validator, plus Codex's compare. Findings and fixes in `review.md`.

Verified on the simulator only: the captures (iPhone 15 Pro, iOS 27.2), the hosted Profile tests and the Unit plan.
The dial's drag is tested through its handler, not a real touch; the device checklist drags it. The Debug device build
succeeds, and the owner's iPhone is the acceptance test.

Open:
- Still inert: Log out (opens Welcome once onboarding exists, slice 6), Rate RYFT, Add sleep (slice 7), and the
  controls whose target is not drawn (see the README).
- Two German wording nits from the ui-validator (`review.md` UV3).

## Slice 6 · Onboarding (2026-12-13)

Done (local commit, not pushed):
- The twelve onboarding screens under `Ryft/Direction/Screens/Onboarding/`, fixtures from their frames. Codex wrote
  them in one task, then two fix rounds after the gate, the captures and the reviews.
- The sequence from the Figma tap reads (calls #247–#259, D-L50): Welcome → Account → Consent → Goal → About you → What
  do you wear, then 7a → Apple Health → Connected → Notifications → All set, or 7b → Notifications → All set. Open
  Today lands in the `device` scenario after 7a and `noDevice` after 7b. Back and the swipe follow the path taken
  (D-L51).
- First start: Open Today stores `direction.onboarded`; later launches open the app. Reset the prototype, Start:
  Onboarding and Profile → Log out each show Welcome with fresh choices, and write nothing else (D-L52).
- Consent, Goal and What do you wear hold their choices for the run (D-L53). Apple Health is a drawing; no system
  prompt, no account, no HealthKit, no notification permission (D-L54).
- Three device names and the Apple Health preview's VoiceOver label are prototype keys (D-L56, D-L29); two German
  corrections (D-L58).
- Reviews: the code-reviewer and the ui-validator, plus Codex's compare. Findings and fixes in `review.md`.

Verified on the simulator only: the captures (iPhone 15 Pro, iOS 27.2), the hosted onboarding tests and the Unit plan.
The Debug device build succeeds, and the owner's iPhone is the acceptance test.

Open:
- After "I don't have a device", Today shows the device fixtures until the No device screens arrive in slice 7.
- All set's current-step dot isn't announced by VoiceOver (`review.md` UV5).

- Slice 7 · `4f2a5457` · design: the Direction prototype, slice 7 (no device)
- Slice 8 · `5239b4e8` · design: the Direction prototype, slice 8 (states)
- Slice 9 · `290381f5` · design: the Direction prototype, slice 9 (announcements)
- Owner follow-up · `939d98d0` · design: the Direction prototype, Welcome carousel, app icon and launch
