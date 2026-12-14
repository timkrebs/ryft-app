# Codex · Figma batch 4 · slices 5 and 6 (63 calls, #85–#147)

Read `docs/work/2026-12-12-direction-ui/briefs/codex-figma-common.md` first and follow it. Calls #1–#84 are in
`figma/calls.md`; continue the numbering. **Do not stop to ask; work through the whole list, then write the report.**
If one call fails, log it and go on with the next.

## Screenshot size check (first frame only)
In batch 3 every inline PNG came back at 409 × 868 (1x plus an 8 pt border). For **every** `get_screenshot` in this
batch pass exactly `{"maxDimension": 2556, "enableBase64Response": true, "nodeId": "<node>"}`, plus the Direction
file's key (file `MAChpyOXAIV6loMbRtzZx4`), and record in the log's Purpose column the arguments you passed, plus the `width`/`height`
and `original_width`/`original_height` that the response's JSON metadata reports, next to the size of the inline
PNG you saved. Do not make an extra call to test this.

## Calls
85. `create_session` (read-only reads of RYFT Direction frames for a SwiftUI rebuild).
86–147. For each frame below, in this order: `get_design_context` (`figma/frames/<node>.tsx` + `.md`, `:` → `-`),
then `get_screenshot` (`figma/frames/<node>.png`).

| Order | Screen | Node |
|---|---|---|
| 1 | Profile | `134:1268` |
| 2 | Profile · More | `134:1384` |
| 3 | RYFT Plus | `134:1505` |
| 4 | Body and baselines | `138:1122` |
| 5 | Goal | `138:1175` |
| 6 | Account | `138:1217` |
| 7 | Notifications | `138:1261` |
| 8 | Units and display | `138:1306` |
| 9 | Training | `138:1338` |
| 10 | Journal | `138:1374` |
| 11 | Bedtime and wake | `138:1425` |
| 12 | Devices and sync | `138:1508` |
| 13 | Advanced | `144:3458` |
| 14 | Apple Health | `138:1576` |
| 15 | Privacy and data | `138:1623` |
| 16 | What's new | `138:1667` |
| 17 | How RYFT scores | `138:1698` |
| 18 | Help and feedback | `138:1769` |
| 19 | Legal text | `138:1827` |
| 20 | 1 · Welcome | `132:591` |
| 21 | 2 · Account | `132:653` |
| 22 | 3 · Consent | `132:749` |
| 23 | 4 · Goal | `132:795` |
| 24 | 5 · About you | `132:850` |
| 25 | 6 · What do you wear | `132:898` |
| 26 | 7a · Direct connection | `132:962` |
| 27 | 7b · No device | `132:1028` |
| 28 | 8 · Apple Health | `132:1088` |
| 29 | 9 · Connected | `132:1154` |
| 30 | 10 · Notifications | `132:1212` |
| 31 | 11 · All set | `132:1262` |

## After the calls (no more Figma calls)
1. `figma/frames.md`: set Status to `read · #<dc>/#<shot>` for every frame read. Change nothing else.
2. Append to `figma/icons-seen.md` a section "Icons in frames (batch 4)", as in batch 3.
3. Write `figma/assets-batch-4.md` in the shape of `assets-batch-3.md`. Leave out the status-bar `Status` SVG (it is
   system chrome; list it once at the top only).
4. Append to `figma/effects.md` any shadow, blur or background blur in these frames that is not yet listed there
   (e.g. sheets, the search pill, floating buttons), with frame and layer.
5. Write `figma/connections-batch-4.md`: every prototype connection (tap target → destination frame, transition) the
   reads expose for these frames, if the returned code or metadata exposes any; say so plainly if none are exposed.
6. Report as the common brief says, plus: the screenshot size check result, anything that contradicts `handover.md`,
   and every delta or state drawn as coloured or muted small text instead of Carbon with a 6 pt dot (§0.2).
