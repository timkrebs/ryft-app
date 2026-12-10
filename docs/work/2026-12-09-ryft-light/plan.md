# The Ryft light system: plan (2026-12-09)

The owner's instruction: [`owner-prompt.md`](owner-prompt.md) (verbatim, the program's source of truth). Decisions:
[ADR 0031](../../adr/0031-ryft-light-system.md). Tables: [`tokens.md`](tokens.md), [`type.md`](type.md). What Figma
returned: [`figma/`](figma/) (calls logged in [`figma/calls.md`](figma/calls.md)).

One PR each, every one behind `app.design_ryft` (compiled default off), each from fresh `main`:

| # | Title | Scope | Frames |
| --- | --- | --- | --- |
| 1 | `docs: the Ryft light system (Step 0, ADR, tokens and type)` | Step 0, ADR 0031, tables, `CLAUDE.md` | — |
| 2 | `design: …` | `Theme.Ryft`, `RyftType`, Inter and IBM Plex Mono + licences, `UIAppFonts`, the flag, `RyftTokenTests` | — |
| 3 | `design: …` | card, score tile, metric tile, topic pill, buttons, chips, switch, headers, nav bar, food row, pixel R lockup | Design System components |
| 4a | `today: …` | Today | t1–t7 |
| 4b | `sleep: …` | Sleep | s1–s4 |
| 4c | `fitness: …` | Fitness (without the muscle map); **plus t3 Belastung** (deferred from 4a: Strain detail with today's sessions and HR zones, `figma/frames/t3.*`) | f1–f6, f9, f10, f13, t3 |
| 4d | `nutrition: …` | Nutrition journal, camera (light chrome) | n1–n14 |
| 4e | `insights: …` | Insights, coach; **plus t2 Erholung** (deferred from 4a: Recovery detail with contributors and 14 days, `figma/frames/t2.*`) | i1–i6, c1, t2 |
| 4f | `profile: …` | Profile, onboarding, sheets | p1–p7, o1–o9 |
| 5 | `fitness: the muscle map in the Ryft colours` | muscle map | f7, f7b, f8, f11 |
| — | "ready to switch on" in STATUS; the program ends here | ADR 0031 §9.2–3 | — |
| — | cutover: a separate owner decision after the operator's full rollout | ADR 0031 §9.3–5 | — |

PR 3 first reads the Design System's components (one `get_design_context` and one `get_screenshot` per component
group: score card, metric tile, topic pills, buttons, chips, switch, tabs, headers, food row, the logo; about 20
calls) and saves them under `figma/components/<group>.*`, so insets, gaps and thumb positions come from Figma.

Per tab PR: one `get_design_context` and one `get_screenshot` per frame (Codex has the Figma MCP), saved under
`figma/frames/<key>.*` before any code; that is 122 calls for 61 frames, so at most about 60 frames a day, two Codex
batches at a time. `docs/CHART_STYLE.md` (still "dark only, ADR 0016") is rewritten by the first tab PR that touches a
chart.

## Open, decided

- **f12 does not exist; f7b is the 61st frame** (`figma/frames.md`). PR 5 covers it.
- **Variables:** the collection is the 16 colours (`tokens.md` → Completeness).
- **Units:** tracking is percent of size, line height a multiple of size (`type.md`).
- **Tokens as one-value colour sets** (`Ryft*`), named by `Theme.Ryft` constants and pinned by a test, so the widget
  and the parity check can share them (ADR 0010; `tokens.md`).
- **Every height that holds text is a minimum** (button, chip, nav bar, header).
- **The flag is a remote key** (no contract change, ADR 0031 §8); no DEBUG-only toggle.
