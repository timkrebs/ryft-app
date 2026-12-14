# Slice 4 · Codex task 1: navigation and the six pushed pages

Read `briefs/slice-4-common.md` first. Then `plan.md` → "Slice 4 · Details", `decisions.md` D-L6, D-L29, D-L33, D-L36,
and the six frames below (`.tsx`, `.md`, `.png`, `.interactions.md`), plus the two German frames.

## Build

1. **Navigation** in the shell (`Ryft/Direction/Screens/DirectionAppShell.swift` and a new
   `Ryft/Direction/Screens/DirectionRoute.swift` or similar): one `NavigationStack(path:)` per tab, a `Hashable` route
   enum for all nine pages, the tab-bar behaviour on detail pages, and a cover slot (`.fullScreenCover(item:)`) the next
   task fills. Wire every slice 3 card whose tap target is one of the six pages below; leave Effort, Muscle groups and
   Select activity wired to the route enum but presenting a placeholder ground if task 2 isn't there yet.
2. **Pages**, one folder each under `Ryft/Direction/Screens/Details/`: Recovery detail `133:841`, Sleep detail
   `125:761`, Train · Load `133:956`, RYFT Age `134:1165`, Nutrition score `134:914`, Nutrition · Quality `134:1024`.
   Exactly as drawn, top to bottom, with slice 2's components (score ring, dial, bars, trend, stage rows, macro rows,
   metric tiles, cards, list rows). Back and Calendar circle buttons pop. Fixtures in
   `Ryft/Direction/Mock/DirectionDetailFixtures.swift` (or one file per page).
3. **Previews** for each page, light, fixture data.
4. **Tests** (`RyftTests/Direction/DirectionDetailNavigationTests.swift`): each wired card pushes its route; a tab tap on
   a detail page selects the tab; a tap on the current tab pops to root; the pushed pages keep the back swipe.
5. Update the README's inert table (`docs/work/2026-12-12-direction-ui/README.md`): remove the rows this task wires,
   add the inert controls of the six pages.

Don't build the captures yet; task 2 does them for all nine.

## Report
As `slice-2-common.md` → Report, plus every inert control, every new string key, the frame values you could not take
from the read, and what the two German frames needed.
