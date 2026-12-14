# Build the "RYFT · Direction" design as a UI-only prototype, 1:1 from Figma

The owner's instruction, 2026-12-12. This file is the source of truth for the work; every brief you write for another agent repeats the parts it needs.

Work autonomously to the end. Do not ask me questions. Where something is open, decide, write the decision into `docs/work/2026-12-12-direction-ui/decisions.md`, and continue. The only reasons to stop are listed under STOP AND HAND BACK.

## What I want

I have chosen a new design for the app. Before it is integrated, I want to hold it in my hand: every screen of the Figma page "RYFT · Direction", built in SwiftUI exactly as drawn, running on my iPhone from fixtures. Nothing is connected to the platform. This is not a release feature and the branch is not merged as it is.

## Inputs (already in the working tree, commit them with your first commit)

`docs/work/2026-12-12-direction-ui/`
- `owner-prompt.md`: this text.
- `handover.md`: the design handover. Tokens, type table, components, every screen with its Figma node ID, the no-device logic, the state rules.
- `strings.json`: the Figma collection "Strings", 531 keys, English and German.
- `icons.json`: the 61 icons of the design as SVG path markup.

## Standing of this branch

Three exceptions, granted for this branch and for code under `Ryft/Direction/` only:

1. **Design rule.** `CLAUDE.md` and ADR 0031 (the Ryft light system) stay the rule for `main` and for everything behind `app.design_ryft`. The prototype follows `handover.md` instead: rounded cards, glass on navigation, Volt. Do not edit `CLAUDE.md`, the `ryft-app-conventions` skill, any ADR, `Design/Theme.swift`, `Design/Typography.swift` or any existing view to make room for it, and do not write a new ADR. That happens at integration.
2. **Long-lived branch.** `feat/direction-ui` lives until I have judged the design.
3. **Separate string catalog.** See STRINGS.

The Ryft light program is not part of this work: leave its branches, its PRs and its flag alone.

Everything else in `CLAUDE.md` and the conventions skill applies unchanged. In particular: never commit to `main`, never force-push, never bypass the ruleset, never edit `project.pbxproj` or entitlements by hand, never write in `../plattform`, no keys in Swift, no new dependency, no SDK, the phone computes no scores, every user-facing string in English and German, no other wearable brand named as a comparison, zero warnings in our code. Never add "Generated with Claude Code", Co-Authored-By or session lines to commits or PRs.

## Where you may write

New:
- `Ryft/Direction/**` (the prototype: design, components, screens, fixtures, resources)
- `RyftTests/Direction/**`
- `docs/work/2026-12-12-direction-ui/**`, `docs/status/2026-12-12-direction-ui.md`
- `scripts/direction-*`

Changed, as little as possible:
- the app's root (`RyftApp.swift` and, if needed, the root view) for the `#if DEBUG` switch described under ENTRY
- one Debug row in the current app's Profile, next to the existing Debug rows, that opens the prototype
- `Makefile` (new targets), `scripts/lint-strings.py` and `scripts/sync-strings.py` (so the new catalog is checked like the others)
- the three images of the `AppIcon` set and the colour of the system launch screen (see LAUNCH AND APP ICON); no other key in `Info.plist`
- a source-scanning gate test, only to exclude `Ryft/Direction/` and `RyftTests/Direction/`, with a comment that names this instruction. Never loosen a gate for any other folder.

Nothing else. Not `Networking/`, `Sync/`, `Health/`, `Persistence/`, `Auth/`, `Design/`, `Features/` (except that one Debug row), `Resources/Localizable.xcstrings`, the rest of `Info.plist`, `RyftWidgets`, `CHANGELOG.md`.

The prototype is self-contained. It does not import views from `Ryft/Design` or `Ryft/Features`; they belong to the other designs. Copying an approach is fine.

## Source of truth

Figma file `MAChpyOXAIV6loMbRtzZx4` (https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4), read through the Figma MCP server. Read only; never write to the file.

- Page **"RYFT · Direction"**: 83 screens, each 393 × 852, in eight sections (Onboarding 14, App · Tabs and details 7, App · Train, Fuel, Health, Profile 10, Profile pages 16, No device · Loading and other states 12, States · Loading, empty, error 19, Announcements 2, Launch and app icon 3), plus nine German example frames (names end in "(DE)"), the app icon sheet and three 1024 px icon export frames. Node IDs are in `handover.md` §5.
- Page **"RYFT · Direction · Components"**: 56 components (`handover.md` §4).
- Variables: collection "RYFT Direction" (nine colours, one mode) and the unbound grey `#C9C9CF`. Text styles "Direction/*". Effect styles "Direction/Glass", "Direction/Float", "Direction/Sheet".
- Ignore every other page, including "Design System" and "Ryft Redesign (Light)", which belong to ADR 0031.

Rules for reading:
- Read every value from Figma. Never eyeball a size, gap, radius, colour or type setting. `handover.md` is the index and the summary; where it and Figma differ, Figma wins and the difference goes into `decisions.md`.
- Figma allows about 200 tool calls a day and 10 a minute. Per frame: one `get_design_context` and one `get_screenshot` (`maxDimension` 2556, so the frame comes at 3x). Per component group: the same. Save what you read under `docs/work/2026-12-12-direction-ui/figma/frames/<node>.*` and `figma/components/<name>.*`, keep an index in `figma/frames.md`, and log every call in `figma/calls.md`. Nothing is fetched twice.
- 83 screens are 166 calls, before components and the German frames. That is more than one day. When the limit is reached, go on with work that needs no new read (fixtures, the scenario switch, strings, tests) and resume reading the next day. Do not build a screen whose frame you have not read.
- The strings and the icons are already exported (`strings.json`, `icons.json`); do not spend calls on them.

## What 1:1 means

For every screen, rendered at 393 × 852 pt with the fixture of its frame:

- Position and size of every element within 1 pt of the frame.
- Colours exactly the token values; radii, line weights, shadows and blurs exactly the values of the frame and the effect styles.
- Type: size, weight, tracking and line height of the text style the layer carries.
- Icons: the Figma icons from `icons.json`, as template vector images at the size the frame uses. No SF Symbols in the prototype's own UI. A vector that is not in `icons.json` (the wordmark, the body figure of Muscle groups, illustrations) is exported from Figma as a vector asset. The wordmark is an asset, not a bundled font.
- Charts, rings, dials and rulers are drawn (Swift Charts, `Canvas` or shapes) so that with the fixture values they have the geometry of the frame. Take the sample series from the frame.
- Content, order and wording exactly as drawn.

Differences that are allowed, and no others:

- **Typeface.** Figma is set in Inter. The prototype's type scale has one switch: the system font (the default on the device, as my concept specifies) or Inter (already bundled, Regular, Medium and Semi Bold). Comparison captures use Inter, so text widths match the frame.
- **System chrome.** The status bar, the Dynamic Island and the home indicator are the system's, not drawn. Leave them out of the comparison.
- **Widths.** 393 pt is the reference. On other iPhones the paddings stay and the cards stretch; nothing is scaled.
- **Text size.** Type scales with Dynamic Type and every height that holds text is a minimum.
- **System controls where the handover names them**: the Sign in with Apple button. The Apple Health permission screen (Onboarding 8) is a drawing of the system sheet: build it as drawn, as a stand-in, and never present the real HealthKit sheet.
- **Numbers and dates** are formatted for the user's locale by formatters, so German shows "1.845" where the German Figma frames still show the English sample value.
- **Motion.** Native push and sheet transitions instead of Figma's dissolve. Reduced motion is respected.

Glass is built from the values in `handover.md` §1 on every iOS version the app supports. Do not use a system glass material that would look different from the frame. If the blur cannot be matched exactly, get as close as the platform allows and record the difference.

## Entry: how it runs on the iPhone

- A new root, `DirectionRoot`, under `Ryft/Direction/`.
- In Debug builds the app shows `DirectionRoot` instead of the normal root while the Debug setting `direction.prototype` is on. On this branch it is on by default. The switch is compiled only under `#if DEBUG`.
- Shaking the device opens the prototype's controls (a sheet, Debug only): scenario, start at onboarding or in the app, typeface (System or Inter), "Reset the prototype", "Open the current app". The Debug row in the current app's Profile leads back.
- Launch arguments for Xcode, previews, tests and captures: `-RyftDirection 0|1`, `-DirectionScenario <name>`, `-DirectionStart onboarding|app`, `-DirectionFont system|inter`.
- Bundle ID and signing stay as they are.

**While the prototype root is shown, the app does nothing else.** No network request, no session restore that talks to a server, no config fetch, no sync, no HealthKit authorization, query, observer or background delivery, no push registration, no background task scheduled, no analytics event, no crash report, no widget reload, no write to the app's SwiftData store or Keychain. An account that is signed in on the device is neither used nor changed. The prototype keeps its own state in memory and in its own `UserDefaults` keys under `direction.`.

Before any code: the ios-architect writes `docs/work/2026-12-12-direction-ui/entry.md`. It lists every side effect of a normal launch and of the app becoming active, and says how each one stays off while the prototype is shown, with the smallest possible change to the root. The security-privacy-reviewer reviews it. Registration that iOS requires at launch may stay; nothing is scheduled or sent. Prove the result with tests at the seams (for example: any request during a prototype launch fails the test).

## Scenarios

Fixtures live under `Ryft/Direction/Mock/`. Every number on a screen is a fixture value taken from its frame; nothing is computed on the phone. A scenario selects the fixtures and states:

| Scenario | Shows |
|---|---|
| `device` (default) | The app with a watch: `handover.md` → App and Profile pages |
| `noDevice` | No device, before the morning check-in |
| `noDeviceCheckedIn` | No device, after the check-in |
| `loading` | The loading state of every screen that has one, for 1.6 s on first appearance, then the content |
| `calibrating` | Today · Calibrating |
| `offline` | Today · Offline |
| `empty` | The five empty states |
| `syncError`, `pageError`, `busy`, `signedOut`, `signInError` | The five error states |
| `announcement` | Today with the announcement card |
| `whatsNew` | Today with the "What's new" sheet |

The first start begins with onboarding and ends on Today (`device` after 7a, `noDevice` after 7b). Later starts open the app.

## Launch and app icon

- **Launch sequence.** On a cold start the prototype plays the sequence drawn in "Launch 1" to "Launch 3" with the timings in `handover.md` §5: the icon tile appears in the centre, then travels to the Quick Add position and becomes that button while Today fades in. It is an overlay on `DirectionRoot` and never delays it; if Today is not ready, the tile lands on the loading state. With Reduce Motion the tile and Today cross-fade without movement. When the first start opens onboarding instead of Today, the tile fades out in place over the Welcome screen.
- **System launch screen.** Set its colour to Cloud on this branch, so nothing flashes before the first frame. This is the only `Info.plist` change allowed.
- **App icon.** Replace the three images of the `AppIcon` set (default, dark, tinted) with 1024 px exports of the frames "AppIcon · Default 1024", "AppIcon · Dark 1024" and "AppIcon · Tinted 1024". If a check or the icon generator (`make icon`) pins the icon, change the generator's inputs on this branch; do not bypass the check.

## What works

- **Navigation** as in the Figma prototype: the Welcome carousel (three pages, changed by swiping, the dots follow), the four tabs, Quick Add as a sheet over any tab, the avatar opens Profile as a sheet, Profile rows open their pages, cards open their detail pages, the onboarding sequence with its branch at "What do you wear", the no-device flow (Today → Morning check-in → Today checked in; Add sleep), the announcement card (opens its target, close removes it) and the "What's new" sheet. Read the connections from Figma where the handover does not name them. Detail pages are pushed and the system back swipe works. Sheets use the system sheet with the look of "Direction/Sheet" and the height drawn.
- **Controls** hold their state in memory: select rows, toggles, the segmented switch, filter chips, the effort ruler, the three check-in questions, the sleep dial (dragging a handle changes bedtime, wake time and the duration between them; that is the user's own entry, not a score).
- **A transition that is drawn works.** The values after it are the fixture values of the target frame.
- **A control whose target is not drawn does nothing.** Do not invent a screen, a dialog or a text. List these controls in the README.

## Strings

- One catalog for the prototype: `Ryft/Direction/Resources/Direction.xcstrings` (table "Direction"), English source and German, generated from `strings.json` by `scripts/direction-strings.py` so it can be regenerated. Keys are the Figma variable names. `Localizable.xcstrings` is not touched.
- `make lint` checks the new catalog like the others (complete in both languages, nothing stale).
- An entry that contains a sample value (a number, a time, a date) becomes a format string with placeholders, fed from the fixture through formatters. `strings.json` shows the German wording.
- No sentence is built from fragments. Plurals use the catalog's variations.
- The language follows the system and the per-app language setting in iOS.
- The controls sheet is Debug-only; treat its text the way the existing Debug rows do.

## Quality

- Tokens only through `Ryft/Direction/Design/` (colours, type, spacing, radii, effects). No literal colour or font size in a screen. A test pins every token and every text style to the tables in `handover.md` §1 and §2.
- Every screen and component has a `#Preview` in light with fixture data.
- Accessibility as the repo demands: VoiceOver labels on rings, dials, charts and icon buttons, 44 pt hit areas, reduced motion, Dynamic Type. States and deltas are Carbon with a coloured dot, never coloured small text (`handover.md` §0.2).
- Honest states: never a blank screen or a blocking spinner.
- The German wording in `strings.json` is a first draft. The localization-editor reviews it for tone ("du", calm, precise) and may correct it; record every change in `decisions.md`.

## Verification, every slice

1. `make lint`, `make style`, the Unit test plan, zero warnings.
2. `make direction-shots` (new, modelled on `make ui-shots` and its test suite): renders every screen of the slice at 393 × 852 pt, 3x, with Inter, in English, from its scenario, and writes PNGs to `build/direction-shots/`. Also German for the whole slice, and AX3 for the four tabs.
3. `scripts/direction-compare.py` puts each capture next to its Figma screenshot and writes a difference image, leaving out the status bar and the home indicator. Read every pair. Fix what differs by more than 1 pt or by any colour, then capture again.
4. The German captures are checked for truncated, clipped or overflowing text; the nine German frames are compared like the English ones.
5. The code-reviewer and the ui-validator review the slice before it is pushed. The ui-validator judges against the Direction frames, not against ADR 0031.
6. One line per screen in `docs/work/2026-12-12-direction-ui/compare.md`: node, capture, "matches" or the remaining differences with their reason.

## Order (one slice each, pushed when it passes)

0. **Read and plan.** `entry.md`; `plan.md`; the components and the token, type and effect values read from Figma and saved; `figma/frames.md`. No app code.
1. **Foundation.** Tokens, type scale with the typeface switch, effects (glass, sheet), the icon set from `icons.json`, the wordmark, the string catalog, `DirectionRoot` with the Debug switch, the controls sheet, the scenario store, the launch sequence, the app icon, the no-side-effects tests, `make direction-shots` and the compare script.
2. **Components.** All 56, each with previews and a capture against its Figma component.
3. **Tabs.** Today, Train, Fuel, Health, the tab bar, Quick Add.
4. **Details.** Recovery detail, Sleep detail, Train · Load, Muscle groups, Select activity, Effort, Nutrition score, Nutrition · Quality, RYFT Age.
5. **Profile.** Profile, Profile · More, RYFT Plus and the 16 pages.
6. **Onboarding.** The 14 frames: twelve steps, the Welcome carousel with its three pages.
7. **No device.** The six screens and the check-in and Add sleep flows.
8. **States.** Loading (4 tabs, 5 detail pages, 4 sheets), calibrating, offline, the five empty and the five error states.
9. **Announcements.** The card and the sheet, as scenarios. Not the mechanism behind them; that is integration.
10. **Finish.** The full capture set in English and German, `compare.md` complete, the README.

Use the fleet as `docs/AGENT_FLEET.md` describes, with its model routing. Whichever agent holds the Figma MCP does the reads.

## Git

- One branch, `feat/direction-ui`, from an up-to-date `main`. Commit per slice, push when the slice passes.
- One draft PR into `main`, opened after slice 1: title `design: the Direction prototype, UI only (do not merge)`, body with the scope, the exceptions above and the link to the work folder. It exists so the required checks run on every push. Keep it a draft. Never merge it, never enable auto-merge.
- Bring `main` in with a merge commit at the start of a slice when it has moved. No rebase.
- No line in `CHANGELOG.md`: users notice nothing. Status goes into `docs/status/2026-12-12-direction-ui.md`.
- CI must be green after every push. Fix forward on the branch.

## Stop and hand back

Stop only when a step needs me. Print the exact steps, record them in the README, and continue with everything that does not depend on them:

- anything that needs Xcode's interface: a target membership, an asset catalog or resource that the synchronized folder does not pick up, a build setting
- anything that would change signing, the bundle ID, entitlements, capabilities or `Info.plist` (other than the launch screen colour)
- a write outside the paths listed above that you cannot avoid

## Finish

`docs/work/2026-12-12-direction-ui/README.md`, short:

- how to get the build onto my iPhone from Xcode, and that it installs over the RYFT app that is already there (same bundle ID); the Xcode steps for a side-by-side install if I want one
- how to open the controls, switch scenario and typeface, and return to the current app
- what is inert because its target is not drawn
- the comparison in numbers: screens that match, screens with remaining differences and why
- the decisions you made for me (`decisions.md`), the ones I should look at first
- what was verified on the simulator only

Then stop. Do not merge, do not start the integration, do not change `main`.

