# Slice 5 · rules for every Codex task (read first)

Read `briefs/slice-4-common.md` and, through it, `slice-3-common.md` and `slice-2-common.md` in full: their Read list,
Hard rules, Traps, Review classes, Gate and Report apply unchanged to slice 5. Slices 3 and 4 built the shell, the tabs,
the per-tab `NavigationStack(path:)` and the cover slot (`Ryft/Direction/Screens/**`, `Ryft/Direction/Mock/**`); build on
them, don't fork them. Read `decisions.md` D-L36, D-L37 and **D-L43 to D-L47** (this slice's decisions) before you start.
No StoreKit, no `import StoreKit`, no purchase API (T4).

## The nineteen frames (all read; `figma/frames/<node>.tsx`, `.md`, `.png`, `.interactions.md`)

The taps are in `figma/connections-batch-4.md` → "Profile and its pages (batch 9)". Figma names the pages
"Profile · <page>".

| Screen | Node | Capture name | How it opens |
|---|---|---|---|
| Profile | `134:1268` | `profile` | full-screen cover from the avatar on all four tabs (D-L43) |
| Profile · More | `134:1384` | `profile-more` | the same page, scrolled to Data (D-L44) |
| RYFT Plus | `134:1505` | `ryft-plus` | cover over Profile from the Plus banner |
| Body and baselines | `138:1122` | `body-baselines` | push from Profile |
| Goal | `138:1175` | `goal` | push from Profile |
| Account | `138:1217` | `account` | push from Profile |
| Notifications | `138:1261` | `notifications` | push from Profile |
| Units and display | `138:1306` | `units-display` | push from Profile |
| Training | `138:1338` | `training` | push from Profile |
| Journal | `138:1374` | `journal` | push from Profile |
| Bedtime and wake | `138:1425` | `bedtime-wake` | push from Profile |
| Devices and sync | `138:1508` | `devices-sync` | push from Profile (Data) |
| Advanced | `144:3458` | `advanced` | push from Devices and sync |
| Apple Health | `138:1576` | `apple-health` | push from Profile (Data) and from Devices and sync |
| Privacy and data | `138:1623` | `privacy-data` | push from Profile (Data) |
| What's new | `138:1667` | `whats-new` | push from Profile (Resources) |
| How RYFT scores | `138:1698` | `how-ryft-scores` | push from Profile (Resources) |
| Help and feedback | `138:1769` | `help-feedback` | push from Profile (Resources) |
| Legal text | `138:1827` | `legal-text` | push from all three Legal rows (D-L45) |

- Pages live in `Ryft/Direction/Screens/Profile/` (one file per page or small groups), fixtures in
  `Ryft/Direction/Mock/DirectionProfileFixtures.swift`, the in-memory store (D-L46) in `Ryft/Direction/Screens/Profile/`
  or `Ryft/Direction/Scenario/` next to the scenario store, reset by "Reset the prototype".
- Every Back circle button pops; the back swipe works with the system bar hidden (as slice 4 did). Every tap the batch 9
  table lists is wired; **every other control is inert** (look, 44 pt hit area, no action) and goes into the README's
  inert table with screen, control and reason. Rate RYFT and Log out are inert (D-L43).
- **Controls hold their state** in the D-L46 store: toggles (slice 2's `DirectionToggleStyle` on a system `Toggle`),
  select rows (`DirectionSelectRow`, single choice within a group), segmented switches (`DirectionSegmentedSwitch`),
  RYFT Plus's Yearly/Monthly choice. A selection the frame doesn't draw changes the control only, never invents
  content. Where a Profile row's value is exactly what a page edits (for example Goal, Bedtime and wake), the row
  follows the store; otherwise it shows the fixture.
- Nothing on these pages changes the system, the app's language, the account, HealthKit, notifications or data. No
  `openURL`, no `Link`, no mail composer, no share sheet.
- Profile is presented with `.fullScreenCover`, its content ends in `.directionPresented()`; so does RYFT Plus's.
  Update `DirectionPresentedRootTests` / any count it pins (trap 7).

## Captures

Extend `RyftTests/Direction/DirectionScreenshotTests.swift`, `RyftTests/Direction/DirectionShotNavigation.swift`,
`scripts/direction-shots.sh` (its expected list and its copy loop) and the compare script's screen → node map with the
nineteen capture names above: 393 × 852, 3x, Inter, `device` scenario, English (`-en-default`) and German
(`-de-default`). There are no German frames for slice 5; the German captures are checked for fit only. Profile captures
show the cover (no tab bar), at the frame's scroll position (top, except `profile-more`, D-L44).

## Gate

As slice 4. Fix until `make style`, `make lint`, the strict build for testing of the Unit plan and the strict Debug
device build all pass. You can't run the simulator; list every new or changed test identifier.
