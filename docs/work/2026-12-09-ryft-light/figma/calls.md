# Figma MCP calls

| # | Tool | Node ID | Purpose | Result |
| --- | --- | --- | --- | --- |
| 1 | `create_session` | — (file) | Open the documentation session. | ok |
| 2 | `get_metadata` | — (page index) | Identify the two requested canvases. | ok |
| 3 | `get_metadata` | `97:483` | List top-level redesign frames and dimensions. | ok |
| 4 | `get_metadata` | `96:513` | Inventory components, type specimens, marks and topic boxes. | ok |
| 5 | `use_figma` | — (Ryft collection) | Enumerate variable IDs, types, modes and values, including aliases. | error — approval required and unavailable |
| 6 | `get_variable_defs` | `96:514` | Read applied variables and text styles on the Design System frame. | ok |
| 7 | `get_libraries` | — (file) | Check for a published Ryft library that could supply collection and style metadata. | ok — no Ryft library listed |
| 8 | `get_design_context` | `96:584` | Read line height, letter spacing and text transform on the Type specimens. | ok — 12 styles |
| 9 | `get_variable_defs` | `96:513` | Check the Design System page for additional variables. | error — Figma requested a selected layer |

Total: 9 attempted calls (7 successful, 1 blocked before execution, 1 selection error).

## Component handover

| # | Tool | Node ID | Purpose | Result |
| --- | --- | --- | --- | --- |
| 10 | `create_session` | — (file) | Open component handover session. | ok |
| 11 | `get_design_context` | `96:798` | Capture button reference. | ok |
| 12 | `get_design_context` | `96:800` | Capture chip reference. | ok |
| 13 | `get_design_context` | `96:802` | Capture chip reference. | ok |
| 14 | `get_design_context` | `96:804` | Capture switch reference. | ok |
| 15 | `get_design_context` | `96:807` | Capture switch reference. | ok |
| 16 | `get_design_context` | `96:810` | Capture nav-bar reference. | ok |
| 17 | `get_design_context` | `96:920` | Capture screen-header reference. | ok |
| 18 | `get_design_context` | `96:929` | Capture brand-header reference. | ok |
| 19 | `get_design_context` | `96:679` | Capture logo reference. | ok |
| 20 | `get_design_context` | `105:517` | Capture logo reference. | ok |
| 21 | `get_metadata` | `97:484` | Locate the smallest Today section containing a header and card. | ok |
| 22 | `get_design_context` | `97:523` | Capture section-header-card reference. | ok |
| 23 | `get_screenshot` | `96:513` | Export Design System at maxDimension 2048. | ok |

This handover used 14 new calls (10–23). Five existing `get_design_context` responses for `96:746`, `96:756`, `96:766`, `96:773` and `96:792` were copied from the worktree cache. Call 23 supplied the 1144 × 2048 PNG inline. The hosted URL failed DNS resolution, so the saved file uses the inline bytes from that same call.
