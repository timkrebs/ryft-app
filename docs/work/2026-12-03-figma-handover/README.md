# Figma hand-over: the RYFT app prototype (2026-12-03)

The prototype is a Figma file with 61 German screens and their click-through links. This folder is what an agent needs
to bring the app and the prototype together: where each frame is, how its colours and type map to the app's tokens,
where the app already differs, and the one new piece, the muscle map.

- File: [RYFT · App (Prototyp)](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4), page `Prototyp` (dark) and,
  since the light mode program of 2026-12-08, page `Hell · App` (light, the same 61 frames). The variable collection
  `Nocturne` has the modes `Dark` and `Hell`. Ignore the pages `Hell · Glow`, `Hell · Varianten`, `Website` and `_build`.
- **Light mode (2026-12-08):** the program, the token table for both modes and the frame index of both pages are in
  [`../2026-12-08-light-mode/`](../2026-12-08-light-mode/plan.md); the decisions are ADR 0030. Where this folder and
  Figma disagree on the look (tokens, type, sizes, radii, components, layout), Figma wins. Figma still doesn't win over
  the contract (`../plattform/docs/API.md`; sample numbers stay sample data), the contrast floor, the string catalog, or an owner
  decision that departs from a frame on purpose (for example A-4: strain before the muscle figure on `f1`).
- Start with [`brief.md`](brief.md). It gives the order of work and the rules.

| File | What it holds |
| --- | --- |
| [`brief.md`](brief.md) | The brief for the implementing and the reviewing agent. |
| [`tokens.md`](tokens.md) | Figma variables and text styles against `Design/Theme.swift` and `Design/Typography.swift`. |
| [`audit.md`](audit.md) | First pass: each frame against the app's code, and where Figma has to change instead of the app. |
| [`audit-2.md`](audit-2.md) | Round 2 (2026-12-08): every frame against `main`, the build slices per gap, the owner's decisions, the device draft. Per-frame lists in [`r2/compare/`](r2/compare/), contract answers in [`r2/contract.md`](r2/contract.md), captures in [`shots/r2/`](shots/r2/). |
| [`muscle-map/ui.md`](muscle-map/ui.md) | Spec of the muscle map, its mapping to `DayDetail.muscles`, open decisions. |
| [`muscle-map/muscle-map.json`](muscle-map/muscle-map.json) | The figures as path data: female and male, front and back. |

## What the prototype is and is not

- It was built from the Nocturne style and from design conversations, **without reading the app's code**. Parts of it
  are behind the app (first-run steps, the training load's two parts) and parts are ahead (muscle map, photo log).
  `audit.md` lists both.
- Its numbers, names and texts are sample data. "1:1" means layout, hierarchy, spacing, colours, type roles and
  states. It never means the sample numbers, and it never overrides `docs/API.md`, the contrast floor or the string
  catalog.
- It is German only. The app's source language is English with a German translation; the German texts in the frames
  are the German side of the catalog, and the English source has to be written.
- Its type is Inter, because Satoshi is not in the Figma account. The roles in `tokens.md` are what counts.
- A sheet is drawn as its own frame that slides up. In the app it is a sheet.
- The muscle map screens show the male figure; the header's avatar still reads "MA" from the earlier sample person.
- Since 2026-12-03 every frame on the dark page `Prototyp` has the glass look (translucent cards, soft light behind
  the content). The light page `Hell · App` has no glass: solid white cards with two soft shadows and no background
  light (ADR 0030 §5). The muscle screens follow the contract: three states, strength from sets in 7 days. See `tokens.md` → Glass and
  `muscle-map/ui.md` §0.

## Reading the file from an agent

Figma's MCP server gives Claude Code and Codex the frames as structure, variables and screenshots. Add it once per
machine and sign in:

```bash
claude mcp add --transport http figma https://mcp.figma.com/mcp
```

A frame's link from the table below is enough for `get_design_context` and `get_screenshot`. The file key is
`MAChpyOXAIV6loMbRtzZx4`; a node id in a link uses `-` where the API uses `:`.

The page `_build` holds the scripts the frames were generated with (`lib`, `lib3`, `lib7`, `links`). It is not design.

## Frames

Keys are stable: a frame is named `<key> · <title>`. All frames are 393 wide; a taller one scrolls. There is no
`f12`; `f7b` makes the 61. The node IDs below are the dark page's; the light page's are in
[`../2026-12-08-light-mode/frames.md`](../2026-12-08-light-mode/frames.md).

| Key | Title | Area | Size | Node |
| --- | --- | --- | --- | --- |
| `o1` | Start | Onboarding | 393 × 852 | [4:47](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-47) |
| `o2` | Willkommen | Onboarding | 393 × 852 | [4:101](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-101) |
| `o3` | Anmelden | Onboarding | 393 × 852 | [4:137](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-137) |
| `o4` | Ziel | Onboarding | 393 × 852 | [4:206](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-206) |
| `o5` | Über dich | Onboarding | 393 × 852 | [4:266](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-266) |
| `o6` | Apple Health | Onboarding | 393 × 852 | [4:343](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-343) |
| `o7` | Uhr | Onboarding | 393 × 852 | [4:422](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-422) |
| `o8` | Mitteilungen | Onboarding | 393 × 852 | [4:483](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-483) |
| `o9` | Fertig | Onboarding | 393 × 852 | [4:542](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-542) |
| `t1` | Heute | Today | 393 × 1048 | [3:176](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=3-176) |
| `t2` | Erholung | Today | 393 × 878 | [4:571](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-571) |
| `t3` | Belastung | Today | 393 × 852 | [4:753](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-753) |
| `t4` | Warum | Today | 393 × 892 | [4:933](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-933) |
| `t5` | Status setzen | Today | 393 × 852 | [4:1188](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-1188) |
| `t6` | Morgen-Check-in | Today | 393 × 852 | [4:1247](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-1247) |
| `t7` | Schnell-Log | Today | 393 × 852 | [4:1311](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=4-1311) |
| `s1` | Schlaf | Sleep | 393 × 882 | [5:108](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-108) |
| `s2` | Nacht | Sleep | 393 × 1103 | [5:229](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-229) |
| `s3` | Heute Nacht | Sleep | 393 × 852 | [5:444](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-444) |
| `s4` | Schlaf-Verlauf | Sleep | 393 × 852 | [5:562](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-562) |
| `f1` | Fitness | Fitness | 393 × 1702 | [46:482](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-482) |
| `f2` | Training starten | Fitness | 393 × 852 | [5:896](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-896) |
| `f3` | Training läuft | Fitness | 393 × 852 | [5:971](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-971) |
| `f4` | Aktivität | Fitness | 393 × 1010 | [5:1145](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-1145) |
| `f5` | Trainingslast | Fitness | 393 × 852 | [5:1276](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-1276) |
| `f6` | Cardio-Fitness | Fitness | 393 × 852 | [5:1437](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=5-1437) |
| `f7` | Muskelgruppen · Muskelfrische | Fitness | 393 × 1670 | [46:833](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-833) |
| `f7b` | Muskelgruppen · Filter Ermüdet | Fitness | 393 × 1010 | [46:1094](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1094) |
| `f8` | Muskelgruppen · Muskuläre Belastung | Fitness | 393 × 1692 | [46:1278](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1278) |
| `f9` | Brust | Fitness | 393 × 852 | [46:1798](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1798) |
| `f10` | Muskuläre Belastung | Fitness | 393 × 1180 | [14:2038](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=14-2038) |
| `f11` | Muskelgruppen · Muskelfrische (weiblich) | Fitness | 393 × 1670 | [46:1537](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1537) |
| `f13` | Trizeps | Fitness | 393 × 852 | [46:1936](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=46-1936) |
| `n1` | Ernährung | Nutrition | 393 × 852 | [7:168](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-168) |
| `n2` | Mahlzeit loggen | Nutrition | 393 × 852 | [7:275](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-275) |
| `n3` | Einwilligung | Nutrition | 393 × 852 | [7:336](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-336) |
| `n4` | Kamera | Nutrition | 393 × 852 | [7:385](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-385) |
| `n5` | Analyse grob | Nutrition | 393 × 852 | [7:441](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-441) |
| `n6` | Analyse fein | Nutrition | 393 × 852 | [7:601](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-601) |
| `n7` | Ergebnis offen | Nutrition | 393 × 1506 | [7:1085](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1085) |
| `n8` | Bearbeiten | Nutrition | 393 × 852 | [7:1266](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1266) |
| `n9` | Ergebnis geprüft | Nutrition | 393 × 1147 | [7:1340](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1340) |
| `n10` | Gespeichert | Nutrition | 393 × 852 | [7:1504](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1504) |
| `n11` | Nichts erkannt | Nutrition | 393 × 852 | [7:1595](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1595) |
| `n12` | Suchen | Nutrition | 393 × 852 | [7:1637](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1637) |
| `n13` | Lebensmittel | Nutrition | 393 × 905 | [7:1697](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1697) |
| `n14` | Tagesziele | Nutrition | 393 × 852 | [7:1774](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=7-1774) |
| `i1` | Insights | Insights | 393 × 1064 | [8:423](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-423) |
| `i2` | RYFT Age | Insights | 393 × 1999 | [8:568](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-568) |
| `i3` | So wird gerechnet | Insights | 393 × 1375 | [8:918](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-918) |
| `i4` | Trend HRV | Insights | 393 × 871 | [8:975](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-975) |
| `i5` | Wochenrückblick | Insights | 393 × 929 | [8:1128](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1128) |
| `i6` | Gewohnheiten | Insights | 393 × 852 | [8:1209](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1209) |
| `c1` | Coach fragen | Insights | 393 × 852 | [8:1270](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1270) |
| `p1` | Profil | Profile | 393 × 852 | [8:1317](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1317) |
| `p2` | Du | Profile | 393 × 852 | [8:1410](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1410) |
| `p3` | Geräte und Sync | Profile | 393 × 852 | [8:1469](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1469) |
| `p4` | Mitteilungen | Profile | 393 × 852 | [8:1543](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1543) |
| `p5` | Datenschutz und Daten | Profile | 393 × 852 | [8:1597](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1597) |
| `p6` | RYFT Plus | Profile | 393 × 852 | [8:1675](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1675) |
| `p7` | Hilfe und Feedback | Profile | 393 × 852 | [8:1729](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=8-1729) |

Flow starting points: "Erster Start · Onboarding" (`o1`), "App · Heute" (`t1`), "Foto-Log" (`n1`).

## Components in the file

`Button/Primär`, `Button/Sekundär`, `Chip/Standard`, `Chip/Ausgewählt`, `Schalter/An`, `Schalter/Aus`,
`Tabs/Heute|Schlaf|Fitness|Ernährung|Insights`, `Kopf/Tab`, `Kopf/Marke`, `Zeile/Lebensmittel`, all on the frame
`Komponenten` (`3:30`, page `Prototyp`; the light page has no such frame). Their app counterparts are in `tokens.md`;
their specs in both modes are in [`../2026-12-08-light-mode/komponenten.md`](../2026-12-08-light-mode/komponenten.md).
