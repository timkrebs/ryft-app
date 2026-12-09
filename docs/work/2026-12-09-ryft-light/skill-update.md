# Pending: the conventions skill and three agent definitions

The session that wrote PR 1 could not edit files under `.claude/` (the harness guards it as a sensitive path). Until
someone with that permission applies these, `CLAUDE.md` wins where they differ (the skill says so itself). Four
files:

1. `.claude/agents/ui-designer.md`, lines 12–13 and 19: replace "Nocturne's near-black `background` and `surface`,
   ink text, Satoshi, thin rules, tabular numbers; teal is recovery only and Volt (`signal`) the one marked thing (ADR
   0016, L27)" with "the Ryft light system (ADR 0031): paper and panel grounds, ink text, Inter and IBM Plex Mono, 1 pt
   lines, radius 0, five topic colours with primary and tint, tabular numbers", and in the reading list replace
   `design/brand-board.png` with `docs/work/2026-12-09-ryft-light/` (tokens, type, frames).
   Lines 24–28: deliverables are light only, with `app.design_ryft` on (no dark and light pair).
2. `.claude/agents/ui-validator.md`, lines 18–24: capture with the flags on (`-RyftFlags app.design_ryft,app.structure_v2`, or
   `scripts/screenshots.sh` in its flag-on mode from PR 2), light only, at default and AX3; compare with "the
   screen's Figma frame (`docs/work/2026-12-09-ryft-light/figma/frames.md`, `figma/frames/<key>.*`), ADR 0031 and
   `tokens.md`" instead of `design/brand-board.png`; take spacing from the frame's design context instead of the old
   18 pt card spacing.
3. `.claude/agents/ios-developer.md`, line 19: replace "Liquid Glass where available" with "flat, square chrome (ADR
   0031: no glass, blur, material or gradient)"; line 26: previews are light only, with `app.design_ryft` on.
4. `.claude/skills/ryft-app-conventions/SKILL.md`: replace rule 8 with:

```markdown
8. **Design — the Ryft light system (ADR 0031, superseding ADR 0016, 0029 and 0030):** colours, type and spacing
   only from `Design/Theme.swift` / `Typography.swift` / `ChartStyle`, with values from Figma's "Ryft" collection and
   "Ryft/*" text styles (`docs/work/2026-12-09-ryft-light/tokens.md`, `type.md`), never eyeballed.
   - **Light only**, forced; no dark variant, no appearance switch; camera screens have light chrome too.
   - **Radius 0** on every card, button, chip, input and container. **No shadow, blur, material, glass or gradient.**
     1 pt lines, flat fills and overlap carry hierarchy. **4 pt grid.**
   - **Topic colours**, each a primary and a tint: Recovery green, Sleep blue, Strain orange, Workouts violet,
     Nutrition pink; muscle recovered/recovering/fatigued = Recovery/Workouts/Strain. Volt and the old metric colours
     are gone. Text on tints is ink (forest on Recovery), text on primaries is ink, a primary is never text, and no
     chart relies on colour alone (labels, values, VoiceOver on every series). Nutrition is a journal, never a score.
   - **Inter** (headings, body) and **IBM Plex Mono** (labels, units, timestamps, tags). **Units are never
     upper-cased**: a unit never takes the caps styles.
   - **The pixel R** (rows `1110 0001 0110 1010 1001`, ADR 0031 §5) with the lowercase wordmark "ryft"; no animation.
   - Behind `app.design_ryft` (default off) until every screen is done.
   Contrast ≥ 4.5:1 for text; Dynamic Type to AX3; VoiceOver labels on gauges and charts; reduced motion respected;
   hit areas ≥ 44 pt (icon buttons 44 pt; chips and text links get a 44 pt hit area). Every view has light
   `#Preview`s with mock data and the flag on.
```
