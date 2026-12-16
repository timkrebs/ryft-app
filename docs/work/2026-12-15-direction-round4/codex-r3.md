# R3 · Today (`116:494`): equal Recovery and Strain tiles, strain target as a range box, Sleep at the frame's size

Owner's finding on his iPhone (2026-12-15): the Strain tile on Today is stretched. Rule: 1:1 with the frame.

Do:
1. Read `116:494`: the saved read is `docs/work/2026-12-12-direction-ui/figma/frames/116-494.{tsx,md,png}`. If the
   Recovery tile, the Strain tile or the Sleep card's sizes aren't clear from it, call `get_design_context` on those
   child nodes and log the calls (`figma/calls.md`).
2. In `Ryft/Direction/Screens/Today/` (`DirectionTodayScores.swift`, `DirectionTodaySleep.swift`, `DirectionToday.swift`):
   - Recovery and Strain are **two tiles of equal size**, exactly as in the frame (same width, same height). Neither
     stretches to fit the other's content.
   - The strain target sits **inside the Strain tile as Figma's range box** (the bordered "64 – 91% / OPTIMAL RANGE" box
     in the frame): the same box style, size and position, with the served values (e.g. the served target range) and the
     frame's caption style. Where no target is served, the box keeps its place with an honest state, not a collapse.
   - Tiles **don't change height when values arrive**: loading, pending, calibrating and loaded share one height (the
     frame's height as a minimum that still grows with Dynamic Type; the two tiles always share one height).
   - The **Sleep card has the frame's size, with its chart area** (the stage chart's area is reserved even before stages
     arrive or when none are served; show the honest empty state inside that area, not a shorter card).
3. Don't touch the sync status line, the catch-up banner or pull to refresh (package S). Change nothing else on Today.
4. Tests (Swift Testing, `RyftTests/Direction/`, frozen mock day; see how existing Direction layout tests measure):
   - Recovery and Strain tiles have equal heights and widths, with a strain target present and absent, and loading;
   - each tile's height in loading equals its height loaded (standard Dynamic Type);
   - the Sleep card's height with no stages equals its height with stages.
   Each test must fail on the code before your change (say so in the report, with the failing numbers).
5. Previews: Today loaded, Today loading, Today with no sleep stages.
6. Capture Today in the simulator (Debug, `app.design_direction` on, demo/mock data; see how earlier rounds did it in
   `docs/work/2026-12-12-direction-ui/briefs/slice-3-codex-compare.md`). Save to
   `docs/work/2026-12-15-direction-round4/captures/r3-today.png`, compare with `116-494.png`, and fix the tile and Sleep
   card differences you see.
