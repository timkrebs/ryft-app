## 2026-12-10 · The Ryft light system, PR 4b (Sleep)

PR `design: Schlaf in the Ryft light system` on `feat/ryft-light-schlaf`.

### Done

- Added the overview, Night, Tonight and history behind `app.design_ryft`. Night and history use the served measurements. Both bedtime entries share the current recommendation.
- 2026-12-11, owner's device finding: the history's nights show their stages (one bar from the served percentages, with the durations under it), bed and wake times and quality again, and the range's average quality. No Figma frame: s4's lined-card pattern, extended.

### Open

- Device check by the owner (flag on and off), then push, PR and the Codex review rounds.
- Simulator-verified only: s1–s4 captures (demo data), AX3 and 375 pt hosted layout tests.

### Blocked

- Missing sleep measurements and the 14-day range are tracked in `docs/API_REQUESTS.md`.
