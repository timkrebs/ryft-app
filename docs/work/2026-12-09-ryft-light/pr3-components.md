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
2. Flag **on**: every use of `Card`, the score tiles, `PillButton`, the chips, `.toggleStyle(.ryft)`, the tab bar, the
   screen header and the logo draws the Ryft piece: radius 0, no shadow/blur/glass/gradient, 1 pt `line`, tokens from
   `Theme.Ryft`, type from `RyftType`.
3. Sleep and Fitness with `structureV2`: the header-actions row and the day-navigation row are separated by
   `ScreenHeaderSpec.actionsGap` (named, on the 4 pt grid); the 44 pt hit boxes don't overlap. Tested at AX3 on the
   iPhone SE (3rd generation, 375 pt) and the default size, flag on and off.
4. Icon buttons 44 pt; chips and text links have a ≥ 44 pt hit area (tested).
5. Profile → Developer → Ryft light preview has a "Components" section showing every component.
6. Gate: `make lint`, `make style`, strict-warnings build for testing, `PresentedRootTests`, `ReduceMotionScanTests`,
   every touched test class and the new tests.

## Decisions

- The existing components switch their look on `@Environment(\.designRyft)`; the Ryft pieces are new views under
  `Design/Ryft/`, so the flag-off path keeps today's code untouched.
- A `Card` inside a `Card` draws the nested panel (panel fill, no line) with the flag on; the depth travels in the
  environment.
- The score tile's topic is derived from the Nocturne metric colour a `GlowTile` already receives (no caller changes).
- The header gap fix applies with the flag off too (brief: a bug on main).
