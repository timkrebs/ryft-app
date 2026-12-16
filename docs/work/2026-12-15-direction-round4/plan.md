# Direction round 4: 1:1 with Figma — one wearable, connect a service, Consent, About you, Today tiles

Brief: head architect, 2026-12-15 (owner's rule 17:55 "Halte dich bitte 1:1 an das Figma Design", device findings 17:30,
Figma addendum `docs/work/2026-12-12-direction-ui/handover-addendum-2026-12-15.md`). This plan replaces the one an
earlier, stopped session wrote under an older brief.

Worktree `.worktrees/direction-ab`, branch `feat/direction-ab`, at `659f454f` plus the uncommitted fix round 2 (kept as
it is). **Device first: nothing is committed until the owner has tested on his iPhone.** Package S
(`.worktrees/direction-s`) owns Today's status line, the catch-up banner and pull to refresh.

**Rule:** every Direction onboarding screen is its Figma frame, 1:1. Exceptions: (1) a state the law requires (a consent
box starts unticked); (2) a screen Figma doesn't draw, shown only in a rare case, built from the nearest frame's
components (account-switch warning, an error, the sex-and-weight consent sheet).

| # | Ticket | Acceptance | Classes |
|---|---|---|---|
| R3 | Today `116:494`: Recovery and Strain are two equal tiles; the strain target is a range box in the tile like Figma's; Sleep has the frame's size with its chart area; no height change when values arrive | Size test: equal tiles, same height loading vs loaded; Sleep height same with and without stages | 10 |
| R1 | About you `132:850`: Back, title, subtitle, four field cards, estimate card, Continue. No consent card, no "Optional", no privacy link. First tap on Sex or Weight without the named consent opens a sheet (exception 2): two sentences, "Read the privacy policy", Allow, Not now. Allow writes the consent, then opens the picker; Not now writes nothing; never shown again once given | Tests: nothing of `sex`/`weight_kg` before Allow; Not now writes nothing; Allow writes consent before the value | 1, 2, 10 |
| R1b | Consent `132:749`: exactly the frame + footnote "You can withdraw either one in Profile → Privacy and data."; boxes start unticked (exception 1); Agree enabled once health is ticked; the age line goes | Test: Agree disabled until health ticked; footnote copy | 1, 10 |
| R4a | Step 6 `132:898`: single choice, seven `Select row` Navigate rows (`208:2015`, `208:2022`), "I don't have a device" last, tap saves one device via the existing path and continues; flag-off multi-select unchanged | Tests: one tap saves exactly one device and routes per the addendum | 3, 10 |
| R4b | 7a `132:962` new data-card copy; addendum's 24 strings in the Direction catalog and `strings.json` | `make lint` strings complete | 10 |
| R2 | "Set up your tracker" leaves the Direction onboarding; a row goes to 7a only with a direct connection available, else to `132:1088`; flag-off tracker steps unchanged | Routing test | 7, 10 |
| Sweep | Re-read `132:591`, `167:1873`, `167:1947`, `132:653`, `132:795`, `132:1028`, `132:1154`, `132:1212`, `132:1262` (and the ones above); remove what earlier rounds added | Captures vs frames | 10 |
| R4c | Connect a service `209:2022`: `GET /v1/me/connections` gate (`available` + copy in this build; 404 silent), `start`, `ASWebAuthenticationSession`, `ryft://connect/{provider}?status=…`, `confirm`, error codes; Apple Health after a connection | Stubbed-client tests per state and error code; previews Connect 1–6 | 1, 2, 3, 5, 6, 7, 10 |

Order (brief): R3, R1, R1b, R4a + R4b, R2, sweep, R4c. One Codex task per ticket, one writer at a time. Budget ≈ $16;
R4c can be its own round.

Risks: Figma MCP refused for the lead (memory 12-09), so Codex does frame reads and logs them in `figma/calls.md`.
R4c touches `Networking/` (models mirror API.md → Connections exactly, fixture tests).
