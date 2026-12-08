# Dark and Hell tokens

## Colour tokens

**Alphas are the 8-bit bytes Figma returned**, in the app, in the widget and in the asset catalog: `text/secondary`
`0xA8` (65.9 %, written "66 %" below), `text/tertiary` `0x8A` (Dark, ≈ 54 %) and `0x9E` (Hell, ≈ 62 %), `line/ring`
`0x2E` and `0x29`, `line/separator` `0x14` and `0x1A`. The `textSecondary` rows below are measured at `0xA8` (the
first run used 0.66, which read up to 0.02 higher). PR 2's token tests pin the bytes.

New appearances use Hell for Any and Dark for Dark. The three app-only colours keep one value each (owner decision 4). The dark Schalter/Aus track matches `bg/raised`. PR 3 applies the card and tab bar effects. Shadow offsets and blur are in points. [Variables](variables.md) · [Components](komponenten.md) · [Light-mode plan](plan.md)

| Theme token | Figma variable | Dark | Hell (light) | Asset set | Change in PR 2 |
| --- | --- | --- | --- | --- | --- |
| `background` | `bg/background` | `#0A0C0B` | `#F2F1EC` | `Background` | new appearance |
| `surface` | `bg/surface` (unread) | `#121514` (current app and handover) | `#FFFFFF` (Karte fill) | `Surface` | new appearance |
| `surfaceRaised` | `bg/raised` | `#1C201F` (Figma, current app `#2F312F`) | `#E7E6E0` (Schalter/Aus track sample) | `SurfaceRaised` | new value + new appearance |
| `textPrimary` | `text/primary` | `#F2F1EC` | `#0A0C0B` | `TextPrimary` | new appearance |
| `textSecondary` | `text/secondary` | `#F2F1EC` @ 66% (Figma, current app `#F2F1EC` @ 62%) | `#0A0C0B` @ 66% | `TextSecondary` | new value + new appearance |
| `textTertiary` | `text/tertiary` | `#F2F1EC` @ `0x8A/255` ≈ 54 % (Figma returned `#F2F1EC8A`; current app `#F2F1EC` @ 48%) | `#0A0C0B` @ `0x9E/255` ≈ 62 % (Figma returned `#0A0C0B9E`; the exact byte is the value) | `TextTertiary` | new value + new appearance |
| `separator` | `line/separator` | `#F2F1EC` @ `0x14/255` ≈ 7.8 % (today 0.080) | `#0A0C0B` @ `0x1A/255` ≈ 10 % | `Separator` | new value (the exact byte) + new appearance |
| `ring` | `line/ring` | `#F2F1EC` @ 18% | `#0A0C0B` @ 16% | `Ring` | new set |
| `textInverse` | `text/inverse` | `#0A0C0B` | `#F2F1EC` | `TextInverse` | new set |
| `onSignal` | — (glyph on volt) | `#0A0C0B` | `#0A0C0B` | `OnSignal` | none |
| `signal` | `signal/volt` | `#D8FF4F` (handover value) | `#D8FF4F` | `Signal` | none |
| `recovery` | `metric/recovery`, `muscle/fresh` | `#63D2B4` | `#63D2B4` | `Recovery` | none |
| `metricSleep` | `metric/sleep`, `muscle/recovering` | `#9B8AF0` | `#9B8AF0` | `MetricSleep` | none |
| `metricStrain` | `metric/strain`, `muscle/fatigued` | `#5E8BEA` | `#5E8BEA` | `MetricStrain` | none |
| `accentSecondary` | — | `#6EA89A` | `#6EA89A` | `AccentSecondary` | none |
| `warning` | — | `#E3C25B` | `#E3C25B` | `Warning` | none |
| `alert` | — | `#E36B5B` | `#E36B5B` | `Alert` | none |
| `AccentColor` | Follows `text/primary` | `#F2F1EC` | `#0A0C0B` | `AccentColor` | new appearance |
| — (system dimming) | `bg/dim` | `#050606` | `#B9B8B2` | — | none |
| Card shadow | Karte effects | — (glass) | `#0A0D0A` @ 5%, y 10, blur 24 + `#0A0D0A` @ 4%, y 1, blur 2 | — (component style) | new value |
| Tab bar fill and shadow | `Tabs/*` | `#F2F1EC` @ 8%, blur 15, 1 pt white rim @ 30%, `#000000` @ 40%, y 10, blur 14 | `#FFFFFF` fill, `#0A0D0A` @ 12%, y 12, blur 14 + `#0A0D0A` @ 6%, y 2, blur 2 | — (component style) | new value |

## Contrast

WCAG 2.x sRGB relative luminance. Alpha is composited in sRGB over each ground and rounded to 8-bit channels before measuring. Passes use unrounded ratios. Text needs 4.5:1 and marks need 3:1.

### Neutral text

| Pair | Dark ratio | Pass? | Hell ratio | Pass? | Dark today ratio (pass?) |
| --- | --- | --- | --- | --- | --- |
| `textPrimary` on `background` | 17.35 | Yes | 17.35 | Yes | 17.35 (Yes) |
| `textPrimary` on `surface` | 16.24 | Yes | 19.62 | Yes | 16.24 (Yes) |
| `textPrimary` on `surfaceRaised` | 14.56 | Yes | 15.69 | Yes | 11.60 (Yes) |
| `textSecondary` on `background` | 7.75 | Yes | 6.13 | Yes | 6.95 (Yes) |
| `textSecondary` on `surface` | 7.52 | Yes | 6.41 | Yes | 6.76 (Yes) |
| `textSecondary` on `surfaceRaised` | 7.04 | Yes | 5.90 | Yes | 5.50 (Yes) |
| `textTertiary` on `background` | 5.52 | Yes | 5.34 | Yes | 4.54 (Yes) |
| `textTertiary` on `surface` | 5.43 | Yes | 5.59 | Yes | 4.56 (Yes) |
| `textTertiary` on `surfaceRaised` | 5.19 | Yes | 5.14 | Yes | 3.94 (No) |

### Inverse text and signal glyph

The active tab, selected chip and primary button share the inverse pair.

| Pair | Dark ratio | Pass? | Hell ratio | Pass? |
| --- | --- | --- | --- | --- |
| `textInverse` on `textPrimary` | 17.35 | Yes | 17.35 | Yes |
| `onSignal` on `signal` | 17.13 | Yes | 17.13 | Yes |

### Colour tile text

Each row pairs a Dark sample with a Hell stop. Dark adds `#0A0C0B` over the base colour. Hell adds white at α 0.6596, 0.612, 0.34, 0.0544 in stop order. All Hell tile text uses full `textPrimary`. The outer stop gives the lowest Hell contrast for each colour.

| Pair | Dark ratio | Pass? | Hell ratio | Pass? |
| --- | --- | --- | --- | --- |
| `textPrimary` on `recovery` (base / 0% stop) | 1.63 | No | 15.98 | Yes |
| `textPrimary` on `recovery` (30% overlay / 40% stop) | 3.08 | No | 15.53 | Yes |
| `textPrimary` on `recovery` (60% overlay / 75% stop) | 6.81 | Yes | 13.08 | Yes |
| `textPrimary` on `recovery` (— / 100% stop) | — | — | 10.96 | Yes |
| `textPrimary` on `metricSleep` (base / 0% stop) | 2.55 | No | 14.18 | Yes |
| `textPrimary` on `metricSleep` (30% overlay / 40% stop) | 4.53 | Yes | 13.55 | Yes |
| `textPrimary` on `metricSleep` (60% overlay / 75% stop) | 8.71 | Yes | 10.14 | Yes |
| `textPrimary` on `metricSleep` (— / 100% stop) | — | — | 7.24 | Yes |
| `textPrimary` on `metricStrain` (base / 0% stop) | 2.92 | No | 13.67 | Yes |
| `textPrimary` on `metricStrain` (30% overlay / 40% stop) | 5.06 | Yes | 12.92 | Yes |
| `textPrimary` on `metricStrain` (60% overlay / 75% stop) | 9.27 | Yes | 9.26 | Yes |
| `textPrimary` on `metricStrain` (— / 100% stop) | — | — | 6.38 | Yes |

### Marks and graphics

The `line/ring` rows are informational. The switch sample is the Hell off track.

| Pair | Dark ratio | Pass? | Hell ratio | Pass? |
| --- | --- | --- | --- | --- |
| `recovery` on `background` | 10.66 | Yes | 1.63 | No |
| `recovery` on `surface` | 9.98 | Yes | 1.84 | No |
| `metricSleep` on `background` | 6.81 | Yes | 2.55 | No |
| `metricSleep` on `surface` | 6.38 | Yes | 2.88 | No |
| `metricStrain` on `background` | 5.94 | Yes | 2.92 | No |
| `metricStrain` on `surface` | 5.56 | Yes | 3.30 | Yes |
| `signal` on `background` | 17.13 | Yes | 1.01 | No |
| `signal` on `surface` | 16.04 | Yes | 1.15 | No |
| `warning` on `background` | 11.34 | Yes | 1.53 | No |
| `warning` on `surface` | 10.62 | Yes | 1.73 | No |
| `alert` on `background` | 6.09 | Yes | 2.85 | No |
| `alert` on `surface` | 5.70 | Yes | 3.22 | Yes |
| `accentSecondary` on `background` | 7.22 | Yes | 2.40 | No |
| `accentSecondary` on `surface` | 6.76 | Yes | 2.72 | No |
| `ring` on `background` | 1.59 | No | 1.42 | No |
| `ring` on `surface` | 1.67 | No | 1.43 | No |
| Switch off track on `background` | — | — | 1.11 | No |
| Switch off track on `surface` | — | — | 1.25 | No |

### Coloured text on neutral grounds

| Pair | Dark ratio | Pass? | Hell ratio | Pass? |
| --- | --- | --- | --- | --- |
| `accentSecondary` on `background` | 7.22 | Yes | 2.40 | No |
| `accentSecondary` on `surface` | 6.76 | Yes | 2.72 | No |
| `warning` on `background` | 11.34 | Yes | 1.53 | No |
| `warning` on `surface` | 10.62 | Yes | 1.73 | No |
| `alert` on `background` | 6.09 | Yes | 2.85 | No |
| `alert` on `surface` | 5.70 | Yes | 3.22 | No |
| `recovery` on `background` | 10.66 | Yes | 1.63 | No |
| `recovery` on `surface` | 9.98 | Yes | 1.84 | No |
| `metricSleep` on `background` | 6.81 | Yes | 2.55 | No |
| `metricSleep` on `surface` | 6.38 | Yes | 2.88 | No |
| `metricStrain` on `background` | 5.94 | Yes | 2.92 | No |
| `metricStrain` on `surface` | 5.56 | Yes | 3.30 | No |

### Call-site audit

The scan covers Swift in `Ryft/`, including previews. It counts lexical matches and checks their receivers. Computed styles such as the destructive `PillButton` title fall outside the direct scan.

- `Ryft/Features/Onboarding/HealthAccessHint.swift` — 1 `warning` (direct).
- `Ryft/Features/Profile/SyncDetailsView.swift` — 4 `warning` (direct).
- `Ryft/Features/Train/Import/DateRangeControl.swift` — 1 `warning` (inline glyph).
- `Ryft/Features/Train/Import/ImportFlowView.swift` — 1 `alert` (Text label wrapper).

Direct `Text` or `Label` modifier counts include the inline glyph above. They count unconditional uses only: a colour picked through a condition (for example `Theme.warning` for the sync engine's state in `SyncDetailsView`, Apple Health's status in `DevicesAndSyncView`, the character counter in `ReportProblemView`) or a computed style is not counted, and the owning PR searches for those (plan → Screens without a Figma frame). `recovery` 0, `metricSleep` 0, `metricStrain` 0, `accentSecondary` 0, `warning` 6, `alert` 0, `signal` 0.

`Theme.surfaceRaised` 24, `Theme.onSignal` 0, `Theme.ring` 0, white/black literals 10 (2 `Color`-qualified and 8 shorthand, including Apple button styles), `.preferredColorScheme` 91 across 45 files, `colorScheme` reads 0 and environment writes 9.

## Failures and the fix for PR 2

Counts refer to the audit above. The counts for colour tokens cover text sites.

- **Raised fill text.** Use `textPrimary` or `textSecondary` wherever the old raised fill remains. The new opaque raised fills pass with `textTertiary` in both modes.
- **Dark tile text zone.** Keep full `textPrimary` over the tile’s dark core. Give the entire text area at least the measured 60% overlay or use a `background` scrim.
- **Light mark outline.** The colour values can't change (owner decisions 3 and 4). A small mark that carries a state on its own (legend dot, today dot, status dot, volt shape) gets a 1 pt solid `textPrimary` outline, like volt. A data series (chart line, bar, ring arc; not the muscle figure, whose states are always words too) must reach 3:1 by itself in light: a 1 pt `textPrimary` edge around the colour, or the series drawn in `textPrimary` with the metric colour as its fill. Ink text beside it is not enough (the HRV trend's teal line is 1.84:1 on a light card, and its labels don't carry the series). The PR that owns the chart picks one against the light frame and pins 3:1 in a test (ADR 0030 §7).
- **Dark decorative ring.** Let readable ink carry the control or state.
- **Light filled control.** Fill with white on `background` or with `background` on a card. Use a readable label or glyph.
- **Switch thumb and position.** Let the thumb and its position carry the state. The sampled thumb is 5.89:1 on the off track.
- **Light neutral text.** Use `textPrimary` or `textSecondary` for text and reserve the colour for marks.

| Pair | Mode | Ratio | Named fix |
| --- | --- | --- | --- |
| `textTertiary` on `surfaceRaised` | Dark today | 3.94 | Raised fill text (24 app `surfaceRaised` references). |
| `textPrimary` on `recovery` (base) | Dark | 1.63 | Dark tile text zone (0 direct `recovery` Text/Label sites). |
| `textPrimary` on `recovery` (30% overlay) | Dark | 3.08 | Dark tile text zone (0 direct `recovery` Text/Label sites). |
| `textPrimary` on `metricSleep` (base) | Dark | 2.55 | Dark tile text zone (0 direct `metricSleep` Text/Label sites). |
| `textPrimary` on `metricStrain` (base) | Dark | 2.92 | Dark tile text zone (0 direct `metricStrain` Text/Label sites). |
| `recovery` on `background` (mark) | Hell | 1.63 | Light mark outline (0 direct `recovery` Text/Label sites). |
| `recovery` on `surface` (mark) | Hell | 1.84 | Light mark outline (0 direct `recovery` Text/Label sites). |
| `metricSleep` on `background` (mark) | Hell | 2.55 | Light mark outline (0 direct `metricSleep` Text/Label sites). |
| `metricSleep` on `surface` (mark) | Hell | 2.88 | Light mark outline (0 direct `metricSleep` Text/Label sites). |
| `metricStrain` on `background` (mark) | Hell | 2.92 | Light mark outline (0 direct `metricStrain` Text/Label sites). |
| `signal` on `background` (mark) | Hell | 1.01 | Light mark outline (0 direct `signal` Text/Label sites). |
| `signal` on `surface` (mark) | Hell | 1.15 | Light mark outline (0 direct `signal` Text/Label sites). |
| `warning` on `background` (mark) | Hell | 1.53 | Light mark outline (`warning` glyphs on the training import's page ground: `ImportResultView`, and `ImportPreviewView` for a missing plan name and a plan with no exercises; PR 4c checks every `Theme.warning` in `Train/Import/`). |
| `warning` on `surface` (mark) | Hell | 1.73 | Light mark outline (`warning` glyphs on cards in the training import: `DateRangeControl` and the "more than seven days" glyph in `ImportChooseView`'s `GroupedCard`, `ImportWarningsList`, the failed-file `ImportFileRow`). |
| `alert` on `background` (mark) | Hell | 2.85 | Light mark outline (0 direct `alert` Text/Label sites + 1 Text label wrapper). |
| `accentSecondary` on `background` (mark) | Hell | 2.40 | Light mark outline (0 direct `accentSecondary` Text/Label sites). |
| `accentSecondary` on `surface` (mark) | Hell | 2.72 | Light mark outline (0 direct `accentSecondary` Text/Label sites). |
| `line/ring` on `background` | Dark | 1.59 | Dark decorative ring (0 `ring` references). |
| `line/ring` on `background` | Hell | 1.42 | Light filled control (0 `ring` references). |
| `line/ring` on `surface` | Dark | 1.67 | Dark decorative ring (0 `ring` references). |
| `line/ring` on `surface` | Hell | 1.43 | Light filled control (0 `ring` references). |
| Switch off track on `background` | Hell | 1.11 | Switch thumb and position (24 app `surfaceRaised` references). |
| Switch off track on `surface` | Hell | 1.25 | Switch thumb and position (24 app `surfaceRaised` references). |
| `accentSecondary` on `background` (text) | Hell | 2.40 | Light neutral text (0 direct `accentSecondary` Text/Label sites). |
| `accentSecondary` on `surface` (text) | Hell | 2.72 | Light neutral text (0 direct `accentSecondary` Text/Label sites). |
| `warning` on `background` (text) | Hell | 1.53 | Light neutral text (5 `warning` text sites). |
| `warning` on `surface` (text) | Hell | 1.73 | Light neutral text (5 `warning` text sites). |
| `alert` on `background` (text) | Hell | 2.85 | Light neutral text (0 direct `alert` Text/Label sites + 1 Text label wrapper). |
| `alert` on `surface` (text) | Hell | 3.22 | Light neutral text (0 direct `alert` Text/Label sites + 1 Text label wrapper). |
| `recovery` on `background` (text) | Hell | 1.63 | Light neutral text (0 direct `recovery` Text/Label sites). |
| `recovery` on `surface` (text) | Hell | 1.84 | Light neutral text (0 direct `recovery` Text/Label sites). |
| `metricSleep` on `background` (text) | Hell | 2.55 | Light neutral text (0 direct `metricSleep` Text/Label sites). |
| `metricSleep` on `surface` (text) | Hell | 2.88 | Light neutral text (0 direct `metricSleep` Text/Label sites). |
| `metricStrain` on `background` (text) | Hell | 2.92 | Light neutral text (0 direct `metricStrain` Text/Label sites). |
| `metricStrain` on `surface` (text) | Hell | 3.30 | Light neutral text (0 direct `metricStrain` Text/Label sites). |

Signal stays a mark in both modes. The audit found 0 direct `signal` Text/Label sites. [ADR 0016](../../adr/0016-nocturne-dark-only-and-tokens.md) · [ADR 0030](../../adr/0030-light-mode-follows-the-system.md#7-contrast-in-both-modes)

## Type

Figma uses Inter. PR 2 applies its measured metrics in the app’s Satoshi family with the existing SF Pro Rounded fallback. `Typography.swift` uses font-native line height and default tracking. The app column notes component overrides. [Variables](variables.md#text-styles) · [Handover](../2026-12-03-figma-handover/tokens.md#type)

| Figma style | App role | Figma size and weight | Figma line height | Figma letter spacing | App today | PR 2 |
| --- | --- | --- | --- | --- | --- | --- |
| `Nocturne/hero` | `.display` | 56 pt Light (300) | 56 pt / 1 em | -1.4 pt / -0.025 em | 52 pt Light | Figma metrics. |
| `Nocturne/numberLarge` | `.numberLarge` | 34 pt Light (300), handover | Unread | Unread | 34 pt Light | 34 pt Light. Read tracking and line height in one Figma call in PR 2. |
| `Nocturne/title` | `.title` | 28 pt Light (300) | 32.48 pt / 1.16 em | -0.42 pt / -0.015 em | 26 pt Light. Header tracking -0.26 pt / -0.01 em | Figma metrics. |
| `Nocturne/headline` | `.headline` | 17 pt Medium (500) | 22.1 pt / 1.3 em | -0.102 pt / -0.006 em | 17 pt Medium | Figma metrics. |
| `Nocturne/metric` | `.metric` | 26 pt Light (300) | 28.6 pt / 1.1 em | -0.39 pt / -0.015 em | 26 pt Light | Figma metrics. |
| `Nocturne/body` | `.body` | 15 pt Regular (400) | 21.75 pt / 1.45 em | 0 pt / 0 em | 16 pt Regular | Figma metrics. |
| `Nocturne/callout` | `.callout` | 15 pt Regular (400) | 19.5 pt / 1.3 em | 0 pt / 0 em | 15 pt Regular | Figma metrics. |
| `Nocturne/button` | `.button` | 15 pt Medium (500) | 18 pt / 1.2 em | 0 pt / 0 em | 16 pt Medium | Figma metrics. |
| `Nocturne/label` | `.label` | 13 pt Regular (400) | 17.55 pt / 1.35 em | 0 pt / 0 em | 13 pt Regular | Figma metrics. |
| `Nocturne/caption` | `.caption` | 12 pt Regular (400) | 16.8 pt / 1.4 em | 0 pt / 0 em | 12 pt Regular | Figma metrics. |
| `Nocturne/micro` | `.axis`, `.tab` | 11 pt Regular (400) | 14.3 pt / 1.3 em | 0.11 pt / 0.01 em | 11 pt Regular (both roles) | Figma metrics on both roles (same size; the role is picked by use). No new role. |
| — | `.wordmark` | — | — | — | 15 pt Light. Tracking 4.8 pt / 0.32 em | Keep the app metrics. |

## Form

Dimensions are in points at the reference size. The token spec records the values for the shared component work in PR 3. [Components](komponenten.md) · [Handover](../2026-12-03-figma-handover/tokens.md#form) · [Light-mode plan](plan.md#pr-3--design-shared-components-in-light-and-dark)

| Form | Figma | App today | PR 2/3 value |
| --- | --- | --- | --- |
| Card radius | 22 | `neutralTileRadius` 22 | PR 3 uses r22 in both modes. |
| Small glow tile | 112 × 92, r22 | `glowTileRadius` 24. `GlowTileSpec.Kind.twoUp` min height 124. | PR 3 uses r22. The 112 × 92 reference is for the Hell Today layout. |
| Hero glow tile radius | 24–28 in the handover | `heroTileRadius` 28 | Per frame, 24–28: `heroTileRadius` 28 stays the default, and the PR that builds a frame uses that frame's radius. |
| Circle button | 44 × 44, r22. Glyph 15. | `circleButton` 40 in a 44 hit box. `CircleButton.iconSize` 14. | PR 3 uses 44 for the circle and hit area, with a 15 pt glyph. |
| Header | 44 high. Action gap 8. | `ScreenHeaderSpec.height` 40. Minimum gap 8. | PR 3 uses 44 pt minimum height and an 8 pt action gap. |
| Chip | 36 high, r18, side padding 16 | `ValueChipSpec` 36 high, side padding 14. `SegmentedPickerSpec` 34 high in a 44 hit box. | PR 3 uses 36 high, r18, 16 pt side padding and a 44 pt hit area. |
| Grouped list row | Minimum 52, inset 16, vertical padding 10, content gap 12, title gap 2 | `listRowHeight` 46. `GroupedListSpec` insets 16 and 10, gaps 12 and 2. | PR 3 uses a 52 pt minimum for grouped rows. |
| Tab bar and tab | Bar 361 × 62, r31, 16 pt from the edges. Tabs 46 high, r23. Icon 20, icon-to-label gap 3. | `RyftTabBar` full-width, 44 content height plus safe area, 44 minimum hit area. Dot 6, gap 6. | PR 3 uses the floating bar at 361 × 62 reference size and the 46 pt active pill. Fit available width. |
| Regular pill button | 353 × 52, r26. Primary arrow circle 40 × 40, r20. | `pillHeight` 52, capsule. `PillButton.iconCircle` 40. | PR 3 uses available width, 52 pt minimum height, r26 at the reference size, and a separate 40 pt arrow circle. |
| Switch | 46 × 28, r14. Thumb 22, inset 3. | `RyftToggleStyle` 51 × 31. Thumb 25, inset 3. | PR 3 uses 46 × 28, r14, a 22 pt thumb at 3 pt inset and a 44 pt minimum row hit target. |
| Shared spacing | Item gap 12 in grouped cards. Screen padding 20 and section gap 24 in the handover. | `itemSpacing` 12, `screenPadding` 20, `sectionSpacing` 24. | PR 3 uses the shared metrics and the board’s component insets. |

## Gaps

- `bg/dim` — Figma sheet dimming. Use system dimming in the app.
- `bg/surface` — Variable unread. Use the app dark surface and the Hell Karte fill.
- `bg/raised` — Hell variable unread. Use the sampled Hell off track.
- `signal/volt` — Dark variable unread. Use the handover’s shared Volt value.
- `muscle/fresh` — Use `recovery`.
- `muscle/recovering` — Use `metricSleep`.
- `muscle/fatigued` — Use `metricStrain`.
- `onSignal` — Keep the shared dark ink for glyphs on Volt.
- `accentSecondary` — Keep the app value in both modes.
- `warning` — Keep the app value in both modes.
- `alert` — Keep the app value in both modes.
