# Slice 4 · rules for every Codex task (read first)

Read `briefs/slice-3-common.md` and, through it, `briefs/slice-2-common.md` in full: their Read list, Hard rules,
Traps, Review classes, Gate and Report apply unchanged to slice 4. Slice 3 built the shell and the four tabs
(`Ryft/Direction/Screens/**`, `Ryft/Direction/Mock/**`); build on them, don't fork them.

## The nine detail frames (all read; `figma/frames/<node>.tsx`, `.md`, `.png`, `.interactions.md`)

| Screen | Node | German | How it opens (read in batch 8 and batch 7) |
|---|---|---|---|
| Recovery detail | `133:841` | `148:2495` | **push** from Today's Morning briefing and Recovery card |
| Sleep detail | `125:761` | `148:2353` | **push** from Today's Sleep card and Health's Sleep tile |
| Train · Load | `133:956` | — | **push** from Train's Strain performance card. Its left circle button ("Calendar") goes back to Train |
| RYFT Age | `134:1165` | — | **push** from Health's Trends card |
| Nutrition score | `134:914` | — | **push** from Fuel's Daily balance card |
| Nutrition · Quality | `134:1024` | — | **push** from Nutrition score's score card (layer "Nutrition score") |
| Muscle groups | `133:1101` | — | **full-screen cover** from Train · Load's Muscular dial card and Muscle freshness card; Close dismisses |
| Select activity | `133:1278` | — | **full-screen cover** from Quick Add's Start workout and Add activity (dismiss the sheet first, then present); Close dismisses; the Most frequent rows push Effort inside the cover |
| Effort | `133:1415` | — | **full-screen cover** from Train's Today activity card; inside Select activity it is pushed. Close, Save and Skip end on the Train tab (dismiss the cover, select Train) |

Decision D-L37 (lead): Figma's `SLIDE_IN` is a push in a `NavigationStack` per tab, so the system back swipe works and
the Back circle button pops. Figma's `MOVE_IN TOP` on a full-height frame with a Close button is a
`.fullScreenCover`, which is what the frame draws (no sheet chrome); its content ends in `.directionPresented()`.

- The pushed pages show the tab bar as their frames draw it. A tab tap on a detail page selects that tab; a tap on the
  current tab pops it to its root (Figma: "Hit Today" → Today). Quick Add opens over them as over the tabs.
- Every tap above is wired. Every other control on these nine pages is **inert** (look and 44 pt hit area, no action)
  and listed in your report with screen and control.
- Use a value-based `NavigationStack(path:)` with `navigationDestination(for:)` (trap 11: never
  `navigationDestination(isPresented:)` inside it). Hide the system navigation bar; the frames draw their own header
  with slice 2's `DirectionCircleButton`. Keep the back swipe working with the bar hidden (test it in the hosted test
  by checking the interactive pop gesture recognizer is enabled, or by an equivalent check you can justify).

## Values

- Every number, label, series and date on a page is a fixture in `Ryft/Direction/Mock/` taken from its frame (typed
  values, the frozen day of the frame, no `Date()`). Doubles through `served(digits:)` / `servedPrecision(_:)`,
  integers through `formatted()`.
- Deltas and states follow D-L6 (Carbon text with a 6 pt state dot), as slice 3 did.
- Strings: the `Direction` table. Missing keys go into `scripts/direction-strings-extra.json` with English and German
  (D-L29), regenerate with `python3 scripts/direction-strings.py`. German must fit: check the two German frames.

## Captures

Extend `RyftTests/Direction/DirectionScreenshotTests.swift` (and the compare script's screen → node map) with each
page at 393 × 852, 3x, Inter, English, named `<screen>-en-default.png`: `recovery-detail`, `sleep-detail`, `train-load`,
`muscle-groups`, `select-activity`, `effort`, `nutrition-score`, `nutrition-quality`, `ryft-age`. Also German
(`-de-default`) for all nine; `recovery-detail` and `sleep-detail` pair with `148-2495.png` and `148-2353.png`, the
other seven German captures are checked for fit only. Each capture shows its page as its frame does (pushed pages on
their tab with the tab bar; covers full-screen), from the `device` scenario, with the frame's scroll position (top).
No AX3 captures for detail pages.

## Gate

As slice 3 (`make style`, `make lint`, the strict build for testing of the Unit plan, the strict Debug device build).
Fix until all four pass. You can't run the simulator; list every new or changed test identifier.
