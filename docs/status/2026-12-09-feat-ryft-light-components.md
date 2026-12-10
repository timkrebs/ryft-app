## 2026-12-09 · The Ryft light system, PR 3: shared components

PR `design: shared components` (`feat/ryft-light-components`, based on `feat/ryft-light-theme` / #225). Behind
`app.design_ryft` (compiled default off). With the flag off nothing changes, except the header-gap fix below (a bug on
`main`). Plan and decisions: `docs/work/2026-12-09-ryft-light/pr3-components.md`; Figma reads:
`docs/work/2026-12-09-ryft-light/figma/components/`.

### Done
- New pieces in `Ryft/Design/Ryft/`: card (paper, 1 pt line) and nested panel (no line), score tile (topic tint, 1 pt
  line, ink text, forest on Recovery), primary/secondary button, chip (standard/selected), switch, checkmark, status mark
  (measured/pending/missing), section header, the pixel R (4 × 5 cells), the wordmark "ryft" and the lockup, the docked
  nav bar, the square 44 pt icon button, the screen header (title, date navigation, actions).
- With the flag on, the existing shared components switch: `Card`, `CardHeader`, `GlowTile`, `PillButton`,
  `SegmentedPicker`, `ValueChip`, `NumberChip`, `OutlineTag`, `.toggleStyle(.ryft)`, `RyftTabBar`, `ScreenHeader`,
  `CircleButton`, the header avatar, `StatRow`, `SegmentedMenu`, `Wordmark`, `WordmarkLockup`, `RyftHeader` and the
  static marks; the status bar, the headers and pushed navigation bars get a paper ground; sheets are square.
  `BrandLockup` (Welcome, Profile's Legal group) switches with its screens in PR 4f.
- `design/ryft-r.svg` is generated from the app's `RyftPixelR` (`make mark-svg`) and checked by `make lint` (ADR 0031).
- **Fix (flag on and off):** Sleep and Fitness with the new navigation stack the header actions over the day
  navigation through one `ScreenHeaderStack` with `ScreenHeaderSpec.actionsGap` (8 pt); the 44 pt targets no longer
  overlap. `RyftNavigationTests` checks it at 375 and 402 pt, default size and AX3, flag on and off (it fails with the
  old stacking).
- Profile → Devices and sync → Advanced → Ryft light preview has a Components section with every piece.

### Open
- Screen grounds and screen-specific views stay Nocturne until the tab PRs (4a–4f); with the flag on, the new pieces
  sit on the dark ground (the Sleep header's ink title is hard to read there until Sleep's PR).
- Topic pill, metric tile and food row: built with their tabs.

### Verified
- Simulator only (iPhone 18 Pro and iPhone SE 3rd gen, iOS 27.2); the device check is the owner's.

### Blocked on the owner
- Nothing.
