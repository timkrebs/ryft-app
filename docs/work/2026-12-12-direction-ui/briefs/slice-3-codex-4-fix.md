# Slice 3 · Codex task 4: compare all tabs, then fix

Read `briefs/slice-3-common.md` (→ `slice-2-common.md`). You are the only writer. Inputs: the lead's captures
`build/scratch/s3-en-2.xcresult` (English: specimen, today, quick-add, train, fuel, health, AX3 tabs, components) and
`build/scratch/s3-de-2.xcresult` (German), iPhone 15 Pro, iOS 27.2. They use D-L33 (Inter variable, `opsz` 14 at every
size; read `decisions.md` D-A9 and D-L33).

## 1. Compare
As `briefs/slice-3-codex-compare.md` steps 1–3 for both bundles, into `build/scratch/s3-{en,de}-2-images/` and
`…-compare/`. Every screen against its frame (English `116-494`, `125-483`, `116-770`, `116-1024`, `116-1295`; German
`148-1649`, `148-2092`, `148-1774`, `148-1864`, `148-1958`), every component with a reference PNG. Look at every
side-by-side. Check the German and the AX3 captures for truncated, clipped or overflowing text.

## 2. Fix every fixable difference
At least these, found on the first capture (`build/scratch/s3-en-1-compare/screen-measurements.tsv`):
- **Date**: the fixture's date renders "Sat 12. Dec"; the frame says "Sat, Dec 12" (and the German frame its own form).
  Use a date format that gives the frame's text in English and the German frame's in German.
- **Percent**: no space before `%` where the frame has none (English); German follows the German frame.
- **Score unit gap**: the 3 pt gap moves Recovery, Strain and Sleep's `%` 4 / 8 / 10 pt left. Take the gap from the read.
- Recovery's label 2 pt high, bedtime 3 pt left, the sleep dashes 2 pt out of phase, the range outline `#FFD3C6` vs
  `#FFD4C7`.
- **Dock over content**: the shell paints the tab-bar dock over My Focus across 12 pt. The frame's last card must be
  reachable: add bottom content inset so scrolled content clears the bar, and keep the frame's layout at scroll 0.
- **AX3 tab bar**: "Toda/y" and "Heal/th" break mid-word. Labels must never break inside a word: let the bar grow,
  shrink to fit (`minimumScaleFactor` no lower than 0.8) or wrap at word boundaries. Pick the least invasive and say why.
- **Quick Add sheet**: on iOS 26+ the system sheet at a custom detent floats inset (8 pt sides and bottom). Keep the
  system sheet (owner prompt), and set the detent so that the sheet's **top edge lands at y 290** as in the frame;
  the inset is system chrome, recorded as accepted. The dim behind it: the frame's exposed card reads `#CCCCCC`, the
  capture `#ABABAB`. If the system dim can't be matched, record it as accepted (system chrome) and don't fake a
  second dim.
- **Specimen** still labels variable Inter "Inter 18 pt": relabel it (Controls/Specimen are Debug, verbatim text).
- Everything the new compare finds on Train, Fuel, Health and the German screens.

Don't touch `DirectionInterVariable.swift` or the Inter tests (the lead owns D-L33).

## 3. Record
- Rewrite `compare.md` → add "## Slice 3 · Tabs": one line per screen and language (node, capture, "matches" or the
  remaining differences with their reason), the AX3 and German fit checks, and a "Text widths after D-L33" table: the
  seven slice-2 runs, before (18 pt cut) → after (variable, opsz 14) → Figma. Update the slice-2 component rows whose
  status changed (now matching or now differing), with the reason.
- Your remaining decisions go into your report (the lead writes them into `decisions.md`).

## Report
As `slice-2-common.md` → Report (under 450 words), plus: per screen fixed / remaining, the German and AX3 fit, and the
list of what you could not fix with the reason. The lead re-captures after you.
