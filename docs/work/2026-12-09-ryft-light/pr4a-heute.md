# PR 4a · `design: Heute in the Ryft light system` (2026-12-09, night)

Base: `origin/feat/ryft-light-components` (PR #226, `d477b8d5`). Branch `feat/ryft-light-heute`; the PR targets
`feat/ryft-light-components` and GitHub retargets it when #226 merges. Implemented by the lead and his subagents
(Codex locked until 2026-12-10 08:57, head-architect decision for this night).

## Figma: blocked tonight

Every route to the Figma MCP was refused on 2026-12-09 ~23:00:

| Route | Result |
| --- | --- |
| ios-lead `create_session`, `get_design_context` (97:484) | "requested permissions … you haven't granted it yet" (headless, nobody can grant) |
| a subagent's `create_session` | the same refusal |
| Codex (`codex-companion task`) | "You've hit your usage limit … try again at Dec 10th, 2026 8:57 AM" |

So no frame was read tonight (0 of about 200 Figma calls used). What is on file from PR 3:

- **t1** (`97:484`): the full layer tree with every frame's position and size, and the complete design context of the
  brief card `97:523` (`figma/components/section-header-card.md`).
- The Design System components and their screenshot (`figma/components/`).
- **t2–t7:** nothing beyond name, node ID and size (`figma/frames.md`).

**Decision:** build what does not depend on a frame's pixels tonight, without eyeballing:
1. t1's structure and the brief card from the saved reads (values cited with node IDs);
2. the flag-on light conversion of everything on Today and everything Today presents, by the retired-token table
   (`tokens.md` → Retired tokens) and the PR 3 components, which is a lookup, not a judgment;
3. the orbit (hero) recoloured by ADR 0031 §3's rules only; its frame look (`97:490`–`97:504`) is unread and is the
   first thing the morning read checks.

Then, after 08:57: Codex reads t1–t7 (one `get_design_context` and one `get_screenshot` each, saved under
`figma/frames/`), the lead compares the captures with them and fixes what differs, **before** the push. The device
round tonight checks the light conversion; the frame match is a second, short device round if it moves anything.

## Frame → code (provisional until t2–t7 are read)

| Key | Frame | Code | Evidence |
| --- | --- | --- | --- |
| t1 | Heute | `TodayView` and what it shows | layer tree `97:484` |
| t2 | Erholung | `RecoveryScoreGuide` (recovery section), opened by a tile's explain | name and size only |
| t3 | Belastung | `RecoveryScoreGuide` (strain section) | name and size only |
| t4 | Warum | `CoachWhySheet` | t1's card has the "Warum" link (`97:526`) |
| t5 | Status setzen | `AthleteStatusSheet` | t1 ends with the "Status setzen" row (`97:640`) |
| t6 | Morgen-Check-in | `CheckinSheet` (logic unchanged; the due-day fix #227 is not on this base) | name |
| t7 | Schnell-Log | `TodayQuickLogSheet` | name |

## t1 from the saved layer tree (`97:484`, 393 × 1052)

Content column `97:487` at x 20 (= `Theme.Ryft.screenPadding`), 353 wide:

| Node | Element | Size / gap |
| --- | --- | --- |
| 97:488 | `Ryft/Kopf/Marke` (brand header, PR 3) | 44 high |
| 97:489 | gap | 14 |
| 97:490 | Orbit, gauge 236 × 236 centred; centre 97:502: value "72" (97:503, `hero48`), label "Bereitschaft" (97:504, 13 high → `utilityCaps`) 2 pt below | 236 |
| 97:505 | gap | 16 |
| 97:506 | tiles: three 112 × 92 score tiles, gaps 8.5 (353 − 3 × 112 over 2); label at 13/13 (12 + 1 pt line), value row at y 55, value–unit gap 3 | 92 |
| 97:522 | gap | 16 |
| 97:523 | brief card (complete design context on file) | 450 |
| 97:639 | gap | 4 |
| 97:640 | "Status setzen" row, text at x 48 | 44 |
| 97:642 | nav bar `Ryft/Tabs/Heute` (PR 3) | 64 |

The values in Figma (72, 84, 8,4, 11,2–15,2, 2.900 kcal, 112 g, 22:30–23:00) are samples; the screen shows what the API
serves, and the existing honest states (pending, calibrating, missing) stay.

## Acceptance criteria

1. Flag **off**: Today and every sheet it presents render exactly as on the base (no change to the existing bodies).
2. Flag **on**: Today and the sheets t4–t7 are light: `paper` ground, `ink`/`muted` text, 1 pt `line` edges, `panel`
   for nested surfaces, radius 0, no shadow, blur, material, glass or gradient, no Volt, no Nocturne colour; text
   contrast ≥ 4.5:1 (only pairs from the contrast table).
3. Flag on, t1 order and gaps from the table above; the brief card per `97:523`.
4. Score tiles use the topic tints with a 1 pt line, text `ink` (`forest` on Recovery); no colour alone carries a
   value (labels, values and VoiceOver text stay).
5. Icon buttons 44 pt; chips and text links ≥ 44 pt hit area.
6. AX3 and the smallest iPhone (iPhone SE 3rd gen., 375 × 667): nothing clipped or overlapping on Today with the flag
   on (hosted tests).
7. Gate: `make lint`, `make style`, strict-warnings build for testing, `PresentedRootTests`, `ReduceMotionScanTests`,
   every touched test class and the new tests.

## Result (2026-12-10, before the frame read)

- Built by three writers in two worktrees (the first two were cut off when the night session ended; their work was
  committed as WIP, the sheets' flag-off parity was re-proven line by line, and two spots were restored as untouched
  `existingBody`: `SubpageScaffold`'s modifier order and `SleepDial`'s `ViewThatFits`).
- No new API request: every figure t1's sample shows (score values, strain target, energy and macros, bedtime, the
  "measured" marks) is already served (`today.recommendation`, the day's scores).
- No new strings.

## Decisions

- **Figma unreachable → saved reads only.** t1's layer tree and the brief card's design context are binding; nothing
  else is eyeballed; t2–t7 are converted by the token table and the PR 3 components.
- **Gaps:** `TodayRyftLayout` (14 header → content, 16 between blocks and cards, 4 line gap), each from t1's spacer
  frames; the cards below the brief (not in t1) take t1's 16.
- **Orbit:** a rule-based recolour (tracks `line`, readiness ticks and marker `ink`, arcs in the topic primaries, flat
  16 % halos, centre value in Hero 48 `ink`); its frame look is the first item of the morning read.
- **Readiness label under the orbit, not in its centre:** t1 puts "Bereitschaft" under the value (97:504), but the served
  label carries the band ("Readiness · High"), which wraps in the centre slot and squeezed "84" to "8" in the capture.
  It stays in the row under the gauge (Utility Caps `muted`), with the change and the ⓘ; recheck with t1's read.
- **Tile series on the tints** (sparkline, sleep dots, strain ruler) are `ink`: a primary on its own tint is under 3:1.
- **Coach marks:** flat `ink` scrim at 40 % (a fill, not a blur), square cut-out, paper bubble with a 1 pt line.
- **Captures stay local** (about 15 MB); the PR body carries the comparison set.
