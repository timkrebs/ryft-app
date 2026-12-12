# Codex · Figma batch 5 · slice 7 and the first states (31 calls, #148–#178)

Read `docs/work/2026-12-12-direction-ui/briefs/codex-figma-common.md` first and follow it. Calls #1–#147 are in
`figma/calls.md`; continue the numbering from the last row there (if it does not end at #147, start after the last
row and still make only the calls below). **Do not stop to ask; work through the whole list, then write the report.**
If one call fails, log it and go on. This is the last batch of the day: never exceed #180.

`get_screenshot` arguments, as in batch 4: `{"maxDimension": 2556, "enableBase64Response": true, …}`. Figma renders at
1x (D-L5); log the PNG size only.

## Calls
148. `create_session` (read-only reads of RYFT Direction frames for a SwiftUI rebuild).
149–178. For each frame, in this order: `get_design_context` (`figma/frames/<node>.tsx` + `.md`), then
`get_screenshot` (`figma/frames/<node>.png`).

| Order | Screen | Node |
|---|---|---|
| 1 | No device · Today (morning) | `139:1231` |
| 2 | No device · Morning check-in | `139:1318` |
| 3 | No device · Add sleep | `139:1376` |
| 4 | No device · Today (checked in) | `139:1468` |
| 5 | No device · Sleep detail | `139:1547` |
| 6 | No device · Health | `139:1636` |
| 7 | Today · Loading | `137:1033` |
| 8 | Train · Loading | `137:1205` |
| 9 | Fuel · Loading | `137:1342` |
| 10 | Health · Loading | `137:1501` |
| 11 | Today · Calibrating | `137:1701` |
| 12 | Today · Offline | `137:1857` |
| 13 | Recovery detail · Loading | `144:1322` |
| 14 | Sleep detail · Loading | `144:1480` |
| 15 | Train · Load · Loading | `144:1690` |

## After the calls (no more Figma calls)
Another Codex task may still be editing `frames.md`, `icons-seen.md`, `effects.md` and `contrast-findings.md`. **Do
not edit those four files.** Write only these new files:
1. `figma/batch-5.md` with four sections:
   - "Frames read": node, screen, `#<dc>/#<shot>`;
   - "Icons": every `Icon/…` layer name in these reads, the frames that use it, and any name that is not a key in
     `icons.json`;
   - "Effects": every shadow, blur or background blur not already in `figma/effects.md`, with frame and layer;
   - "Contrast and handover differences": every delta or state drawn as coloured or muted small text instead of
     Carbon with a 6 pt dot (handover §0.2), and every other difference from `handover.md`.
2. `figma/assets-batch-5.md` (as `assets-batch-3.md`, the status bar once at the top).
3. Report as the common brief says.
