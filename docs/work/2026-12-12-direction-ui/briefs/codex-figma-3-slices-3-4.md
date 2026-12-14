# Codex · Figma batch 3 · slices 3 and 4 (45 calls, #40–#84)

Read `docs/work/2026-12-12-direction-ui/briefs/codex-figma-common.md` first and follow it (the screenshot rule changed:
base64, no curl). Calls #1–#39 are in `figma/calls.md`; continue the numbering. **Do not stop to ask; work through
the whole list, then write the report.** If one call fails, log it and go on with the next.

## Calls
40. `create_session` (read-only reads of RYFT Direction frames for a SwiftUI rebuild).
41. `get_variable_defs` on `131:632` (Circle button, Icon=Back): looking for the effect style `Direction/Glass`. Save
    as `figma/discovery/variables-circle-button.md`.
42. `get_variable_defs` on `125:483` (Quick Add, a sheet over a tab): looking for `Direction/Sheet` and
    `Direction/Float`. Save as `figma/discovery/variables-quick-add.md`.
43–84. For each frame below, in this order: `get_design_context` (saved as `figma/frames/<node>.tsx` + `.md`, with
    `:` → `-` in the file name), then `get_screenshot` (`figma/frames/<node>.png`). Two calls per frame.

| Order | Screen | Node |
|---|---|---|
| 1 | Today | `116:494` |
| 2 | Train | `116:770` |
| 3 | Fuel | `116:1024` |
| 4 | Health | `116:1295` |
| 5 | Quick Add | `125:483` |
| 6 | Today (DE) | `148:1649` |
| 7 | Train (DE) | `148:1774` |
| 8 | Fuel (DE) | `148:1864` |
| 9 | Health (DE) | `148:1958` |
| 10 | Quick Add (DE) | `148:2092` |
| 11 | Recovery detail | `133:841` |
| 12 | Sleep detail | `125:761` |
| 13 | Train · Load | `133:956` |
| 14 | Muscle groups | `133:1101` |
| 15 | Select activity | `133:1278` |
| 16 | Effort | `133:1415` |
| 17 | Nutrition score | `134:914` |
| 18 | Nutrition · Quality | `134:1024` |
| 19 | RYFT Age | `134:1165` |
| 20 | Sleep detail (DE) | `148:2353` |
| 21 | Recovery detail (DE) | `148:2495` |

If a `get_design_context` returns metadata only because the frame is too large, keep it, do not repeat it, and note
it in the report.

## After the calls (no more Figma calls)
1. In `figma/frames.md`, set the Status column of every frame read to `read · #<dc>/#<shot>` (the call numbers), and
   for the App frames replace "App" in the Section column with the parent section the read names, if it names one.
   Change nothing else in that file.
2. Append to `figma/effects.md` a section "Effect styles from variable reads (#41, #42)" with every effect value
   those two calls returned (type, offset, radius/blur, spread, colour, opacity), compared with handover §1.
3. Append to `figma/icons-seen.md` a section "Icons in frames (batch 3)": every `Icon/…` layer name in the 21 frame
   reads, which frames use it, and any name that is not a key in `icons.json`.
4. Write `figma/assets-batch-3.md`: for each frame, the asset URLs its `get_design_context` returned that are **not**
   icons from `icons.json` and not plain shapes — e.g. the wordmark, the muscle figure, illustrations, the mascot,
   images — with the layer name, the node of that layer, its size, and the URL. Do not download them.
5. Report as the common brief says, plus: the PNG pixel sizes you got, and anything in a frame that contradicts
   `handover.md` (names, sizes, values), and every place where a delta or state is drawn as coloured small text
   instead of Carbon text with a 6 pt coloured dot (handover §0.2).
