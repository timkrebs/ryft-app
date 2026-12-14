## Direction live F1: the view layer on plain inputs (PR on `feat/direction-f1-view-data`)

**Done**
- The Direction screens take one input struct per screen and action closures; the fixtures and the scenario store are
  Debug producers. The view layer is out of `#if DEBUG` and compiles in Release; nothing in Release reaches it yet.
- System type only (Inter, its licence and the typeface control are gone).
- String keys no longer carry sample values (59 renamed, 9 unused removed); `make lint` checks `Direction.xcstrings`.
- "Coming soon" markers on Fuel, Nutrition, RYFT Plus, Ryft Age and Garmin (Debug scenarios); `coming_soon` in en and de.
- Verified on the owner's iPhone on 2026-12-14 (Debug build); 61/136 English captures differ from `main`, each at a marker.

**Open**
- F2: the live root feeds these inputs behind `app.direction`.

**Blocked on Apple, Supabase or the owner**
- Nothing.
