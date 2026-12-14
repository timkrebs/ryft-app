# Slice 3 · Codex task 3: Train, Fuel and Health

Read `briefs/slice-3-common.md` first (it points you to `slice-2-common.md`). Then look at what task 2 built:
`Ryft/Direction/Screens/DirectionAppShell.swift`, `Ryft/Direction/Screens/Today/`, `Ryft/Direction/Mock/`, and the
capture additions in `RyftTests/Direction/DirectionScreenshotTests.swift`. Follow their patterns exactly (fixtures,
header, inert controls, capture naming). Read `decisions.md` D-L6, D-L14, D-L22, D-L27, D-L29, D-A7, D-A9.

Frames (read the `.tsx`, `.md` and look at the `.png` of each):
- Train `figma/frames/116-770.*`, German `148-1774.*`
- Fuel `116-1024.*`, German `148-1864.*`
- Health `116-1295.*`, German `148-1958.*`

## Build
1. **Fixtures** for the three tabs in `Ryft/Direction/Mock/`, from the frames, typed, frozen day, nothing computed.
2. **Train**, **Fuel** and **Health** in `Ryft/Direction/Screens/<Tab>/`, each exactly its frame at 393 × 852 with the
   device safe area, built from slice 2's components. Replace task 2's placeholders in the shell. Deltas and states
   follow D-L6. Fuel is a journal where the frame says so; draw what the frame draws.
3. **Controls that hold state** (owner prompt → What works): the segmented switch and filter chips on these tabs hold
   their selection in memory. The content under a segment or chip that the frame does not draw stays as drawn (don't
   invent a second state).
4. **Inert**: every card, row and button whose target is a detail page (slice 4) or Profile (slice 5), with 44 pt hit
   areas. List them.
5. **Captures**: `train`, `fuel`, `health` in English and German, Inter, 3x, and each at AX3, with the naming and the
   compare-script mapping task 2 set up (`116-770`/`148-1774`, `116-1024`/`148-1864`, `116-1295`/`148-1958`).
6. **Tests**: extend the shell test so each tab shows its screen; a pure test that each tab's fixture holds the frame's
   headline numbers (pin three or four per tab).
7. **Previews**: each tab, light, fixture data.
8. **README**: create `docs/work/2026-12-12-direction-ui/README.md` (short; slice 10 completes it) with:
   - "Getting it on the iPhone": open `Ryft.xcodeproj` from the worktree, scheme Ryft, Debug, pick the iPhone, Run. It
     installs over the RYFT app that is already there (same bundle ID). A side-by-side install needs a different bundle
     ID in Signing & Capabilities (not done).
   - "Using the prototype": shake → controls (scenario, start, typeface, Specimen, Reset, "Open the current app"); the
     Profile → Debug row leads back.
   - "Not yet built": onboarding (slice 6): the app starts in the tabs, and "Start at onboarding" also opens the tabs;
     the avatar is inert until Profile (slice 5); cards and Quick Add actions are inert until their detail pages
     (slice 4).
   - "Inert controls": the table of every inert control from task 2's and your report, with screen and reason.

## Report
As `slice-2-common.md` → Report, plus every inert control, every new string key, and what the German frames needed.
