# Slice 4 · Codex task 3: review and compare fixes

`briefs/slice-4-common.md` and its rules apply. Fix each item below in the working tree (slice 4 is uncommitted on top
of HEAD). Values come from the frame reads (`figma/frames/<node>.tsx`), never by eye. Evidence:
`build/scratch/s4-en-compare/`, `s4-de-compare/`, `compare.md` → "Slice 4".

## Compare and ui-validator (visible)
1. **4 pt shift, regression.** The pushed pages *and all four tabs (default and AX3)* now sit 4 pt lower than the frames
   and than slice 3's round 5 captures. Cause per the compare: `DirectionAppShell.swift` applies the 4 pt lift outside
   the new per-tab `NavigationStack`. Tabs must be back at their round 5 positions; pushed pages at their frames' (Back
   button top 54, banner 164, Recovery card 232 on Recovery detail).
2. **Stage Row's % clips, regression** (component capture `stage-row`). Restore it.
3. **Sleep detail · Sleep debt tile wraps** ("0h 20m" and "−25m vs. 7d" on two lines, tile 88 pt against 76, in EN and
   DE). `DirectionMetricTile` reserves space for an empty unit; it must not.
4. **Recovery detail**: "High" and the change caption on the green Recovery card are white in the frame. D-L6's
   exception applies there (handover §0.3: white 10–14 pt labels on the green Recovery card stay as drawn). Draw them
   white, no dot.
5. **Train · Load** units: "h" not "hr", "kcal" not "kCal" (fixtures).
6. **Muscle groups**: the state dot in each list row is centred vertically on the row, as drawn (not on the subtitle
   line). The date pill sits 2 pt left of the frame.
7. **Select activity**: the search glyph sits 2 pt left (16 pt inset; take the frame's).
8. **Nutrition score**: Fat's bar uses `#C9C9CF` (the unbound grey token), not `#B9B9C2`.
9. **Nutrition · Quality**: the 40 pt rows put Breakfast and Lunch ink 2–3 pt high; match the frame. The "0" row has a
   green state dot the frame doesn't draw: rows the frame draws without a state get no state dot.
10. **RYFT Age**: English shows German decimals ("28,4", "−1,4", "5,2 h"): this screen has its own formatter or a fixed
    locale. **Every number in the prototype follows the current locale** (owner prompt → "Numbers and dates"), so
    English shows "28.4" and German "28,4" — and Recovery/Sleep detail in German must then show "14,2", "−0,2" (they
    show "14.2" now). Keep `check-rounding.py` green (`served(digits:)` / `servedPrecision(_:)`, then a locale-aware
    format). "years" is weight 500 in the frame, not 600. The explanation row sits 5 pt high.
11. **Ghost text** around y 25 pt at the top right of RYFT Age ("+0,5") and Nutrition score ("+1,000"): something renders
    above the header. Remove it.

## Code review
12. `DirectionAppShell.swift:56/176/219`: Today's glow, the focus-card cutout and the dock backdrop depend on
    `paths[.today]` being empty, so they vanish during a push and jump back after a back swipe. Draw the glow in
    Today's own background (as `DirectionDetailPage` does) and don't key the cutout/backdrop on the path.
13. `DirectionSelectActivity.swift:63`: the Effort push still animates with Reduce Motion on. Use
    `withTransaction(\.disablesAnimations, reduceMotion)` as `quickAdd` does.
14. `DirectionAppShell.swift:86`: the shell-wide `.transaction` changed slice 3 (Quick Add and every tab change lose
    their animation with Reduce Motion on, and more). Limit it to the path changes.
15. Add a test: Train has Train · Load pushed, then Quick Add → Select activity → Effort → Save lands on the Train
    **root** (the `paths[.train] = []` branch).
16. `DirectionEffort.swift:80`: `DragGesture(minimumDistance: 0)` inside the ScrollView steals vertical scrolls at large
    text sizes. Make the ruler's drag horizontal-only (or a minimum distance with a horizontal check) and keep tap to
    select. VoiceOver must still name the value ("7 of 10") at every value.

## Then
- `make style`, the lint parts you can run, as in task 2. Say exactly what couldn't run.
- Update `compare.md` → "Slice 4" lines only where your fix changes the stated difference (say "fixed in task 3,
  re-measured by the lead" if you can't re-measure).
- Read your diff against review classes 3, 7, 8, 10 before reporting.

Report under 300 words: per item what you changed (file), and anything you could not fix with the reason.
