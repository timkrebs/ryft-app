# Codex · Figma batch 7 · the 12 remaining component screenshots and the tab taps (slice 3), 2026-12-13

The rules of `codex-figma-common.md` apply: read only, one call in flight, at most 8 a minute, every call logged in
`figma/calls.md` as it returns, no other file touched outside `docs/work/2026-12-12-direction-ui/figma/`.

**Only after midnight.** Check `date` first. If it is still 2026-12-12 local time, make no call and report that.

**Budget: 18 calls, #199 to #216, all dated 2026-12-13 in `calls.md`.** If a call fails, log it and go on; don't retry.
Stop at #216 whatever happens. Add a heading line `## 2026-12-13` to `calls.md` before #199.

1. `create_session` on file `MAChpyOXAIV6loMbRtzZx4` (#199).
2. Twelve screenshots (#200–#211): `get_screenshot`, `maxDimension` 4096, `enableBase64Response: true`. Write the
   inline PNG to `figma/components/<slug>.png`, check that it's a PNG, and log its pixel size (`ok · W × H`).

   | Slug | Node |
   |---|---|
   | list-row-two-lines | `131:829` |
   | stage-row | `131:851` |
   | macro-row | `131:858` |
   | notification | `131:863` |
   | ruler | `131:871` |
   | trend | `131:887` |
   | bars | `131:891` |
   | week-day | `131:904` |
   | sheet-header | `131:910` |
   | empty-state | `144:3515` |
   | announcement-card | `157:1769` |
   | feature-row | `157:1780` |

3. Five `get_interaction_context` reads (#212–#216) on Today `116:494`, Train `116:770`, Fuel `116:1024`, Health
   `116:1295` and Quick Add `125:483`. Save each as `figma/frames/<node>.interactions.md`: for every interaction the
   trigger, the source layer (name and node), the action and the destination node with its frame name from
   `figma/frames.md`. Add a summary table to `figma/connections-batch-4.md` under a new heading "Tabs and Quick Add
   (batch 7)".

Report: the calls with numbers and times, each PNG with its pixel size and the border Figma added (compare with the
node size in `figma/components.md`), and the tap table (source → destination) for the five frames.
