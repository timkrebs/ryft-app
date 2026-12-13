# Slice 5 · Codex compare task

The rules of `briefs/slice-3-codex-compare.md` apply, with these inputs and changes. You edit no Swift; you write only
in `build/scratch/` and `docs/work/2026-12-12-direction-ui/compare.md`. No git writes, no attribution lines.

Inputs: `build/scratch/s5-en.xcresult` and `build/scratch/s5-de.xcresult` (iPhone 15 Pro, iOS 27.2,
`DirectionScreenshotTests`, 39 + 39 captures by the lead from the uncommitted slice 5 tree).

1. Export both to `build/scratch/s5-en-images/` and `build/scratch/s5-de-images/`; list the PNGs with pixel sizes.
2. Compare into `build/scratch/s5-en-compare/` and `build/scratch/s5-de-compare/`:
   - the nineteen slice 5 pages in English against their frames (`briefs/slice-5-common.md` table);
   - the nineteen German captures for fit only (truncated, clipped or overflowing text, a value that wraps where the
     English doesn't);
   - **Sleep detail** `125:761` and its German pair `148:2353` again: slice 5 moved the four stage tracks down by 1⅓ pt.
     Measure the tracks' top edge against the frame and say whether they are within 1 pt now;
   - **regressions**: every other capture (tabs default and AX3, both languages; the nine detail pages; every
     component) against the latest slice 4 images in `build/scratch/s4-*-r4-images/` (or `r3` where r4 is missing):
     pixel identity or the differing regions. Slice 5 changed the shell's cover handling, Quick Add's sheet geometry
     read, `DirectionSleepDial`, `DirectionBarRows`, `DirectionFeatureRow`, `DirectionSettingsRow` and
     `DirectionCoverHeader`, so name every capture that moved and whether it moved toward or away from Figma.
3. **Look at each side-by-side.** For each of the nineteen pages: every difference over 1 pt or in colour, with element,
   expected and found, and the likely cause in code (file and value), split into **fixable** and **accepted** (system
   chrome, D-L6 deltas, D-L33 Inter outlines, glass and shadow rendering D-L21, D-L44 the scrolled Profile · More).
4. Add a `## Slice 5` section to `compare.md`: one line per page (node, capture link, "matches" or the remaining
   differences with their reason), the German fit result, the updated Sleep detail line (replace the slice 4 line), and
   a short regression paragraph (update an earlier line only if its capture moved).

Report under 450 words: per page the fixable differences first (file and value), then accepted ones; the German fit;
the Sleep detail tracks; the regressions.
