# Codex · Figma batch 1 · discovery (5 calls)

Read `docs/work/2026-12-12-direction-ui/briefs/codex-figma-common.md` first and follow it.
Then read `docs/work/2026-12-12-direction-ui/handover.md` §1, §2, §4 and §5.

Calls, in this order:
1. `create_session` (file `MAChpyOXAIV6loMbRtzZx4`, description: read-only reads of the RYFT Direction page and its
   components for a SwiftUI rebuild).
2. `get_metadata` without `nodeId`: the page list. Save as `figma/discovery/pages.md`.
3. `get_metadata` on the page **"RYFT · Direction · Components"** (its page id from call 2). Save the raw XML as
   `figma/discovery/components-page.xml`.
4. `get_metadata` on node `148:1648` (the German example section). Save the raw XML as
   `figma/discovery/german-section.xml`.
5. `get_variable_defs` on the page "RYFT · Direction · Components" (page id). If a page id is refused, use the node of
   the first top-level frame or section on that page instead. Save as `figma/discovery/variables.md`.

Then, from the saved files only (no more calls), write:

- `figma/discovery/components.md`: a table of every component and component set on the Components page:
  name, node id, type (COMPONENT / COMPONENT_SET), variant count, width × height, and its parent frame/section on the
  page. Count them and compare with the 56 of handover §4.
- `figma/discovery/component-groups.md`: a proposal of **at most 20 read groups**. A group is one node (a frame or
  section on the Components page, or a component set) whose single `get_design_context` + `get_screenshot` covers
  several related components (e.g. all buttons; all instruments). Each group: slug, node id, the components it
  covers, its size. Every component must be in exactly one group. Prefer existing frames/sections on the page.
- `figma/discovery/german.md`: the nine German frames — the seven in `148:1648` (name, node id, size) plus
  `157:2137` and `157:2265` from handover §5 — and which English frame each one mirrors.
- `figma/discovery/variables-summary.md`: the colours, text styles (font, size, weight, tracking, line height) and
  effect styles (every shadow and blur value) found in call 5, side by side with handover §1/§2, marking each
  difference.
