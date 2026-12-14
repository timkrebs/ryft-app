# Slice 2 · Codex task 4: compare and fix until the components match

Read `briefs/slice-2-common.md` first; its rules, traps, review classes and gate apply. All 56 variants are built.
The lead built task 3's state (strict build-for-testing: succeeded) and ran the captures: all 27 Direction component,
instrument, surface, string and screenshot tests pass. The fresh bundle is `build/scratch/shots-en.xcresult`.

Run `scripts/direction-component-compare.sh build/scratch/shots-en.xcresult` and work through every slug that has a
Figma PNG (19 slugs; the other 12 are read tomorrow). The goal: within 1 pt and exact colour, per D-L5.

## 1. Make the compare measure what D-L5 says
D-L5: exact colour on **sampled flat fills**, geometry **within 1 pt from detected element edges**, and type rendering
judged by eye, because the two renderers antialias glyphs differently. The current run reports glyph-internal regions
as geometry differences (button-primary, button-quiet, list-row, segmented, …). Change `direction-compare.py` so that:
- a text run counts as one element: its ink bounding box (left, top, right, bottom) must agree within 1 pt, and the
  pixels inside it are not compared one by one;
- antialiased edge pixels of shapes are never colour-checked; their position is checked through the shape's edges;
- everything else stays as strict as it is. Add a `--self-test` case for each change, including one that **fails** on a
  text run shifted by 2 pt and one that fails on a flat fill off by one 8-bit step.
Don't loosen it beyond that. Write in `compare.md` (under the slice 2 table) what the compare checks now, in 3–5 lines.

## 2. Fix the components
For each remaining difference, open the side-by-side and the difference image, find the cause, and fix the component
(or the catalog's layout or ground, if the catalog places it wrongly). Fixture text must be the text Figma draws in
that component (the read's `.tsx`).

Two known ones:
- **Glass** (tab bar, circle buttons): the capture samples `#FBFBFC` where Figma has `#F6F6F7` near the disk's lower
  edge. Find out why from the read and the saved SVG assets in `figma/assets/` (the circle button's and Quick Add's
  glass are baked SVGs, D-L7): a gradient, an inner shadow, the shadow under a translucent fill, or a different ground
  behind the set. Match it if the read gives the values. If it doesn't, leave it and write the measured difference and
  its cause in `compare.md`. The lead records it in `decisions.md`.
- **Toggle**: the baked thumb shadow. Same approach.

You can't capture again yourself. When you have fixed what you can, stop. The lead rebuilds, captures again and sends you
the new bundle in the same task.

## 3. compare.md
Update the slice 2 table: one line per variant (56). `matches`, or the remaining difference with its measured value and
its reason. Slugs without a Figma PNG: `built; reference unread (2026-12-13 budget)`.

Return the report of `slice-2-common.md`, plus a table per slug: differences before, after your fixes (predicted), and
what's left with its reason.
