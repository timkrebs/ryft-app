# Slice 6 · Codex compare task

The rules of `briefs/slice-3-codex-compare.md` apply, with these inputs and changes. You edit no Swift; you write only
in `build/scratch/` and `docs/work/2026-12-12-direction-ui/compare.md`. No git writes, no attribution lines.

Inputs: `build/scratch/s6-en.xcresult` and `build/scratch/s6-de.xcresult` (iPhone 15 Pro, iOS 27.2,
`DirectionScreenshotTests`, captured by the lead from the uncommitted slice 6 tree).

1. Export both to `build/scratch/s6-en-images/` and `build/scratch/s6-de-images/`; list the PNGs with pixel sizes and
   check that every name of `scripts/direction-shots.sh`'s list is there in both languages (AX3 for the tabs).
2. Compare into `build/scratch/s6-en-compare/` and `build/scratch/s6-de-compare/`:
   - the twelve onboarding screens in English against their frames (`briefs/slice-6-common.md` table);
   - the twelve German captures for fit only (truncated, clipped or overflowing text, a line that wraps where the
     English doesn't, a button label that leaves its button);
   - **regressions**: every other capture (tabs default and AX3, both languages; the detail pages; the Profile pages;
     every component) against slice 5's images in `build/scratch/s5-en-r2-images/` and `s5-de-r2-images/`: pixel
     identity or the differing regions. Slice 6 changed `DirectionLabeledField`, `DirectionSelectRow`,
     `DirectionRoot`, `DirectionAppShell` and `DirectionProfile`, so name every capture that moved and whether it moved
     toward or away from Figma.
3. **Look at each side-by-side.** For each of the twelve screens: every difference over 1 pt or in colour, with element,
   expected and found, and the likely cause in code (file and value), split into **fixable** and **accepted** (system
   chrome, D-L6 deltas and states, D-L33 Inter outlines, glass and shadow rendering D-L21, the wordmark D-A6).
4. Add a `## Slice 6` section to `compare.md`: one line per screen (node, capture link, "matches" or the remaining
   differences with their reason), the German fit result, and a short regression paragraph (update an earlier line only
   if its capture moved).

Report under 450 words: per screen the fixable differences first (file and value), then accepted ones; the German fit;
the regressions.
