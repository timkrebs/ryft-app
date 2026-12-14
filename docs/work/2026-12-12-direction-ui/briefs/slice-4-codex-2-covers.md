# Slice 4 · Codex task 2: the three covers, captures and tests

Read `briefs/slice-4-common.md` first. Task 1 built the navigation and the six pushed pages; read its files under
`Ryft/Direction/Screens/` and use its route enum and cover slot. Then `decisions.md` D-L6, D-L25, D-A7, and the three
frames below (`.tsx`, `.md`, `.png`, `.interactions.md`).

## Build

1. **Muscle groups** `133:1101` (`Ryft/Direction/Screens/Details/MuscleGroups/`), a full-screen cover.
   - The body figures are the generated vectors in `Ryft/Direction/Design/Generated/DirectionBodyFigure.swift` (front
     `133:1129`, back `133:1188`, D-A7, D-L25), at the frame's position and size. This screen is compared like any
     other; it is not a recorded difference any more.
   - The muscle states take their colours **from the frame's tokens** (`.tsx`/`.md` of `133:1101` and
     `figma/tokens.md`): Fresh, Recovering, Loaded, as drawn, including each group's opacity. If the generated figure
     hard-codes a state colour that differs from the frame's token, fix the generator input or map it to the token in
     `Design/`, never a literal in the screen. Report the two non-token greys `#D6D6DC` / `#E7E7EC` (D-L25): token or
     literal, and why.
   - The segmented switch (Muscular load / Muscle freshness) and the chips (All, Fresh, Recovering, Loaded) hold their
     state in memory. Only what the frame draws is shown; a selection the frame doesn't draw changes the control's
     look only, not the content (no invented content).
   - Close dismisses. The date pager, calendar, sort and More are inert.
2. **Select activity** `133:1278`, a full-screen cover with its own `NavigationStack`. The filter chips (Running,
   Walking, Cycling, Strength, …) hold their state in memory (look only, the list is as drawn). The Most frequent rows
   push Effort. The search pill and the other rows are inert. Close dismisses.
3. **Effort** `133:1415`. The ruler (1–10, slice 2's ruler/step look as drawn) holds its value in memory: tap and drag
   change it, and the number, the label ("Hard") and its line follow the drawn value only where the strings exist for
   that value; for other values show the number and keep the frame's label rules honest (if the table has no label for
   a value, say so in the report and show none rather than inventing one). VoiceOver: adjustable, names the value.
   Close, Save and Skip dismiss the cover and select the Train tab.
4. **Captures** for all nine pages, English and German, as `slice-4-common.md` → Captures says, and the compare map.
5. **Tests**: Effort's value holds and is adjustable; the chips and the segmented switch hold their selection; Quick
   Add's Start workout and Add activity present Select activity after the sheet closes; Effort's three exits land on
   Train; the covers end in `.directionPresented()`. Update any test that pins a count (trap 7).
6. README inert table: the three covers' inert controls.

## Report
As `slice-2-common.md` → Report, plus every inert control, every new string key, the state colours you used with their
token and node, the frame values you could not take from the read, and every new test identifier.
