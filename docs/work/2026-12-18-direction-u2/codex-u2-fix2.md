# U2 fix 2: what the lead's simulator captures show

Read `docs/work/2026-12-18-direction-u2/codex-common.md`. All U2 tickets and fix 1 are in the tree, uncommitted. Lines
ending in `// U2TEMP` in three test files are the lead's temporary capture paths: leave them exactly as they are.

1. **Blurred confirm-sheet title (bug).** In `docs/work/2026-12-18-direction-u2/shots/253-3592-en.png` and
   `253-3766-en.png` (iOS 27.2 simulator) the title "Log out of RYFT?" / "Turn off Bedtime and wake?" and the grabber
   are blurred; the buttons are sharp. The frames (`figma/253-3592.png`, `253-3766.png`) show a sharp title. The header
   sits inside the `ScrollView` in `DirectionConfirmSheet`, so the iOS 26+ top scroll-edge effect blurs it. Fix it
   (e.g. hide the top scroll edge effect behind `#available(iOS 26, *)`, or keep the header out of the scroll view while
   the content still scrolls at AX5), and check `DirectionCoverHeader` in the activity sheet and the sport picker for the
   same effect. Add a test that fails without the fix if one is feasible (e.g. a source check that every Direction sheet
   with its header inside a ScrollView hides the top edge effect); otherwise say why not.
2. **Blank Add activity captures.** `253-3094-de-ax5.png`, `255-3230-de-ax5.png` (and likely `253-3281-de-ax5.png`) from
   `DirectionActivityLayoutTests` are entirely white: the window is 393 × ~2800 pt and `drawHierarchy` draws nothing at
   that size. Keep the node checks on the tall window if they need it, but write the captures from a 393 × 852 window
   (top of the sheet, plus one scrolled to the warning / to Save if that's easy), and add default-size English captures
   (`253-3094-en.png`, `255-3148-en.png`, `255-3230-en.png`, `255-3312-en.png`, `253-3208-en.png`, `253-3281-en.png`,
   `253-3429-en.png`) so each frame can be compared. Same capture helper, same env variable.

Then `make style`, the string checks and a strict type-check. Answer: cause, change, files.
