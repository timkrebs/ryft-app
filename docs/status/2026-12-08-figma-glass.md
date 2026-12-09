## 2026-12-08 · Figma slice D: the glass look (dark behind `app.glass`)

PR #219 (`figma/glass`), stacked on #216 until it merges.

- Done (D1–D3): `GlassSurface` (fill, 1 pt gradient rim, top highlight) in `Card`, `NeutralTile`, `GroupedCard` and
  the other card grounds; the rim on `GlowTile`; `BackgroundLight` behind every tab's scroll content. One environment
  value from the new flag `app.glass` (compiled default off, also under #216's beta defaults); the components' APIs are
  unchanged. Reduce Transparency draws the opaque `surface` and no light. ADR 0029; plan and review in
  `docs/work/2026-12-08-figma-glass/`.
- Contrast wins over the look: Figma's 6 % fill alone puts `textTertiary` under 4.5:1, so the fill is 3 % and the light
  1–2.5 % (`GlassContrastTests`, 8-bit rounding). The light is barely visible; a stronger look needs brighter inks.
- No backdrop blur (D-2): nothing behind a card is sharp; `-RyftGlassBlur material` (Debug) is there to measure.
- Open: the four Codex review findings go into light-mode PR 3.
- Verified on the simulator only (iOS 27.2, fonts installed): `make lint`, `make style`, a strict-warnings build for
  testing, `PresentedRootTests`, `ReduceMotionScanTests`, `FeatureFlagsTests` and the glass test classes; captures
  EN/DE default/AX3. Not verified: scroll hitches (the simulator reports none; needs a device), the look on the owner's
  phone (Profile → Devices and sync → Advanced → Feature flags → `app.glass`).
