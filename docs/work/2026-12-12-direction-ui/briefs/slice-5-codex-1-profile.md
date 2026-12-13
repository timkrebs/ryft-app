# Slice 5 · Codex task 1: Profile, RYFT Plus, the eight "You" and "General" pages, and slice 4's stage tracks

Read `briefs/slice-5-common.md` first (and the chain it names). Then the frames of the screens below (`.tsx`, `.md`,
`.png`, `.interactions.md`).

## Build

1. **Entry.** The avatar on all four tabs presents Profile as a `.fullScreenCover` (D-L43). Close dismisses it over the
   tab it opened from. Keep the cover slot of slice 4 working; never a sheet and a cover at once.
2. **Profile + Profile · More** `134:1268` / `134:1384`: one page, pinned header (Close, "Profile"), one scroll view
   with every section of both frames in order (D-L44): the account card, the RYFT Plus banner, You, General, Data,
   Resources, Legal, Log out. The gap between the General card and the Data heading is Profile's own section gap (the
   one between the You card and the General heading). "General" heading and the More strip (`140:1565`) scroll to Data,
   "Data" scrolls to the top (`reduceMotion ? nil : …`). The value rows (Goal "Event", Notifications "On", Units
   "Metric", Bedtime "22:50 – 07:10", Apple Health "Connected", What's new "1.0") come from fixtures or the store.
   Wire every push of the batch 9 table through a value-based `NavigationStack(path:)` inside the cover; the eight
   Data/Resources/Legal routes may land on a placeholder ground until task 2 builds them.
3. **RYFT Plus** `134:1505`: a cover over Profile. The feature list, the Yearly/Monthly cards (choice held in the
   store, the check and border follow it), "Renews until cancelled. Terms · Privacy Policy" (inert), Continue and
   Restore purchases: Close, Continue and Restore purchases dismiss to Profile (as read). Prices exactly as drawn
   ("Price at launch").
4. **The eight pages** pushed from Profile: Body and baselines `138:1122`, Goal `138:1175`, Account `138:1217`,
   Notifications `138:1261`, Units and display `138:1306`, Training `138:1338`, Journal `138:1374`, Bedtime and wake
   `138:1425`. Exactly as drawn, with slice 2's components. Their toggles, select rows and segmented switches hold their
   state in the D-L46 store.
   - **Bedtime and wake** uses `DirectionSleepDial`: dragging either handle moves that time in 5-minute steps (D-L47);
     the centre duration, the Bedtime and Wake rows and Profile's row follow. Put the angle ↔ minutes ↔ duration
     mapping in a pure function and test it (across midnight, snapping, both handles). VoiceOver: each handle is
     adjustable and names its time; the dial names the duration. Reduce Motion respected.
   - Language, Units and any account row: drawn, hold state, never change the system (D-L46).
5. **Slice 4 leftover.** On Sleep detail (`125:761`, `Ryft/Direction/Screens/Details/Sleep/`) the four 6 pt stage
   tracks sit 1⅓ pt too high inside their 25 pt rows (`compare.md` → Sleep detail). Read the stage rows' geometry in
   `125-761.tsx` and fix the track's vertical position in the component or page (whichever holds the offset) so it
   matches within 1 pt. Don't move anything else on that page; tell me the old and new value.
6. **Tests** (`RyftTests/Direction/DirectionProfileNavigationTests.swift` and a sleep-dial mapping test): the avatar on
   each tab presents Profile; Close returns to that tab; each Profile row pushes its route; RYFT Plus opens and its three
   exits return to Profile; toggles, select rows, segmented switches and the plan choice hold their state across a pop
   and across closing and reopening Profile; reset restores the frames' values; the dial mapping. Update every test that
   pins a count (trap 7).
7. **README** inert table: drop the "All four tabs · Avatar" row; add this task's inert controls.

Don't build the captures; task 2 does them for all nineteen pages.

## Report
As `slice-2-common.md` → Report, plus every inert control, every new string key, the frame values you could not take
from the read, the stage-track fix (old → new), and every new test identifier.
