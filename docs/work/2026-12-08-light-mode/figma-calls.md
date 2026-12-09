# Figma calls

1. `create_session` · File `MAChpyOXAIV6loMbRtzZx4` · Open a read-only session for the light-mode export.
2. `use_figma` · File inventory and pages `Prototyp`, `Hell · App` · Read Nocturne variables, local styles, page inventory, and top-level mode settings. Blocked by the workspace approval policy before execution.
3. `get_metadata` · File `MAChpyOXAIV6loMbRtzZx4` · Read page IDs and names via the read-only metadata endpoint.
4. `get_metadata` · `0:1` (Prototyp) · Read dark page structure and locate the Komponenten frame.
5. `get_metadata` · `86:483` (Hell · App) · Read light page structure and locate any Komponenten counterpart.
6. `get_design_context` · `3:30` (Prototyp / Komponenten) · Read the dark component board’s visual and layer specifications.
7. `get_screenshot` · `3:30` (Prototyp / Komponenten) · Render the requested dark reference PNG at up to 2400 pixels. Saved the inline PNG after curl could not resolve the asset host.
8. `get_variable_defs` · `0:1` (Prototyp) · Recover the definitions and resolved values exposed on the dark page. The endpoint requires a selected layer and rejected the page.
9. `get_variable_defs` · `86:483` (Hell · App) · Recover the definitions and resolved values exposed on the light page. The endpoint requires a selected layer and rejected the page.
10. `get_design_context` · `92:483` (Hell · App / t1 · Heute) · Read a light screen containing the tab bar, colour tiles, cards, and header buttons.
11. `get_variable_defs` · `92:483` (Hell · App / t1 · Heute) · Try a concrete light frame after the endpoint rejected page nodes. Returned the variables and styles used by the frame.
12. `get_design_context` · `92:1100` (Hell · App / o8 · Mitteilungen) · Read the light switch variants, primary button, and a second card example.

**Total Figma calls: 12 / 12**

## Second batch

13. `create_session` · File `MAChpyOXAIV6loMbRtzZx4` · Open a session for the frame reads. The first batch's session ID was unavailable in the worktree.
14. `get_variable_defs` · `3:30` (Prototyp / Komponenten) · Read the Dark component board's variable and style definitions.
15. `get_variable_defs` · `3:176` (Prototyp / t1 · Heute) · Read Dark text and metric variables and text styles.
16. `get_variable_defs` · `46:833` (Prototyp / f7 · Muskelgruppen · Muskelfrische) · Read the Dark muscle variables and text styles.
17. `get_variable_defs` · `92:6944` (Hell · App / f7 · Muskelgruppen · Muskelfrische) · Read the Hell muscle variables and text styles.
18. `get_variable_defs` · `4:1188` (Prototyp / t5 · Status setzen) · Read Dark sheet variables and text styles.
19. `get_variable_defs` · `92:1846` (Hell · App / t5 · Status setzen) · Read Hell sheet variables and text styles.
20. `get_variable_defs` · `8:568` (Prototyp / i2 · RYFT Age) · Check for `Nocturne/numberLarge` and the remaining Dark values. The response supplied further sources for previously observed definitions.

**Second batch: 8 / 8. Total Figma calls: 20 / 20.**
