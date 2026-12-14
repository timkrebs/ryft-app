# Slice 4 · Codex compare task

The rules of `briefs/slice-3-codex-compare.md` apply, with these inputs and changes. You edit no Swift; you write only
in `build/scratch/` and `docs/work/2026-12-12-direction-ui/compare.md`. No git writes, no attribution lines.

Inputs: `build/scratch/s4-en.xcresult` and `build/scratch/s4-de.xcresult` (iPhone 15 Pro, iOS 27.2,
`DirectionScreenshotTests`, captured by the lead from the uncommitted slice 4 tree).

1. Export both to `build/scratch/s4-en-images/` and `build/scratch/s4-de-images/`; list the PNGs with pixel sizes.
2. Compare into `build/scratch/s4-en-compare/` and `build/scratch/s4-de-compare/`:
   - the nine detail pages in English against their frames, and `recovery-detail-de`/`sleep-detail-de` against
     `148-2495.png`/`148-2353.png`; the other seven German pages for fit only (truncated, clipped or overflowing text);
   - **regressions**: every tab screen (default and AX3, both languages) and every component capture against the slice 3
     round 5 images in `build/scratch/s3-en-5-compare/` and `s3-de-5-compare/` (pixel identity or the differing
     regions), and every component with `--component` against its Figma PNG. Slice 4 changed `DirectionLoadDial`,
     `DirectionScoreRing`, `DirectionBannerRow`, `DirectionBarRows`, `DirectionMetricTile`, `DirectionSettingsRow` and
     the tab screens' tap wiring, so name every capture that moved and say whether it moved toward or away from Figma.
3. **Look at each side-by-side.** For each of the nine pages: every difference over 1 pt or in colour, with element,
   expected and found, and the likely cause in code (file and value), split into **fixable** and **accepted** (system
   chrome, D-L6 deltas, D-L33 Inter outlines, glass and shadow rendering D-L21, D-L34 system sheet). Muscle groups is
   compared like any other screen: the body figures and the state colours are checked, not excused.
4. Replace the `## Slice 4` section of `compare.md` with: one line per page (node, capture link, "matches" or the
   remaining differences with their reason), the two German pairs, the German fit result for the other seven, and a
   short regression paragraph for the tabs and components (update a slice 2/3 line only if its capture moved).

Report under 450 words: per page the fixable differences first (file and value), then accepted ones; the German fit;
the regressions.
