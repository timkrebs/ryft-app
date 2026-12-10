# PR 3 · `design: shared components` (2026-12-09)

Base: `feat/ryft-light-theme` (PR #225, not merged when this started). Branch `feat/ryft-light-components`; the PR
targets `feat/ryft-light-theme` and is retargeted to `main` when #225 merges (then `origin/main` is merged in, no rebase).

Figma: the Design System components, read once by Codex into [`figma/components/`](figma/components/) (calls in
[`figma/calls.md`](figma/calls.md)).

## Tickets

| # | Ticket | Owner | Files (owned) |
| --- | --- | --- | --- |
| A | Primitives + wiring: card and nested panel, score tile, primary/secondary button, chip, switch, checkmark, status mark, section header, logo (pixel R + "ryft"); the components section of the Ryft light preview | Codex (writer) → ios-lead (gate) | `Design/Ryft/*` (new), `Card.swift`, `GlowTile.swift`, `PillButton.swift`, chip files, `RyftToggleStyle.swift`, `RyftHeader.swift`, `RyftMark.swift` use sites, `RyftLightPreviewScreen.swift` |
| B | Screen header (title, date navigation, actions) with a named gap between the actions row and the day-navigation row (flag on **and** off: device bug on main), the docked nav bar | Codex (writer) → ios-lead (gate) | `ScreenHeader.swift`, `HeaderActions.swift`, `CircleButton.swift`, `RyftTabBar.swift`, `SleepView.swift`, `StrainView.swift`, their layout files, header/nav tests |

A and B run in parallel in two worktrees from the same base (no shared file); B merges into A's branch, then one gate.

## Acceptance criteria

1. Flag **off**: every screen renders as on the base branch, except the header gap fix (3).
2. With the flag **on**, cards, score tiles, filled buttons, chips, tab bars and screen headers paint their Ryft
   backgrounds. Shared foreground components adopt the Ryft look on those surfaces as described in Decisions.
   Ryft chrome uses square corners, flat fills, 1 pt `line`, tokens from `Theme.Ryft` and type from `RyftType`.
3. Sleep and Fitness with `structureV2`: the header-actions row and the day-navigation row are separated by
   `ScreenHeaderSpec.actionsGap` (named, on the 4 pt grid); the 44 pt hit boxes don't overlap. Tested at AX3 on the
   iPhone SE (3rd generation, 375 pt) and the default size, flag on and off.
4. Icon buttons 44 pt; chips and text links have a ≥ 44 pt hit area (tested).
5. Profile → Developer → Ryft light preview has a "Components" section showing every component.
6. Gate: `make lint`, `make style`, strict-warnings build for testing, `PresentedRootTests`, `ReduceMotionScanTests`,
   every touched test class and the new tests.

## Decisions

- BrandLockup switches with its screens (Welcome, Profile) in PR 4f; on today's dark grounds an ink lockup is 1.07:1.
- With `designRyft` on, a shared component that paints its own Ryft background can adopt the new look on any tab.
  Its content inherits `ryftSurface`. Shared text, marks, links and toggle rows use the Ryft look only on that surface.
  On Nocturne backgrounds they keep the Nocturne look until the tab migrates.
- A `Card` inside a `Card` draws the nested panel (panel fill, no line) with the flag on; the depth travels in the
  environment.
- The score tile's topic is derived from the Nocturne metric colour a `GlowTile` already receives (no caller changes).
- The header gap fix applies with the flag off too (brief: a bug on main).
- `actionsGap` = 8 pt (2 × the grid): with 44 pt targets on both rows nothing overlaps, and it matches the header's
  8 pt action spacing in Figma (`Ryft/Kopf/Tab`).
- The score tile keeps the caller's row width and minimum height (`GlowTile` kinds); Figma's 140 × 106 is sample size.
- Nutrition never appears as a score tile, also not in the catalog (ADR 0031 decision 6).
- Switch off-state outline: Figma's `line` (1 pt); the muted thumb carries the state (≥ 3:1 on panel).
- Checkmark: not in Figma; a 20 pt square, ink outline, ink fill with a paper check when checked, 44 pt target.
- Status mark: Figma's 8 pt ink square (Today brief); pending and missing are 1 pt outlines in ink and muted.
- Header avatar sync dot: an 8 pt square, forest when up to date, ink when failed, panel while syncing; the state
  stays in VoiceOver's value, never colour alone.
- Nav bar labels are capped at the Nocturne bar's maximum Dynamic Type size, one line (scaled down to 0.6 in a 75 pt
  column), with the Large Content Viewer beyond; avatar initials are fixed like an icon.
- `Wordmark` alone renders only "ryft" with the flag on (the launch stage draws its own mark beside it).
- Component-internal Figma measurements off the 4 pt grid (3 pt switch inset, 5 pt tab icon gap, 6 pt value–unit gap,
  15 pt icons, 22/6 pt button insets) are named constants with their node IDs (ADR 0031 §2 exception).
- Codex hit its usage limit mid-implementation (2026-12-09 ~19:00, resets 2026-12-10 08:57); the lead finished the
  integration, review fixes and gate.
