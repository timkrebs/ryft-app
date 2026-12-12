# Typography

The component metadata names 18 text styles. The handover column gives size in points, numerical weight, tracking, and line height. CSS pixels below are measured at design scale (1×).

| Figma style | Family and weight | Size | Tracking (% / pt) | Raw line → exported CSS | Handover §2 | Comparison | Components |
|---|---|---|---|---|---|---|---|
| `Direction/Body/L medium` | Inter Medium (500) | 15 | 0% / 0 pt | 100 → normal | 15 / 500 · 0% · auto | Match | button-quiet, list-row, list-row-two-lines |
| `Direction/Body/M` | Inter Regular (400) | 14 | 0% / 0 pt | 100 → normal | 14 / 400 · 0% · auto | Match | list-row |
| `Direction/Body/M strong` | Inter Semi Bold (600) | 14 | 0% / 0 pt | 100 → normal | 14 / 600 · 0% · auto | Match | announcement-card, banner |
| `Direction/Button` | Inter Semi Bold (600) | 16 | 0% / 0 pt | 100 → normal | 16 / 600 · 0% · auto | Match | button-dark, button-primary, button-secondary, input-field, select-row |
| `Direction/Caption` | Inter Regular (400) | 12 | 0% / 0 pt | 100 → normal | 12 / 400 · 0% · auto | Match | list-row-two-lines, macro-row, notification, sleep-dial, stage-row |
| `Direction/Caption/medium` | Inter Medium (500) | 12 | 0% / 0 pt | 100 → normal | 12 / 500 · 0% · auto | Match | stage-row |
| `Direction/Card title` | Inter Semi Bold (600) | 15 | 0% / 0 pt | 100 → normal | 15 / 600 · 0% · auto | Match | announcement-card, feature-row, notification, week-day |
| `Direction/Headline` | Inter Semi Bold (600) | 18 | 0% / 0 pt | 100 → normal | 18 / 600 · 0% · auto | Match | empty-state, metric-tile |
| `Direction/Label` | Inter Regular (400) | 13 | 0% / 0 pt | 100 → normal | 13 / 400 · 0% · auto | Match | select-row |
| `Direction/Label/medium` | Inter Medium (500) | 13 | 0% / 0 pt | 100 → normal | 13 / 500 · 0% · auto | Match | chip, segmented |
| `Direction/Label/paragraph` | Inter Regular (400) | 13 | 0% / 0 pt | 18 → 18px | 13 / 400 · 0% · 18 | Match | announcement-card, empty-state, feature-row |
| `Direction/Label/strong` | Inter Semi Bold (600) | 13 | 0% / 0 pt | 100 → normal | 13 / 600 · 0% · auto | Match | empty-state, metric-tile, notification, segmented |
| `Direction/Score/M` | Inter Semi Bold (600) | 36 | -3% / -1.08 pt | 100 → normal | 36 / 600 · -3% · auto | Match | dial, score-ring |
| `Direction/Score/S` | Inter Semi Bold (600) | 30 | -3% / -0.9 pt | 100 → normal | 30 / 600 · -3% · auto | Match | sleep-dial |
| `Direction/Small` | Inter Regular (400) | 11 | 0% / 0 pt | 100 → normal | 11 / 400 · 0% · auto | Match | banner, macro-row, metric-tile, notification |
| `Direction/Small/medium` | Inter Medium (500) | 11 | 0% / 0 pt | 100 → normal | 11 / 500 · 0% · auto | Match | input-field, metric-tile, sleep-dial, tab-bar, week-day |
| `Direction/Small/strong` | Inter Semi Bold (600) | 11 | 0% / 0 pt | 100 → normal | 11 / 600 · 0% · auto | Match | announcement-card, tab-bar |
| `Direction/Title/Sheet` | Inter Semi Bold (600) | 24 | -1.5% / -0.36 pt | 100 → normal | 24 / 600 · -1.5% · auto | Match | sheet-header |

## What the line-height numbers establish

In [variables.md](discovery/variables.md), Small/strong and Small/medium both report `lineHeight: 100`. The serializer omits the unit field. The effective value for these styles is auto. The saved definition alone cannot establish whether the underlying Figma field used AUTO or a normalized percentage. In the [tab-bar code](components/tab-bar.tsx) both 11 pt labels explicitly use `leading-[normal]`, which sets CSS `line-height: normal` and leaves the used height to the font metrics. There is no fixed 100 pt line or explicit CSS 100% line height. In contrast, Label/paragraph reports 18, emits `leading-[18px]`, and matches the 18 pt line in §2.

Tracking is a percentage of the font size. For example, Score/M gives −3 in metadata and `tracking-[-1.08px]` in code (36 × −0.03).

## Handover styles outside this sample

`Micro`, `Micro/medium`, `Micro/strong`, `Caption/strong`, `Body/M medium`, `Body/L`, `Body/L paragraph`, `Score/XL`, `Score/L`, `Title/Screen`, `Title/Large`, `Title/Section`, `Tiny`, `Wordmark`. These styles have no named definition in the component responses.
