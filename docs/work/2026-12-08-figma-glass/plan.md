# Figma slice D: the glass look (D1–D3), 2026-12-08

Brief: the head-architect's slice D brief (audit 2 §2 D, owner decisions D-1, D-2 of 2026-12-08). One PR, branch
`figma/glass`, flag `app.glass` compiled default **off**. Decision record: [ADR 0029](../../adr/0029-glass-surface.md).

| Ticket | Acceptance criteria | Owner | Status |
| --- | --- | --- | --- |
| D1 Components | `GlassSurface` (fill, 1 pt gradient rim, top highlight) in `Card`, `NeutralTile`, `GroupedCard` and the other card grounds; the rim on `GlowTile`; `BackgroundLight` per tab; APIs of the shared components unchanged; flag off draws as before; Reduce Transparency → opaque `surface`, no light; previews at default and AX3 | Codex, corrected by ios-lead | done |
| D2 Measurements | `textSecondary`/`textTertiary` ≥ 4.5:1 on the lightest spot, on a card and on the light (`GlassContrastTests`); scroll cost of Activities (Train history), Profile, Fitness with and without blur (`GlassScrollPerformanceUITests`, `GLASS_PERF=1`) | Codex (tests), ios-lead (runs) | see PR |
| D3 Rollout | `app.glass` in `FeatureFlag`, off; Debug override and `-RyftFlags` reach it; captures of every tab, glass and flat, EN and DE, default and AX3 (`GlassShotsTests`, `GLASS_SHOTS_DIR`) | Codex, ios-lead | see PR |

## Decisions

- **Contrast beats the look (audit §2 D, rule 3).** Figma's 6 % fill alone puts the 48 % tertiary ink at 4.485:1 on
  `background`, and any light lowers it further; tokens.md's "raise the fill" lightens the ground and makes it worse.
  The fill is 3 % and the light 1–2.5 % per colour, the largest half-point steps that pass with every composite
  rounded to 8 bits the unfavourable way (code-reviewer: exact decimals passed by less than one 8-bit step). A stronger look needs
  brighter inks (Figma: 66 % / 54 %): an owner question, not taken here.
- **No backdrop blur by default (D-2).** Behind a card is the flat background and a static gradient that is already
  soft; a blur adds almost nothing visible and costs an offscreen pass per card. `-RyftGlassBlur material` (Debug) is
  there for the measurement.
- **Dark only.** The brief asks for light and dark captures; the app is dark-only (ADR 0016), so there is no light one.
- **One flag line of its own** in `compiledDefault`, so #216 (every feature on) merges without a conflict there.

## Risks

- Parallel PRs (muscle map, Today `t1`) build on `Card`/`GlowTile`: their APIs are unchanged; `TodayView` and
  `StrainView` get one changed line each (`ScreenScaffold(…, lightArea:)`).
- Sheets on sheets: `presentedRoot()` forwards the glass settings; a presentation without it stays flat (no crash).
