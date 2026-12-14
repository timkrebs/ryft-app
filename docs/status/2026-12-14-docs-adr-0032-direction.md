# ADR 0032 · Direction is RYFT's only UI · 2026-12-14

PR: "docs: ADR 0032, Direction replaces the light system", from `docs/adr-0032-direction`. Docs only; nothing changes
in the app.

Done:
- `docs/adr/0032-direction.md` records the owner's decisions of 2026-12-14: Direction replaces the Ryft light system
  and Nocturne; System type, light scheme; one `App` with a root switch latched per launch on `app.design_direction`
  (compiled default off); `Ryft/Direction/` as a pure view layer and `Ryft/DirectionLive/` as the only mapping; the beta
  scope live and the rest "Coming soon"; the honest states; the check-in mapping (5 steps → 2, 4, 6, 8, 10; soreness
  none → false); the launch colour; the cutover.
- ADR 0031 is marked superseded by 0032; its app-icon amendment of 2026-12-14 carries over.
- `CLAUDE.md`'s Design rules now point to ADR 0032.

Open:
- `.claude/skills/ryft-app-conventions/SKILL.md` rule 8 still describes ADR 0030. The session's edit of the skill was
  refused by the harness, so it needs an allowed session or the owner.
- Step C (`feat/day-energy-decoding`), F1 and F2, then the areas, as in the data map's §5.

Blocked on the owner:
- Nothing for this PR beyond the merge.
