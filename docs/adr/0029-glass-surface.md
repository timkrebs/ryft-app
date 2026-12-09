# 0029 — Glass surfaces behind `app.glass`

- Status: **Superseded by [ADR 0031](0031-ryft-light-system.md) (2026-12-09).** The app is square and flat, with no
  glass, blur or gradient. The glass code stays off behind `app.glass`, is ignored while `app.design_ryft` is on, and
  is removed at cutover. The text below is the decision as first taken.
- First accepted 2026-12-08 (shipped dark behind `app.glass`)
- Applies to the shared card and tile surfaces, presented content and the tab roots.

## Context

The Figma prototype places translucent cards and rimmed colour tiles over soft light. The design handover makes
4.5:1 contrast a condition of the rollout. At Figma's 6% fill with the light off, the app's 48% tertiary ink reaches
4.485:1 on `Theme.background`. The largest half-point fill step that passes without light is 5%. The app caps it at
3% to leave room for the light.

## Decision

- `RootView` sets `glassEnabled` from `app.glass`. The flag's compiled default is off. The value crosses sheets and
  full-screen covers on its own (`PresentedRootTests.glassSettingsCrossPresentations` pins it, without
  `presentedRoot()`). The Debug flag screen and `-RyftFlags` use the existing flag store paths.
- The components never read the flag store; they read the environment value, so their public APIs stay as they are.
- The shared `Card`, `NeutralTile` and grouped card backgrounds use `GlassSurface` with the same APIs and geometry.
  `GlassSurface` adds an inner gradient rim and a top highlight. `GlowTile` adds a 45%-strength rim and keeps its
  existing glow and label inks. The flag-off path draws the original surfaces.
- Standalone activity tiles, coach tiles, Insights cards, Sleep's stage and neutral cards, workout heart rate and
  Train's exercise chart, exercise summary, import warnings and Last Time cards use the same surface. Grouped rows,
  selection controls, inputs, placeholders and intentionally opaque status notices keep their existing treatments.
- Each tab root has a static light behind its scroll content. The ellipses are 300 × 260 pt, on alternating sides and
  620 pt apart, so the areas of light cannot overlap. The gradients provide the soft edge.
- The default blur is `.none`. The backdrop is the flat screen colour and the already-soft light, so backdrop blur
  adds little and costs an offscreen pass per card per frame. Debug launches can use `-RyftGlassBlur material` for
  `.ultraThinMaterial` under the fill. The scroll measurements inform whether to enable material later. Release
  builds draw without material.
- Reduce Transparency restores opaque `Theme.surface`, retains each glow tile's existing flat treatment and removes
  the backdrop light. The glass decorations are static.

### Contrast at the light peaks

The ratios use straight alpha in sRGB with the app's 62% secondary and 48% tertiary inks. The card columns include the
3% `Theme.textPrimary` fill. Every composite is rounded to 8 bits per channel the unfavourable way (the ground a step
lighter, the ink a step darker): with exact decimals the first numbers passed by less than one step. Each peak is the
largest half-point step that passes on both grounds (`GlassContrastTests`).

| Light | Peak | Card secondary | Card tertiary | Light secondary | Light tertiary |
| --- | ---: | ---: | ---: | ---: | ---: |
| Recovery | 1.5% | 6.70:1 | 4.52:1 | 6.89:1 | 4.52:1 |
| Strain | 2.5% | 6.69:1 | 4.52:1 | 6.84:1 | 4.54:1 |
| Sleep | 2.5% | 6.68:1 | 4.51:1 | 6.85:1 | 4.55:1 |
| Neutral | 1% | 6.68:1 | 4.51:1 | 6.88:1 | 4.52:1 |

Figma draws the light at 12–16%; at the app's inks that would put tertiary text near 3.8:1.

A stronger look needs brighter inks. Figma uses 66% secondary and 54% tertiary. Changing the app inks is a later owner
decision.

## Consequences

- Review the six tab captures in English and German at default and AX3 sizes, and measure the standalone activity
  tiles in the demo's 90-day Train History, Profile and Fitness with and without material before opening the flag.
- A later PR will turn `app.glass` on permanently before 21 Dec 2026.
