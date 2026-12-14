# Codex · Figma batch 2 · components and tokens (33 calls, #7–#39)

Read `docs/work/2026-12-12-direction-ui/briefs/codex-figma-common.md` first and follow it. Calls #1–#6 are already in
`figma/calls.md`; continue the numbering. Inputs you already have: `figma/discovery/components.md`,
`figma/discovery/components-page.xml`, `figma/discovery/variables.md`, `figma/discovery/variables-summary.md`.

The lead decided (D-L3 in decisions.md): the Components page has no frame or section around the 25 standalone masters,
so each set and each master gets its own `get_design_context`, and the screenshots come from **one** page-level
`get_screenshot` that is cropped per component later from the metadata coordinates.

## Calls
7. `create_session` (same description as batch 1).
8. `get_screenshot` on the page `130:519`. `maxDimension` = 3 × the larger side of the page's content bounds from
   `components-page.xml`, capped at 16384 (record the value you chose and why). Save as
   `figma/components/_page.png`. **If the page node is refused**, do not retry it; instead, at the end of the batch,
   take `get_screenshot` (`maxDimension` 2556) of the six component sets `131:617`, `131:678`, `131:722`, `131:730`,
   `131:780`, `131:797` only, as `figma/components/<slug>.png`, and list the 25 masters still without a screenshot.
9–39. `get_design_context` on each of these 31 nodes, in this order, saved as `figma/components/<slug>.tsx` and `.md`:

| Slug | Node |
|---|---|
| tab-bar | `131:617` |
| circle-button | `131:678` |
| progress | `131:722` |
| toggle | `131:730` |
| select-row | `131:780` |
| chip | `131:797` |
| button-primary | `131:619` |
| button-secondary | `131:622` |
| button-dark | `131:625` |
| button-quiet | `131:628` |
| input-field | `131:782` |
| segmented | `131:799` |
| card | `131:805` |
| banner | `131:807` |
| list-row | `131:818` |
| list-row-two-lines | `131:829` |
| metric-tile | `131:841` |
| stage-row | `131:851` |
| macro-row | `131:858` |
| notification | `131:863` |
| ruler | `131:871` |
| score-ring | `131:876` |
| dial | `131:881` |
| trend | `131:887` |
| bars | `131:891` |
| week-day | `131:904` |
| sheet-header | `131:910` |
| sleep-dial | `138:1857` |
| empty-state | `144:3515` |
| announcement-card | `157:1769` |
| feature-row | `157:1780` |

(That is 31 nodes; with calls 7 and 8 the batch is 33 calls, #7–#39. Stay at that.)

If a set returns only metadata because the output is too large, do **not** call again with `forceCode`; note it, and
the lead decides.

## Then, from the saved files only (no more calls), write
- `figma/components.md`: index — slug, node, size, variants, files saved, the crop rectangle in `_page.png` (page
  pixels) for each component computed from `components-page.xml`, and the SwiftUI name from handover §4.
- `figma/tokens.md`: every colour (name → hex, opacity if any) and every non-colour value that recurs (radii, paddings,
  heights, strokes) found in the component reads, each with the component(s) it came from, side by side with handover
  §1. Mark every difference.
- `figma/type.md`: every text style `Direction/*` seen (family, weight, size, tracking as % and pt, line height),
  compared with handover §2, including what `lineHeight: 100` means in `figma/discovery/variables.md` (unit) and whether
  the returned code sets a line height for "auto" styles.
- `figma/effects.md`: every shadow, blur and background-blur value seen (`Direction/Glass`, `Direction/Float`,
  `Direction/Sheet`, and any unnamed one), with the component it came from, compared with handover §1. `Direction/Float`
  is not in the handover; record where it is used.
- `figma/icons-seen.md`: icon layer names used inside the components, so the lead can match them against `icons.json`
  (read `docs/work/2026-12-12-direction-ui/icons.json` for its keys; list icons used but not in it).
