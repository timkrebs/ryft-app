# Slice 6 · rules for every Codex task (read first)

Read `briefs/slice-5-common.md` and, through it, `slice-4-common.md`, `slice-3-common.md` and `slice-2-common.md` in
full: their Read list, Hard rules, Traps, Review classes, Gate and Report apply unchanged to slice 6. Slices 3–5 built
the shell, the tabs, the per-tab `NavigationStack(path:)`, the cover slot and Profile (`Ryft/Direction/Screens/**`,
`Ryft/Direction/Mock/**`, `Ryft/Direction/Root/**`, `Ryft/Direction/Scenario/**`, `Ryft/Direction/Controls/**`); build on
them, don't fork them. Read `decisions.md` D-L36, D-L37, D-L43–D-L47 and **D-L50 to D-L55** (this slice's decisions)
before you start.

Never: `import HealthKit`, `import UserNotifications`, `import AuthenticationServices`, `openURL`, `Link`, any system
permission prompt, any account or Keychain call, any `UserDefaults` outside `DirectionDefaults` (T4, D-L19). The Apple
Health screen is a drawing; "Turn on notifications" asks iOS for nothing; "Continue to Garmin Connect" opens nothing.

## The twelve frames (all read; `figma/frames/<node>.tsx`, `.md`, `.png`, `.interactions.md`)

The taps are in `figma/connections-batch-4.md` → "Onboarding (batch 10)". Figma names the frames "Onboarding <n> · …".

| Screen | Node | Capture name | Taps (all `SLIDE_IN LEFT` forward / `RIGHT` back unless noted) |
|---|---|---|---|
| 1 · Welcome | `132:591` | `onboarding-welcome` | Get started, I have an account → 2 |
| 2 · Account | `132:653` | `onboarding-account` | Back → 1 · Sign in with Apple, Continue with Google → 3 |
| 3 · Consent | `132:749` | `onboarding-consent` | Back → 2 · Agree and continue → 4 |
| 4 · Goal | `132:795` | `onboarding-goal` | Back → 3 · Continue, Decide later → 5 |
| 5 · About you | `132:850` | `onboarding-about-you` | Back → 4 · Continue → 6 |
| 6 · What do you wear | `132:898` | `onboarding-wear` | Back → 5 · Continue → 7a · I don't have a device → 7b |
| 7a · Direct connection | `132:962` | `onboarding-direct` | Back → 6 · Continue to Garmin Connect, Use Apple Health instead → 8 |
| 7b · No device | `132:1028` | `onboarding-no-device` | Back → 6 · Continue → 10 |
| 8 · Apple Health | `132:1088` | `onboarding-apple-health` | Back → 7a · Continue → 9 |
| 9 · Connected | `132:1154` | `onboarding-connected` | Back → 8 · Continue → 10 · Connect another device → 6 (D-L51) |
| 10 · Notifications | `132:1212` | `onboarding-notifications` | Back → previous (D-L51) · Turn on notifications, Not now → 11 |
| 11 · All set | `132:1262` | `onboarding-all-set` | Open Today → Today (`DISSOLVE`, D-L50) |

- Screens live in `Ryft/Direction/Screens/Onboarding/`, fixtures (the Welcome sample cards, About you values, the
  Connected counts 42 / 118 / 90, the two sample notifications, the All set timeline) in
  `Ryft/Direction/Mock/DirectionOnboardingFixtures.swift`, the in-memory onboarding state (D-L53) next to the scenario
  store in `Ryft/Direction/Scenario/`.
- Every value from the read (`.tsx`/`.md`), never eyeballed; the slice 2 components (`DirectionPrimaryButton`,
  `DirectionSecondaryButton`, the dark button replica, `DirectionQuietButton`, `DirectionCircleButton`,
  `DirectionOnboardingProgress`, `DirectionSelectRow`, `DirectionLabeledField`, the notification preview,
  `DirectionCard`, the feature/list rows) wherever the frame uses their instance. Strings from the `Direction` table
  only (the Figma variable names); if a drawn string has no key, stop and list it rather than inventing one.
- Every control without a read tap is inert (look, 44 pt hit area, no action) and goes into the README's inert table.

## Captures

Extend `RyftTests/Direction/DirectionScreenshotTests.swift`, `RyftTests/Direction/DirectionShotNavigation.swift`,
`scripts/direction-shots.sh` (its `screens` list) and the compare script's screen → node map with the twelve capture
names above: 393 × 852, 3x, Inter, English (`-en-default`) and German (`-de-default`). There are no German frames for
slice 6; the German captures are checked for fit only. Reach each screen through an injected initial onboarding path
(a test/preview seam on the root or the onboarding view), not by tapping, so a capture never depends on another
screen's taps. Selections in the captures are the frame's: Consent with "Process my health data" checked, Goal on
"Prepare for an event", What do you wear with Apple Watch and Garmin checked.

## Gate

As slice 5. Fix until `make style`, `make lint`, the strict build for testing of the Unit plan and the strict Debug
device build all pass. Every `xcodebuild` passes `-derivedDataPath build/DerivedData`. You can't run the simulator; list
every new or changed test identifier.
