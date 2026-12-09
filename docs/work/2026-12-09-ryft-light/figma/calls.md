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
