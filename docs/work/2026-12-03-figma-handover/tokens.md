# Tokens: Figma against the app

**Updated 2026-12-08 for the light mode program.** The source of truth is now Figma's `Nocturne` collection, with
two modes, `Dark` and `Hell` (the owner's instruction of 2026-12-08, [ADR 0030](../../adr/0030-light-mode-follows-the-system.md)).
Where the app and Figma differ, **the app moves**. The full table for both modes, with measured contrast, is
[`../2026-12-08-light-mode/tokens.md`](../2026-12-08-light-mode/tokens.md). The raw reads are in
[`../2026-12-08-light-mode/variables.md`](../2026-12-08-light-mode/variables.md). This file keeps the mapping and
records what changed since 2026-12-03, when the app's tokens were the source of truth.

## Colours

Figma collection `Nocturne`, modes `Dark` and `Hell`. "App today" is `Theme.swift` on `main`; PR 2 moves it to Figma.

| Figma variable | Dark | Hell | App token | App today | Change |
| --- | --- | --- | --- | --- | --- |
| `bg/background` | `#0A0C0B` | `#F2F1EC` | `Theme.background` | `#0A0C0B` | Hell value added |
| `bg/surface` | `#121514` (2026-12-03 read) | `#FFFFFF` (the light card's fill; the variable wasn't returned on 2026-12-08) | `Theme.surface` | `#121514` | Hell value added |
| `bg/raised` | `#1C201F` | `#E7E6E0` (the light off-switch's track; the variable wasn't returned) | `Theme.surfaceRaised` | `#2F312F` | the app moves to `#1C201F` (was "Figma moves" on 2026-12-03) |
| `bg/dim` | `#050606` | `#B9B8B2` | none | — | Figma only: the screen behind a sheet in a frame. The app keeps the system's sheet dimming. |
| `text/primary` | `#F2F1EC` | `#0A0C0B` | `Theme.textPrimary` | `#F2F1EC` | Hell value added |
| `text/secondary` | `#F2F1EC` 66 % | `#0A0C0B` 66 % | `Theme.textSecondary` | `#F2F1EC` 62 % | the app moves to 66 % (was "Figma moves") |
| `text/tertiary` | `#F2F1EC` 54 % | `#0A0C0B` 62 % | `Theme.textTertiary` | `#F2F1EC` 48 % | the app moves to 54 % (was "Figma moves") |
| `text/inverse` | `#0A0C0B` | `#F2F1EC` | new `Theme.textInverse` | none: ink fills use `Theme.background` for their label (the primary pill, the selected segment); `Theme.onSignal` (`#0A0C0B`) is for glyphs on volt | decided: a new token, because it swaps and `onSignal` (on volt) doesn't. The ink-fill labels move from `background` to `textInverse` |
| `line/separator` | `#F2F1EC` `0x14` (≈ 7.8 %) | `#0A0C0B` `0x1A` (≈ 10 %) | `Theme.separator` | `#F2F1EC` 0.080 | Hell value added; Dark moves to the exact byte `0x14` |
| `line/ring` | `#F2F1EC` 18 % | `#0A0C0B` 16 % | new `Theme.ring` | none | decided: a new token for outlines in dark. In light, outlined controls are filled instead (ADR 0030 §5). |
| `signal/volt` | `#D8FF4F` | `#D8FF4F` | `Theme.signal` | `#D8FF4F` | same in both modes. Never text. In light, a volt shape gets a 1 pt ink outline. |
| `metric/recovery` | `#63D2B4` | `#63D2B4` | `Theme.recovery` | `#63D2B4` | same in both modes |
| `metric/sleep` | `#9B8AF0` | `#9B8AF0` | `Theme.metricSleep` | `#9B8AF0` | same in both modes |
| `metric/strain` | `#5E8BEA` | `#5E8BEA` | `Theme.metricStrain` | `#5E8BEA` | same in both modes |
| none | — | — | `Theme.onSignal` | `#0A0C0B` | stays `#0A0C0B` in both modes |
| none | — | — | `Theme.accentSecondary` | `#6EA89A` | missing in Figma; keeps its value in both modes (owner decision 4) |
| none | — | — | `Theme.warning` | `#E3C25B` | missing in Figma; keeps its value in both modes (owner decision 4) |
| none | — | — | `Theme.alert` | `#E36B5B` | missing in Figma; keeps its value in both modes (owner decision 4) |

### Muscle map colours (in Figma; no new app token)

| Figma variable | Value (Dark and Hell) | State |
| --- | --- | --- |
| `muscle/fresh` | `#63D2B4` (= `recovery`) | `fresh` |
| `muscle/recovering` | `#9B8AF0` (= `metricSleep`) | `recovering` |
| `muscle/fatigued` | `#5E8BEA` (= `metricStrain`) | `fatigued` |

All three were read in both modes on 2026-12-08 and are the same in both.

The owner chose the three tile colours over amber and coral, and the contract's three states. The app uses
`Theme.recovery`, `Theme.metricSleep` and `Theme.metricStrain` directly.

## Type

Figma's text styles are Inter; the app's are Satoshi through `Font.ryft(_:)`. The face stays Satoshi. Size, line
height and letter spacing follow Figma (2026-12-08: the app moves; on 2026-12-03 this table said "Figma moves").
Every role that maps to a Figma style also takes Figma's line height in PR 2 instead of the font's own; the last
column names what changes besides that. `.wordmark` maps to no style and keeps its own metrics.

| Figma style | Figma (2026-12-08 read) | App style | App today | Change in PR 2 |
| --- | --- | --- | --- | --- |
| `Nocturne/hero` | Light 56, line 100 %, −2.5 % | `.display` | Light 52 | the app moves to 56 and the tracking |
| `Nocturne/numberLarge` | Light 34 (2026-12-03; not returned on 2026-12-08) | `.numberLarge` | Light 34 | PR 2 reads its tracking |
| `Nocturne/title` | Light 28, line 116 %, −1.5 % | `.title` | Light 26 | the app moves to 28 and the tracking |
| `Nocturne/metric` | Light 26, line 110 %, −1.5 % | `.metric` | Light 26 | the tracking |
| `Nocturne/headline` | Medium 17, line 130 %, −0.6 % | `.headline` | Medium 17 | the tracking |
| `Nocturne/body` | Regular 15, line 145 % | `.body` | Regular 16 | the app moves to 15 |
| `Nocturne/callout` | Regular 15, line 130 % | `.callout` | Regular 15 | the line height only |
| `Nocturne/button` | Medium 15, line 120 % | `.button` | Medium 16 | the app moves to 15 |
| `Nocturne/label` | Regular 13, line 135 % | `.label` | Regular 13 | the line height only |
| `Nocturne/caption` | Regular 12, line 140 % | `.caption` | Regular 12 | the line height only |
| `Nocturne/micro` | Regular 11, line 130 %, +1 % | `.axis`, `.tab` | Regular 11 | the tracking; pick the role by use |
| none | — | `.wordmark` | Light 15 | The frames set the wordmark in Inter Regular with `callout`'s metrics (15 pt) and 4.8 pt tracking. The app draws it in Satoshi Light 15 with the same 4.8 pt (0.32 em) tracking and keeps that (ADR 0016 §3). |

Dynamic Type: every app style scales except `.display` and `.numberLarge`, and the rendered wordmark (`Wordmark`, a
brand mark drawn at a fixed size through `Font.ryftNumber`, ADR 0016 §3) stays fixed too. The frames show the default
size only.

## Form

2026-12-08: where the frames and the app differ, the app moves (the owner's instruction).

| In the frames | App | Change |
| --- | --- | --- |
| Card radius 22 | `Theme.Metrics.neutralTileRadius` (22) | same |
| Small glow tile radius 22 (`t1`'s tiles, 112 × 92) | `Theme.Metrics.glowTileRadius` is 24 | the app moves to 22 (was "Figma moves") |
| Large glow tile radius 24 to 28 | `Theme.Metrics.heroTileRadius` (28) | per frame |
| Round icon button 44 (Kopf, Zurück) | `Theme.Metrics.circleButton` (40) in a 44 box | the app moves to 44 (owner: round icon buttons are 44 pt) |
| Chip 36 high, radius 18 | per feature | 36 high with a hit area of at least 44 |
| Pill button 52, radius 26 | `Theme.Metrics.pillHeight` (52) | same |
| Tab bar: floating pill 361 × 62, radius 31, tab 46 high, radius 23 | `RyftTabBar` | new in both modes (PR 3) |
| Switch 46 × 28, thumb 22 | `RyftToggleStyle` | PR 3 |
| Screen padding 20, section gap 24, item gap 12 | `screenPadding`, `sectionSpacing`, `itemSpacing` | same |
| List row at least 52 (Karte) | `Theme.Metrics.listRowHeight` is 46 | the app moves to 52 |

## Components

| Figma | App (`Ryft/Design`) |
| --- | --- |
| `Button/Primär`, `Button/Sekundär` | `PillButton` |
| `Chip/Standard`, `Chip/Ausgewählt` | `SegmentedPicker` or the chip a feature already has; no shared chip was found by name |
| `Schalter/An`, `Schalter/Aus` | `RyftToggleStyle` |
| `Tabs/…` | `RyftTabBar` |
| `Kopf/Tab`, `Kopf/Marke` | `ScreenHeader`, `RyftHeader`, `HeaderActions` |
| pushed header with a back circle | `PushedHeader`, `SubpageScaffold` |
| sheet frame with handle and close circle | `SheetFrame`, `SheetHeader` |
| glow tile, neutral tile, card | `GlowTile`, `NeutralTile`, `Card` |
| list rows in a card | `GroupedList` |
| dot numeral | `DotNumeral` |
| ruler with needle and band | `RulerScale`, `RangeBar` |
| orbit rings | `OrbitGauge` |
| confidence marks (dot, ring, dash) | `ConfidenceLine`, `LegendMark` |
| line and bar charts | `TrendChart`, `TrendLine`, `Sparkline`, `ChartStyle` |
| hypnogram | `HypnogramPlot` |

## Glass (decided 2026-12-03: it goes into the app)

**Dark only** (2026-12-08, ADR 0030 §5). In light, a card is solid `surface` with two soft shadows and no stroke,
colour tiles carry a white radial overlay strongest at the centre (the edge keeps the metric colour), and there is no
background light. The glass itself is built in #219 (ADR 0029).

Every dark frame uses it. Three parts:

| Part | In the frames | Note for the app |
| --- | --- | --- |
| Glass card | Every card that was `bg/surface`: fill `#F2F1EC` at 6 %, background blur 26, a 1 pt inner stroke as a vertical gradient (white 30 % at the top, 4 % in the middle, 9 % at the bottom), a 1 pt white inner highlight at 20 % on the top edge. Radius unchanged (22). | One shared component replaces the `surface` fill of `Card`, `NeutralTile` and `GroupedList`. Not a per-screen style. |
| Colour tile rim | The glow tiles keep their fill and get the same gradient stroke at 45 %. | `GlowTile`. |
| Light | Blurred ellipses behind the content, about 300 × 260, blur 100, one near the top right and then one every 620 pt on alternating sides. Colour by area: Today recovery, strain, sleep at 12 to 16 %; Sleep in sleep; Fitness in strain; Insights recovery, sleep, strain; Nutrition, Profile and first run a neutral `#F2F1EC` at 6 to 7 %. | Behind the scroll content, not inside a card. Static. |

What has to hold in the app:

- **Contrast.** A translucent card's ground is no longer `surface`; it changes with the light behind it. `textSecondary`
  and `textTertiary` were set for a measured 4.5:1 on `background` and `surface`. Measure them on the lightest spot a
  card can sit on, and lower the light or raise the fill until they pass.
- **Reduce Transparency.** With the setting on, the card falls back to the opaque `surface` and the light is off.
- **Cost.** A background blur on every card of a long list is drawn per frame while scrolling. Measure a long list
  (Activities, Profile) before and after; a material, or no blur with only fill and rim, are the fallbacks.
- **One look.** The whole app changes together, behind one flag, not tab by tab.

The body outline's inner white glow is part of the muscle map only (`muscle-map/ui.md` §1).
