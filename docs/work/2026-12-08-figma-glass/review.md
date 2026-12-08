# Review: Figma slice D, the glass look

## code-reviewer (2026-12-08), no blockers

| # | Finding | Outcome |
| --- | --- | --- |
| 1 | `.transaction { $0.animation = nil }` on the glass layers made them jump while their card animated (and clipped the glow tile's rim while it grew) | fixed: removed in `GlassSurface`, `GlowTile`, `BackgroundLight` |
| 2 | `presentedRoot()` read the glass values from the sheet's own environment and wrote them back: dead code, and its test couldn't tell | fixed: `PresentedRoot.swift` back to `main`; `PresentedRootTests.glassSettingsCrossPresentations` presents without `presentedRoot()` and proves the values cross on their own |
| 3 | The contrast margins (4.5007 to 4.505) were smaller than one 8-bit step | fixed: the test rounds every composite to 8 bits the unfavourable way; the light dropped to 1–2.5 % (`BackgroundLight.Tone.peakOpacity`, ADR 0029) |
| nit | An `.idea` tile drawn flat above 420 pt got the glass rim over its 2 pt border | fixed: the rim is part of the glow drawing only |

Checked and fine (reviewer): flag off draws as before at every swapped call site (same shape and corner style); public
APIs of `Card`, `NeutralTile`, `GroupedCard`, `GroupedList`, `GlowTile` unchanged; `BackgroundLight` sizing; Debug-only
`-RyftGlassBlur`; the perf UI test skips unless asked.

## Lead's checks

- Unit plan, iOS 27.2, 1 worker: 7011 tests; 9 fail, and the same 9 fail on untouched `origin/main` on this Mac (built
  and run separately: AX3 layout and ink checks in Focused, List sheets, My Day, the Nocturne gate and structures;
  this Mac's environment, not the glass).
- `make lint` passes; the build has no warnings in our code.
- Captures (`GlassShotsTests`): every tab, glass and flat, EN and DE, default and AX3. Flat matches `main`; glass shows
  the rim and top highlight on cards and the rim on glow tiles; the light is faint by design (contrast).
- Scroll (`GlassScrollPerformanceUITests`, simulator): the simulator reports duration only, no hitches. Without blur:
  Activities (Train history) 2.573 s, Fitness 2.583 s, Profile 1.037 s; with the Debug material, Activities 2.563 s
  (the other two lost their runner app mid-run). Hitch numbers need a device: open item.

Not run: ui-validator and performance-profiler (the brief asked for the PR without waiting; the captures above are the
visual check, and hitches need the owner's phone).
