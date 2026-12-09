## 2026-12-08 · Compact Today (C1–C5)

PR #220 (`figma/today-t1`).

- Done (Figma slice C, `t1`), all behind `today.redesign`, which is compiled off:
  - C1: the compact orbit, with no 7-day change;
  - C2: one row of three tiles, with Schlaf showing the served share of need, and a column from AX1;
  - C3: the compact brief;
  - C4: the status link below the brief;
  - C5: "Check in" in the hero whenever one is due, the pending or blocker line kept (fix round 1).
  - C6 (the landing) is out, by decision C-3. With the flag off, Today is unchanged.
- Done in fix round 3 (Codex r2): the hero, the check-in card and the brief's "Check in" open the sheet on the
  account's due day and its clock (`TodayViewModel.makeCheckinSheet`); quick log and history keep the phone's day (D7).
  Tests: `TodayHeroCheckinDayTests` (the phone a day ahead of and behind the account).
- Merged with #216: the classic tiles keep #216's strain target; the compact tiles show none (they have no ruler).
- Verified on the simulator only (iOS 27.2):
  - 440 tests in the Today, orbit, coach-brief and flag suites;
  - six captures (EN/DE: default, AX3, check-in due) in the
    [capture index](../work/2026-12-08-today-t1/shots/index.md).
  - Fix round 1: `TodayCompactTests` and the German coordinate-tap UI tests (`TodayCompactTileUITests`: default, AX3,
    AX5), with the brand fonts installed.
- Open:
  - the owner checks it on his phone with the Debug flag override;
  - the glass (slice D) changes `Card` and `GlowTile` underneath;
  - a later PR turns the flag on.
