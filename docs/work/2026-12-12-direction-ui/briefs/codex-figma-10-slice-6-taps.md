# Codex · Figma batch 10 · the taps of slice 6's onboarding frames, 2026-12-13

The rules of `codex-figma-common.md` apply: read only, one call in flight, at most 8 a minute, every call logged in
`figma/calls.md` as it returns (under the existing `## 2026-12-13` rows, same columns as #227–#246), no file touched
outside `docs/work/2026-12-12-direction-ui/figma/`. `get_interaction_context` is allowed in this batch. No git writes,
no attribution lines, scratch only in `build/scratch/`.

**Budget: 13 calls, #247 to #259, dated 2026-12-13.** If a call fails, log it and go on; don't retry. Stop at #259
whatever happens.

1. `create_session` on file `MAChpyOXAIV6loMbRtzZx4` (#247).
2. Twelve `get_interaction_context` reads (#248–#259), one per frame, in this order:

   | Frame | Node |
   |---|---|
   | 1 · Welcome | `132:591` |
   | 2 · Account | `132:653` |
   | 3 · Consent | `132:749` |
   | 4 · Goal | `132:795` |
   | 5 · About you | `132:850` |
   | 6 · What do you wear | `132:898` |
   | 7a · Direct connection | `132:962` |
   | 7b · No device | `132:1028` |
   | 8 · Apple Health | `132:1088` |
   | 9 · Connected | `132:1154` |
   | 10 · Notifications | `132:1212` |
   | 11 · All set | `132:1262` |

   Save each as `figma/frames/<node with - for :>.interactions.md` in the shape of `figma/frames/134-1268.interactions.md`:
   a table (source layer, source node, trigger, action, destination frame name from `figma/frames.md`, destination
   node, transition type and direction), then the raw JSON under "## Figma response". `BACK` and `CLOSE` actions have
   no destination node: write the action as returned. A frame with no interactions gets a file that says so, with the
   raw response.
3. Append a summary table to `figma/connections-batch-4.md` under a new heading "Onboarding (batch 10)", in the columns
   of "Profile and its pages (batch 9)".

Report (under 300 words): the calls with numbers and times, and the tap table (frame → source → action → destination,
transition) for the twelve frames.
