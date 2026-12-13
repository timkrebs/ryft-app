# Codex · Figma batch 9 · the taps of slice 5's Profile frames, 2026-12-13

The rules of `codex-figma-common.md` apply: read only, one call in flight, at most 8 a minute, every call logged in
`figma/calls.md` as it returns (under the existing `## 2026-12-13` heading, same columns as #217–#226), no file touched
outside `docs/work/2026-12-12-direction-ui/figma/`. `get_interaction_context` is allowed in this batch. No git writes,
no attribution lines, scratch only in `build/scratch/`.

**Budget: 20 calls, #227 to #246, dated 2026-12-13.** If a call fails, log it and go on; don't retry. Stop at #246
whatever happens.

1. `create_session` on file `MAChpyOXAIV6loMbRtzZx4` (#227).
2. Nineteen `get_interaction_context` reads (#228–#246), one per frame, in this order:

   | Frame | Node |
   |---|---|
   | Profile | `134:1268` |
   | Profile · More | `134:1384` |
   | RYFT Plus | `134:1505` |
   | Body and baselines | `138:1122` |
   | Goal | `138:1175` |
   | Account | `138:1217` |
   | Notifications | `138:1261` |
   | Units and display | `138:1306` |
   | Training | `138:1338` |
   | Journal | `138:1374` |
   | Bedtime and wake | `138:1425` |
   | Devices and sync | `138:1508` |
   | Advanced | `144:3458` |
   | Apple Health | `138:1576` |
   | Privacy and data | `138:1623` |
   | What's new | `138:1667` |
   | How RYFT scores | `138:1698` |
   | Help and feedback | `138:1769` |
   | Legal text | `138:1827` |

   Save each as `figma/frames/<node with - for :>.interactions.md` in the shape of `figma/frames/133-841.interactions.md`:
   a table (source layer, source node, trigger, action, destination frame name from `figma/frames.md`, destination
   node, and the transition type and direction), then the raw JSON under "## Figma response". `BACK` and `CLOSE`
   actions have no destination node: write the action as returned. A frame with no interactions gets a file that says
   so, with the raw response.
3. Append a summary table to `figma/connections-batch-4.md` under a new heading "Profile and its pages (batch 9)", in
   the columns of "Detail pages (batch 8)".

Report (under 300 words): the calls with numbers and times, and the tap table (frame → source → action → destination,
transition) for the nineteen frames.
