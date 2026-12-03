# Tokens: Figma against the app

The app's tokens are the source of truth (`Ryft/Design/Theme.swift`, `Ryft/Design/Typography.swift`, the asset
catalog). Where the two differ, the right column says which side moves.

## Colours

Figma collection `Nocturne`, one mode. App values are the ones documented in `Theme.swift`.

| Figma variable | Figma value | App token | App value | Who moves |
| --- | --- | --- | --- | --- |
| `bg/background` | `#0A0C0B` | `Theme.background` | `#0A0C0B` | same |
| `bg/surface` | `#121514` | `Theme.surface` | `#121514` | same |
| `bg/raised` | `#1C201F` | `Theme.surfaceRaised` | `#2F312F` | Figma. The app's value is the 16 % track composited on the screen and carries text at a tested contrast. |
| `bg/dim` | `#050606` | none | — | Figma only: the screen behind a sheet in a frame. The app uses the system's sheet dimming. |
| `text/primary` | `#F2F1EC` | `Theme.textPrimary` | `#F2F1EC` | same |
| `text/secondary` | `#F2F1EC` 66 % | `Theme.textSecondary` | `#F2F1EC` 62 % | Figma |
| `text/tertiary` | `#F2F1EC` 54 % | `Theme.textTertiary` | `#F2F1EC` 48 % | Figma. 48 % is the lowest value that reaches 4.5:1 on `background` and `surface`. |
| `text/inverse` | `#0A0C0B` | `Theme.onSignal` | `#0A0C0B` | same value; the app names it for what sits on a `signal` fill. A light pill's label needs a decision: reuse `onSignal` or add a token. |
| `line/separator` | `#F2F1EC` 8 % | `Theme.separator` | `#F2F1EC` 8 % | same |
| `line/ring` | `#F2F1EC` 18 % | none (`Metrics.controlOutline` is a width) | — | Decide in the app: outlines of circle buttons and chips use which colour today. |
| `signal/volt` | `#D8FF4F` | `Theme.signal` | `#D8FF4F` | same. Needle, readiness marker, today dot, active tab dot, hint dot. Never text. |
| `metric/recovery` | `#63D2B4` | `Theme.recovery` | `#63D2B4` | same |
| `metric/sleep` | `#9B8AF0` | `Theme.metricSleep` | `#9B8AF0` | same |
| `metric/strain` | `#5E8BEA` | `Theme.metricStrain` | `#5E8BEA` | same |
| none | — | `Theme.accentSecondary` | `#6EA89A` | Missing in Figma. |
| none | — | `Theme.warning` | `#E3C25B` | Missing in Figma. The app's moderate band and notices. |
| none | — | `Theme.alert` | `#E36B5B` | Missing in Figma. The app's low band and warnings. |

### Muscle map colours (new in Figma, not in the app)

| Figma variable | Value | Meaning in the frames |
| --- | --- | --- |
| `muscle/fresh` | `#63D2B4` (= `recovery`) | Fresh |
| `muscle/recovering` | `#9B8AF0` (= `metricSleep`) | Recovering |
| `muscle/loaded` | `#405A8E` (`metricStrain` mixed 45 % into the body colour) | "Belastet", a fourth state the contract does not have |
| `muscle/strained` | `#5E8BEA` (= `metricStrain`) | Fatigued |

The owner chose the three tile colours over amber and coral for the map. `muscle-map/ui.md` proposes three states
and no new colour token: the map can use `recovery`, `metricSleep` and `metricStrain` directly.

## Type

Figma's text styles are Inter; the app's are Satoshi through `Font.ryft(_:)`.

| Figma style | Figma | App style | App | Who moves |
| --- | --- | --- | --- | --- |
| `Nocturne/hero` | Light 56 | `.display` | Light 52 | Figma |
| `Nocturne/numberLarge` | Light 34 | `.numberLarge` | Light 34 | same |
| `Nocturne/title` | Light 28 | `.title` | Light 26 | Figma |
| `Nocturne/metric` | Light 26 | `.metric` | Light 26 | same |
| `Nocturne/headline` | Medium 17 | `.headline` | Medium 17 | same |
| `Nocturne/body` | Regular 15 | `.body` | Regular 16 | Figma |
| `Nocturne/callout` | Regular 15 | `.callout` | Regular 15 | same |
| `Nocturne/button` | Medium 15 | `.button` | Medium 16 | Figma |
| `Nocturne/label` | Regular 13 | `.label` | Regular 13 | same |
| `Nocturne/caption` | Regular 12 | `.caption` | Regular 12 | same |
| `Nocturne/micro` | Regular 11 | `.axis`, `.tab` | Regular 11 | same size; pick the role by use |
| none | — | `.wordmark` | Light 15 | The frames set the wordmark in `callout` with letter spacing. |

Dynamic Type: every app style scales except `.display` and `.numberLarge`. The frames show the default size only.

## Form

| In the frames | App |
| --- | --- |
| Card radius 22 | `Theme.Metrics.neutralTileRadius` (22) |
| Small glow tile radius 22 | `Theme.Metrics.glowTileRadius` is 24: Figma moves |
| Large glow tile radius 24 to 28 | `Theme.Metrics.heroTileRadius` (28) |
| Circle button 40, in the lists 36 | `Theme.Metrics.circleButton` (40) in a 44 box (`minHitTarget`); the 36 ones in the frames are below the hit target and move |
| Pill button height 52 | `Theme.Metrics.pillHeight` (52) |
| Screen padding 20, section gap 24, item gap 12 | `screenPadding`, `sectionSpacing`, `itemSpacing` |
| List row at least 52 | `Theme.Metrics.listRowHeight` is 46: check per list |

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

### Effects the app does not have

The Fitness and muscle screens use three effects that are new: a card with a translucent fill, a background blur and
a light top rim ("glass"); soft coloured light behind the content; and a body outline with an inner white glow. They
are a look to decide on once, for the whole app, before any screen adopts it: translucent cards change the contrast
of the text on them, and `Theme.surface` was chosen for a measured contrast.
