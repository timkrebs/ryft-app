# Sweep · every Direction onboarding frame 1:1

The owner's rule: "Halte dich bitte 1:1 an das Figma Design". R3, R1, R1b, R4a, R4b and R2 are done in this tree. Now
re-read and compare the remaining onboarding frames and remove what earlier rounds added that the frame doesn't show,
unless it is exception 1 (law) or 2 (a rare-case screen or an error, from the nearest frame's components).

Frames (Figma file `MAChpyOXAIV6loMbRtzZx4`; saved reads in `docs/work/2026-12-12-direction-ui/figma/frames/`):
`132:591` Welcome, `167:1873` Welcome · Sleep, `167:1947` Welcome · Strain, `132:653` Account, `132:795` Goal,
`132:1028` No device (7b), `132:1088` Apple Health, `132:1154` Connected, `132:1212` Notifications, `132:1262` All set.
(Already done this round: `132:749`, `132:850`, `132:898`, `132:962`; don't redo them.)

Captures of this tree (EN and DE, Debug scenario, 1179 × 2556 at 3x) are in `build/direction-shots/`:
`onboarding-welcome`, `onboarding-welcome-sleep`, `onboarding-welcome-strain`, `onboarding-account`,
`onboarding-goal`, `onboarding-no-device`, `onboarding-apple-health`, `onboarding-connected`,
`onboarding-notifications`, `onboarding-all-set` (`-en-default.png`, `-de-default.png`).

For each frame:
1. Re-read it with `get_screenshot` (and `get_design_context` only where the saved read is unclear); log every call in
   `figma/calls.md`; update the saved read if Figma changed. At most two Figma calls at once.
2. Compare the frame with the capture **and** with the live page the owner sees (`Ryft/DirectionLive/` — the live
   mapping can add notes, rows or footnotes the Debug scenario doesn't show; read the code). List every element on the
   live or scenario page that the frame doesn't draw, and every frame element that's missing or different (copy, order,
   sizes, components).
3. Remove additions and fix differences. Keep only exceptions 1 and 2, each named with its reason in your report.
   Typical additions to look for: extra notes ("You can … in Profile"), Profile hints, "Optional" labels, extra
   buttons or quiet links, extra rows, footnotes. Remove strings that become unused (grep first; update
   `strings.json`/`scripts/direction-strings-extra.json` and the pinned key count consistently; never re-serialise the
   catalog).
4. The flag-off app (`app.design_direction` off) doesn't change.
5. Where you removed something a test pinned, change the test with it; add one test per screen you changed that fails
   if the removed element comes back (EN and DE copy where relevant).

Report: a table, one row per frame: `matches` or what you changed, and the exceptions kept with reasons. Plus files,
tests, Figma calls, strings removed.
