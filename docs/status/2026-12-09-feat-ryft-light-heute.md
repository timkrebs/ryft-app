## 2026-12-09 · The Ryft light system, PR 4a: Today (Heute)

PR `design: Heute in the Ryft light system` (`feat/ryft-light-heute`, based on `feat/ryft-light-components` / #226).
Behind `app.design_ryft` (compiled default off); with the flag off nothing changes. Plan and decisions:
`docs/work/2026-12-09-ryft-light/pr4a-heute.md`.

### Done
- Today with the flag on: paper ground, ink and muted text, 1 pt lines, square cards and score tiles (topic tints, ink
  text, forest on Recovery), no Volt, glass, shadow or gradient. t1's order and gaps from its layer tree (97:484); the
  brief card from its design context (97:523): stance, Why link, Train ruler, Fuel as a three-line macro table, Recover,
  square status marks, the "Feeling off? Set a status" row.
- Every other card on Today (My Day, journal, check-in, Train, trends, Tonight, import, setup, hints, errors) and the
  coach marks are light too.
- The sheets Today opens: morning check-in (t6, style only; the due-day fix #227 is not on this base), status (t5),
  quick log (t7), "How today was decided" (t4), score guide (t2/t3), and their shared chrome.
- Tests: `TodayRyftLayoutTests` (393 and 375 pt, default and AX3: fit, no overlap, 44 pt targets; flag-off layout),
  `TodaySheetsRyftTests` and `TodaySheetsFlagOffTests` (the five sheets at 375 pt, default and AX3; old sizes with the
  flag off), plus env-var shot tests for captures.

### Open
- Frames read on 2026-12-10 (21 Figma calls through Codex, `figma/frames/`); Today and the sheets t4–t7 compared and
  matched (`pr4a-heute.md` → Frame comparison). **t2 Erholung and t3 Belastung are not built here:** Figma pushes a
  detail screen from a tile, the app switches tab; their content goes with the Insights (4e) and Fitness (4c) PRs.
- Captures are local (`captures/pr4a/`, about 15 MB, not committed); the PR body gets the comparison set.

### Verified
- Simulator only (iPhone 18 Pro and iPhone SE 3rd gen sizes, iOS 27.2); the device check is the owner's.

### Blocked on the owner
- Nothing.
