# Slice 3 · Codex compare task (read-only for sources)

Another Codex task is writing Swift in this worktree right now. **You edit no file outside `build/scratch/` and
`docs/work/2026-12-12-direction-ui/compare.md`.** No git writes, no attribution lines.

Input: `build/scratch/<RESULT>.xcresult` (English or German as named below), captured by the lead on an iPhone 15 Pro,
iOS 27.2, from `DirectionScreenshotTests` with `RYFT_DIRECTION_SHOTS=1`.

1. Export its attachments to `build/scratch/<RESULT>-images/` (as `scripts/export-ui-shots.sh` does; run it or its
   `xcresulttool` steps directly). List the PNGs with their pixel sizes.
2. Compare with `scripts/direction-compare.py` (D-L5, D-L31): every screen capture against its frame (the map is in the
   script), and every component capture with `--component` against `figma/components/<slug>.png` where the PNG exists.
   Write the side-by-side and difference images to `build/scratch/<RESULT>-compare/`. **Look at each side-by-side.**
3. For each screen: list every difference over 1 pt or in colour, with the element, the expected and found values, and
   the likely cause in the code (file and value), split into **fixable** (a value in our code differs from the read)
   and **accepted** (a known class: system chrome, D-L6 deltas, D-L14 vectors, glass and shadow rendering, D-L21).
   For German screens, also list truncated, clipped or overflowing text.
4. For the text-width rows of slice 2 (`compare.md` → "Text widths and optical size": the seven runs), measure the new
   capture's ink width against Figma and give before → after (the capture before used the static 18 pt cut; this one
   uses the variable font, D-A9).
5. Update `compare.md` only if the brief that called you says so.

Report under 450 words: the PNG list, per screen the fixable and accepted differences, the seven before → after text
widths, and the component slugs that now match / still differ.
