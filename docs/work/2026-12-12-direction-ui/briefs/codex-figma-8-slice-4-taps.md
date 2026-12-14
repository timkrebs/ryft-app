# Codex · Figma batch 8 · the taps of slice 4's nine detail frames, 2026-12-13

The rules of `codex-figma-common.md` apply: read only, one call in flight, at most 8 a minute, every call logged in
`figma/calls.md` as it returns (under the existing `## 2026-12-13` heading, same columns as #199–#216), no file touched
outside `docs/work/2026-12-12-direction-ui/figma/`. `get_interaction_context` is allowed in this batch.

**Budget: 10 calls, #217 to #226, dated 2026-12-13.** If a call fails, log it and go on; don't retry. Stop at #226
whatever happens.

1. `create_session` on file `MAChpyOXAIV6loMbRtzZx4` (#217).
2. Nine `get_interaction_context` reads (#218–#226), one per frame:

   | Frame | Node |
   |---|---|
   | Recovery detail | `133:841` |
   | Sleep detail | `125:761` |
   | Train · Load | `133:956` |
   | Muscle groups | `133:1101` |
   | Select activity | `133:1278` |
   | Effort | `133:1415` |
   | Nutrition score | `134:914` |
   | Nutrition · Quality | `134:1024` |
   | RYFT Age | `134:1165` |

   Save each as `figma/frames/<node with - for :>.interactions.md` in the shape of `figma/frames/116-770.interactions.md`:
   a table (source layer, source node, trigger, action, destination frame name from `figma/frames.md`, destination
   node, and the transition type and direction), then the raw JSON under "## Figma response". `BACK` and `CLOSE`
   actions have no destination node: write the action as returned.
3. Append a summary table to `figma/connections-batch-4.md` under a new heading "Detail pages (batch 8)".

Report: the calls with numbers and times, and the tap table (source → action → destination, transition) for the nine
frames.
