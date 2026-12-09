# Ryft components

The page metadata lists 24 `Ryft/*` symbols. Each is a standalone component under a layout frame. Figma reports no component sets or variant properties here. The names distinguish the topics and control states. Descriptions use the layer names, parent sections and dimensions. [Design System](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=96-513)

| Component | Node ID | Variants | What it shows |
| --- | --- | --- | --- |
| Ryft/Score Card/Erholung | `96:746` | — | Recovery score card (140 × 106 px). |
| Ryft/Score Card/Schlaf | `96:751` | — | Sleep score card (140 × 106 px). |
| Ryft/Score Card/Belastung | `96:756` | — | Strain score card (140 × 106 px). |
| Ryft/Score Card/Training | `96:761` | — | Training score card (140 × 106 px). |
| Ryft/Metric Tile | `96:766` | — | Metric tile (170 × 104 px). |
| Ryft/Topic Pill/Recovery | `96:773` | — | Recovery topic pill (89 × 25 px). |
| Ryft/Topic Pill/Sleep | `96:776` | — | Sleep topic pill (70 × 25 px). |
| Ryft/Topic Pill/Strain | `96:779` | — | Strain topic pill (76 × 25 px). |
| Ryft/Topic Pill/Workouts | `96:782` | — | Workouts topic pill (89 × 25 px). |
| Ryft/Topic Pill/Nutrition · Journal | `96:785` | — | Nutrition · Journal topic pill (160 × 25 px). |
| Ryft/Button/Primär | `96:792` | — | Primary button (353 × 52 px). |
| Ryft/Button/Sekundär | `96:798` | — | Secondary button (353 × 52 px). |
| Ryft/Chip/Standard | `96:800` | — | Default chip (90 × 36 px). |
| Ryft/Chip/Ausgewählt | `96:802` | — | Selected chip (88 × 36 px). |
| Ryft/Schalter/An | `96:804` | — | Switch in the on state (46 × 28 px). |
| Ryft/Schalter/Aus | `96:807` | — | Switch in the off state (46 × 28 px). |
| Ryft/Tabs/Heute | `96:810` | — | Today tab bar (393 × 64 px). |
| Ryft/Tabs/Schlaf | `96:832` | — | Sleep tab bar (393 × 64 px). |
| Ryft/Tabs/Fitness | `96:854` | — | Fitness tab bar (393 × 64 px). |
| Ryft/Tabs/Ernährung | `96:876` | — | Nutrition tab bar (393 × 64 px). |
| Ryft/Tabs/Insights | `96:898` | — | Insights tab bar (393 × 64 px). |
| Ryft/Kopf/Tab | `96:920` | — | Tab header (353 × 44 px). |
| Ryft/Kopf/Marke | `96:929` | — | Brand header (353 × 44 px). |
| Ryft/Zeile/Lebensmittel | `96:962` | — | Food row (353 × 93 px). |

## Pixel R and wordmark

The Logo section labels the mark “PIXEL R ON A 4 × 5 GRID · FROM THE WEBSITE MARK”. The `Lockup` frame (`96:679`, 52 × 20 px) contains the `Ryft R` frame (`105:528`, 16 × 20 px) and the lowercase text layer `ryft` (`96:693`). [Lockup](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=96-679)

The standalone `Ryft R` frames measure 96 × 120 (`105:484`), 48 × 60 (`105:495`), 24 × 30 (`105:506`) and 16 × 20 px (`105:517`). The `Badge` frame (`96:694`) contains another 24 × 30 px mark (`105:539`).

## Topic boxes

The section labels these as isometric topic identifiers without measured values. Each frame has a child named `Box` and a text layer bearing the topic name. [Topic boxes](https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4/?node-id=96-708)

| Frame | Frame ID | Box ID | Text ID |
| --- | --- | --- | --- |
| Box/Sleep | `96:712` | `96:713` | `96:717` |
| Box/Recovery | `96:718` | `96:719` | `96:723` |
| Box/Strain | `96:724` | `96:725` | `96:729` |
| Box/Workouts | `96:730` | `96:731` | `96:735` |
| Box/Nutrition · Journal | `96:736` | `96:737` | `96:741` |

## Measured components

Dimensions are Figma canvas units at 1×, expressed in points for iOS. Padding excludes the stroke. Colour names refer to `Theme.Ryft` and text styles to `RyftType`. [Colour and spacing tokens](../tokens.md) · [Type styles](../type.md) · [Design System screenshot, 1144 × 2048](components/design-system.png)

- [Score tiles](components/score-tile.md)
- [Metric tile](components/metric-tile.md)
- [Recovery topic pill](components/topic-pill.md)
- [Buttons](components/button.md)
- [Chips](components/chip.md)
- [Switches](components/switch.md)
- [Docked navigation bar](components/nav-bar.md)
- [Screen header](components/screen-header.md)
- [Brand header](components/brand-header.md)
- [Pixel R and wordmark](components/logo.md)
- [Today section header, card and status marks](components/section-header-card.md)

## Deviations

- Score tiles use a 6 pt value-to-unit gap. The metric tile uses the same 6 pt gap and 10 pt between rows.
- The Recovery pill uses 6 pt vertical and 10 pt trailing padding and a 10 pt square mark. Its fill is `paper`, with `recoveryPrimary` confined to the mark.
- The primary button has 22 pt leading and 6 pt trailing padding and a 15 pt arrow. The secondary label uses `body` and both chip labels use `bodySmall`. The type guide assigns `button` to these controls.
- Switches have 3 pt padding and 22 pt thumbs. The on thumb starts at x = 21 pt. The off outline is `line` in Figma, while the control-contrast rule specifies `ink`.
- Tabs have a 5 pt icon-to-label gap. Both headers use a 15 pt plus. The brand header uses a 26 pt mark wrapper, (5, 3) pt mark offsets and a 10 pt gap to the wordmark. Button-arrow, header-plus and Today-chevron export bounds imply 1.2 pt strokes.
- The Today brief has a 6 pt spacer, 6 pt macro-row and status-label gaps, a 14 pt status wrap gap, a 7 pt protein mark and a 1.6 pt carbohydrate outline. The ruler is 30 pt high with 1.5 pt highlighted ticks and pointer stem, a 10 × 7 pt head and a 21 pt stem. The kcal and gram units share the surrounding `body` or `bodySmall` run.
- All exposed colour and text-style values map to the collection. All inspected component surfaces and marks with exposed styling have radius 0 and no shadow. SVG path paints that the reference code omits are identified in the group files.
