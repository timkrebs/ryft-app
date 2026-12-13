# Slice 4 · Codex task 4: the remaining offsets of compare round 2

`briefs/slice-4-common.md` and its rules apply. Evidence: `build/scratch/s4-en-r2-compare/detail-findings.md`, the
round 2 side-by-sides in `build/scratch/s4-{en,de}-r2-compare/`, and `compare.md` → "Slice 4". Values from the frame
reads (`figma/frames/<node>.tsx`), never by eye. Anything over 1 pt or in colour is fixed (owner prompt, "What 1:1
means").

1. Recovery detail (`DirectionRecoveryDetail.swift`): the score content sits 3–5 pt high.
2. Sleep detail (`DirectionBarRows.swift`): the durations sit 3–4 pt left. Fix it for the detail page without moving
   Today's Sleep card (its slice 3 capture matched within 1 pt): a parameter, not a changed default.
3. Train · Load: the dial captions sit 2 pt high. `DirectionMetricTile` draws a text in Carbon that the frame draws in
   Muted: if it is a delta or state, D-L6 keeps Carbon with a dot (say so); if it is a unit or a caption, use the
   frame's colour.
4. Nutrition score and Nutrition · Quality: content 2–4 pt high.
5. RYFT Age: anchors 3–5 pt right.
6. Stage Row: both text anchors 2 pt left after the clipping fix (component `stage-row` and its uses). Keep the percent
   unclipped.
7. **Regression on Today**: the Focus card's shadow now samples `#F8F8F8` where slice 3 round 5 sampled white
   (task 3's dock-cutout change). Restore Today to its round 5 pixels without bringing back the push glitch of task 3
   item 12.
8. The body figures' 15 fills one RGB level off are accepted compositing (say so in `compare.md`); don't chase them.

Then `make style` and the lint parts you can run. Update the affected `compare.md` lines as "fixed in task 4,
re-measured by the lead". Read your diff against review classes 3, 7, 8, 10. No git writes, no attribution lines,
scratch in `build/scratch/`. Report under 250 words: per item the file and value changed, or why not.
