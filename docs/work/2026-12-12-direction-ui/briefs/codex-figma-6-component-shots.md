# Codex · Figma batch 6 · component screenshots (slice 2), 2026-12-12

The rules of `codex-figma-common.md` apply: read only, one call in flight, at most 8 a minute, every call logged in
`figma/calls.md` as it returns, no other file touched outside `docs/work/2026-12-12-direction-ui/figma/`.

**Budget: calls #179 to #198 and no more.** That is `create_session` (#179) plus the 19 screenshots below (#180–#198).
If a call fails, log it and go on with the next; don't retry (the budget has no room). Stop at #198 whatever happens.

Each call: `get_screenshot` on the node, `maxDimension` 4096, `enableBase64Response: true`. Write the inline PNG to
`figma/components/<slug>.png`, check that it's a PNG, and log its pixel size (`ok · W × H`). These are component sets
and masters, so the size is the node's size (plus Figma's border, if any), not 409 × 868.

| Order | Slug | Node |
|---|---|---|
| 1 | tab-bar | `131:617` |
| 2 | circle-button | `131:678` |
| 3 | progress | `131:722` |
| 4 | toggle | `131:730` |
| 5 | select-row | `131:780` |
| 6 | chip | `131:797` |
| 7 | button-primary | `131:619` |
| 8 | button-secondary | `131:622` |
| 9 | button-dark | `131:625` |
| 10 | button-quiet | `131:628` |
| 11 | input-field | `131:782` |
| 12 | segmented | `131:799` |
| 13 | card | `131:805` |
| 14 | banner | `131:807` |
| 15 | list-row | `131:818` |
| 16 | metric-tile | `131:841` |
| 17 | score-ring | `131:876` |
| 18 | dial | `131:881` |
| 19 | sleep-dial | `138:1857` |

Not in this batch (2026-12-13's budget): list-row-two-lines, stage-row, macro-row, notification, ruler, trend, bars,
week-day, sheet-header, empty-state, announcement-card, feature-row.

Report: the calls (#179–#?), each file with its pixel size, any failure, and for each PNG the size of the border Figma
added around the node (compare the PNG size with the node size in `figma/components.md`).
