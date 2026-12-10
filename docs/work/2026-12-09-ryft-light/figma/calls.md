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

## PR 4a frame reads (2026-12-10)

| # | Tool | Node ID | Purpose | Result |
| --- | --- | --- | --- | --- |
| 24 | `create_session` | — (file) | Open the Today frame read session. | ok |
| 25 | `get_design_context` | `97:1330` | Capture t2 Erholung for SwiftUI. | ok — reference code and 28 text layers |
| 26 | `get_screenshot` | `97:1330` | Export t2 Erholung at maxDimension 2048. | ok — 393 × 878 PNG URL returned. Download failed (curl exit 6, DNS). |
| 27 | `get_design_context` | `97:1514` | Capture t3 Belastung for SwiftUI. | ok — reference code and 26 text layers |
| 28 | `get_screenshot` | `97:1514` | Export t3 Belastung at maxDimension 2048. | ok — 393 × 852 PNG URL returned. Download failed (curl exit 6, DNS). |
| 29 | `get_design_context` | `97:1701` | Capture t4 Warum for SwiftUI. | ok — reference code and 20 text layers |
| 30 | `get_screenshot` | `97:1701` | Export t4 Warum at maxDimension 2048. | ok — 393 × 892 PNG URL returned. Download failed (curl exit 6, DNS). |
| 31 | `create_session` | — (file) | Open the Today frame read session for t5–t7. | ok |
| 32 | `get_design_context` | `97:1957` | Capture t5 Status setzen for SwiftUI. | ok — reference code and 8 text layers |
| 33 | `get_screenshot` | `97:1957` | Export t5 Status setzen at maxDimension 2048. | ok — inline PNG saved and verified, 393 × 852 px |
| 34 | `get_design_context` | `97:2022` | Capture t6 Morgen-Check-in for SwiftUI. | ok — reference code and 18 text layers |
| 35 | `get_screenshot` | `97:2022` | Export t6 Morgen-Check-in at maxDimension 2048. | ok — inline PNG saved and verified, 393 × 852 px |
| 36 | `get_design_context` | `97:2099` | Capture t7 Schnell-Log for SwiftUI. | ok — reference code and 8 text layers |
| 37 | `get_screenshot` | `97:2099` | Export t7 Schnell-Log at maxDimension 2048. | ok — inline PNG saved and verified, 393 × 852 px |
| 38 | `create_session` | — (file) | Read the Today orbit and the remaining Today screenshots. | ok |
| 39 | `get_design_context` | `97:490` | Capture the t1 Orbit for SwiftUI. | ok — reference code, one ring SVG reference and two text layers |
| 40 | `get_screenshot` | `97:490` | Export Orbit at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 353 × 236 px |
| 41 | `get_screenshot` | `97:484` | Export t1 Heute at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 1052 px |
| 42 | `get_screenshot` | `97:1330` | Export t2 Erholung at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 878 px |
| 43 | `get_screenshot` | `97:1514` | Export t3 Belastung at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 852 px |
| 44 | `get_screenshot` | `97:1701` | Export t4 Warum at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 892 px |

## Schlaf (PR 4b)

| # | Tool | Node ID | Purpose | Result |
| --- | --- | --- | --- | --- |
| 45 | `create_session` | — (file) | Open the Schlaf frame read session. | ok |
| 46 | `get_design_context` | `97:2167` | Capture s1 measurements and text layers. | ok — reference context saved |
| 47 | `get_screenshot` | `97:2167` | Export s1 at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 882 px |
| 48 | `get_design_context` | `97:2325` | Capture s2 measurements and text layers. | ok — reference context saved |
| 49 | `get_screenshot` | `97:2325` | Export s2 at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 1103 px |
| 50 | `get_design_context` | `97:2542` | Capture s3 measurements and text layers. | ok — reference context saved |
| 51 | `get_screenshot` | `97:2542` | Export s3 at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 852 px |
| 52 | `get_design_context` | `97:2663` | Capture s4 measurements and text layers. | ok — reference context saved |
| 53 | `get_screenshot` | `97:2663` | Export s4 at maxDimension 2048 with enableBase64Response true. | ok — inline PNG saved and verified, 393 × 852 px |
