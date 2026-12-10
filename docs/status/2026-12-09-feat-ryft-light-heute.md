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
- **Figma frames t1–t7 not read** (2026-12-09 night: the Figma MCP was refused for the lead and subagents, and Codex
  was out of quota until 2026-12-10 08:57). The build follows t1's saved layer tree, the brief card's saved design
  context, the component reads and the token table. The frame-by-frame comparison (the orbit's light look first) runs
  after the reads and before the push.
- Captures are local (`captures/pr4a/`, about 15 MB, not committed); the PR body gets the comparison set.

### Verified
- Simulator only (iPhone 18 Pro and iPhone SE 3rd gen sizes, iOS 27.2); the device check is the owner's.

### Blocked on the owner
- Nothing.
