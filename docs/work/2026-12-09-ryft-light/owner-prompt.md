# The owner's instruction (2026-12-09, verbatim)

The program's source of truth. Every brief of the program repeats it.

---

STOP the current transformation first, then implement the new Ryft light design system from Figma across the whole app. Work autonomously to the end. Do not ask me questions: where something is open, decide, record the decision in the PR description and docs/STATUS.md, and continue.

STEP 0 · STOP THE OLD PLAN
The plan from 2026-12-08 (Nocturne glass in dark, a light mode, docs/work/2026-12-08-light-mode/) is cancelled.
- Start no further PR under it.
- List its open PRs and branches. Close each open PR with the comment "Superseded by the Ryft light system (2026-12-09)". Keep the branches.
- Leave what is already merged in place; it gets restyled by this plan. Revert only if it blocks the build. List merged and closed PRs in docs/STATUS.md.

SOURCE OF TRUTH
Figma file MAChpyOXAIV6loMbRtzZx4 (https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4), via the Figma MCP server.
- Page "Design System": variable collection "Ryft" (one mode, Light), text styles "Ryft/*", the pixel R and wordmark, topic boxes, and the components "Ryft/*".
- Page "Ryft Redesign (Light)": 61 frames named "<key> · <title>" (o1–o9, t1–t7, s1–s4, f1–f13, n1–n14, i1–i6, c1, p1–p7).
- Ignore every other page ("Prototyp" is the old dark design; "Hell · …" are discarded studies).
- Brand reference: the new website at http://localhost:4397/ (source under ../plattform/web, read only). Use it for tone, the R mark and the isometric boxes, not for app layout.
- Read all values from the Figma variables and text styles, never eyeball them. Figma allows about 200 tool calls a day and 10 a minute: read variables and styles once, then one design-context call and one screenshot per frame, and save what you read under docs/work/2026-12-09-ryft-light/ so nothing is fetched twice.

DECISIONS ALREADY MADE (do not reopen)
1. The app is light only. Write a new ADR that supersedes ADR 0016 and anything written under the cancelled plan; update CLAUDE.md and the conventions skill. Force the light scheme; there is no dark variant and no appearance switch.
2. Square and flat: corner radius 0 on every card, button, input and container; no shadows, blurs, glass or gradients. Hierarchy comes from 1 pt lines, flat fills and overlap. 4 pt spacing grid.
3. Volt and the old metric colours are gone. Topics: Recovery green, Sleep blue, Strain orange, Workouts violet, Nutrition pink, each with a primary and a tint. Muscle states: recovered = Recovery, recovering = Workouts, fatigued = Strain.
4. Two type families: Inter for headings and body, IBM Plex Mono for labels, units, timestamps and tags. Bundle both under Resources/Fonts with their licences. Unit labels (ms, bpm, kcal, min) are never upper-cased.
5. Logo: the pixel R on a 4 × 5 grid (cells 0,0 1,0 2,0 / 3,1 / 1,2 2,2 / 0,3 2,3 / 0,4 3,4) with the lowercase wordmark "ryft". Take the vector from the website source. No animation in the app.
6. Nutrition is a journal, not a score: keep the "Nutrition · Journal" pill and never present it as a fifth score.
7. Camera screens use light chrome too.

WHAT CHANGES STRUCTURALLY
- Nav bar: docked, full width, square, 1 pt top line; the active tab is filled ink with paper content.
- Cards: paper with a 1 pt line on the ground; panel fill without a line when nested. Score tiles and highlight cards use the topic tint with a 1 pt line; text on them is ink, on the Recovery tint it is forest.
- Controls: square buttons, chips, switches, checkmarks and status marks. Icon buttons stay 44 pt; chips and text links keep their size but get a hit area of at least 44 pt.
- Macro rows are a three-line table (label left, value right).

HARD RULES (unchanged)
Everything in CLAUDE.md and the ryft-app-conventions skill applies. In particular: never commit to main, never force-push, never edit project.pbxproj or entitlements, never write in ../plattform, the phone computes no scores, every string in English and German, colours and type only through Design/Theme.swift and Typography.swift. Figma numbers are sample data: show what the API serves; where a figure is not served, keep the honest state and add the request to docs/API_REQUESTS.md. Never add "Generated with Claude Code", Co-Authored-By or session lines to commits or PRs.

SHIPPING
main must stay releasable, so the new look sits behind one flag until every screen is done. Check how flags arrive from GET /v1/config: if you can read a new key without changing the contract, use "app.design_ryft" with default off; otherwise use a DEBUG-only toggle and file the request in docs/API_REQUESTS.md. Do not flip the default yourself; list "ready to switch on" in docs/STATUS.md at the end.

ORDER (one PR each, title "area: what changed")
1. docs: Step 0 results, the ADR, the token and type tables.
2. design: Theme, Typography, fonts, the flag.
3. design: shared components (card, score tile, buttons, chips, switch, headers, nav bar, logo).
4. One PR per tab: Heute, Schlaf, Fitness, Ernährung, Insights; then Profil, onboarding and sheets.
5. The muscle map in the new colours.

PER PR
- Build with zero warnings, run the Unit and UISmoke plans, make lint.
- Previews for every touched view, with the flag on.
- Capture each changed screen in the simulator and compare with its Figma frame: spacing, sizes, type, colours, lines. Fix every difference you can measure.
- Check Dynamic Type up to AX3, VoiceOver labels, and text contrast of 4.5:1 or better. The topic primaries are pale on white, so no chart may rely on colour alone: keep labels, values and VoiceOver text on every series.
- Codex review: run `codex review` against the base branch (see `codex review --help`) with these instructions: "Review as a senior iOS reviewer. Compare the diff with CLAUDE.md, the ADRs and docs/work/2026-12-09-ryft-light/. Report only concrete defects with file and line: wrong token, hard-coded colour or font, any corner radius, shadow, blur or gradient, leftover dark-mode value, hit area under 44 pt, missing German or English string, contract violation, accessibility regression." Fix every confirmed finding and rerun until it reports none. Put the final Codex output into the PR description.
- Open the PR with gh, wait for the required checks, fix until green. For this session you may run `gh pr merge --auto --squash`. Then start the next PR from fresh main.
- Add a CHANGELOG line and update docs/STATUS.md.

WHEN YOU ARE BLOCKED
Do not stop and do not ask. If a step needs me in Xcode (a capability, a target setting, a font registration you cannot do from files), write the exact steps into docs/STATUS.md under "blocked on user", skip it and continue with the next independent PR. If CI fails for reasons outside the code three times in a row, note it and continue the same way.

DONE WHEN
All 61 frames are implemented behind the flag or listed in docs/STATUS.md with the reason they are not. End with a summary: old PRs closed, PRs merged, PRs open, what was only verified in the simulator, what is blocked on me.
