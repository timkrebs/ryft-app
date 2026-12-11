## 2026-12-11 · The Ryft light app icon: the pixel R

PR `design: the Ryft light app icon` (`design/ryft-light-app-icon`). **Not behind `app.design_ryft`:** the icon changes
for every user once merged, so the owner merges it when the beta build goes out (owner, 2026-12-10: "Bitte denke auch
daran das app logo zu ändern auf das neue weiße logo").

### Done
- `AppIcon-{Light,Dark,Tinted}.png` (1024 px, sRGB, no alpha): the pixel R of logo `105:517`, 90 px cells (360 × 450 px,
  43.9 % of the tile's height) centred at (332, 287), every cell edge on a whole pixel and drawn without anti-aliasing.
  Light is `RyftInk` on `RyftPaper`, Dark `RyftPaper` on `RyftInk`, Tinted white on black. No radius, shadow, gradient or
  text. `Contents.json` unchanged.
- `make icon` (`scripts/render-icon.swift` + `scripts/icon-spec.swift`) now draws the R from `RyftPixelR.cells`, so the
  icon and the in-app mark share one grid; it no longer needs the Satoshi fonts. It checks every pixel before writing.
- `RyftTests/AppIconTests.swift` reads the committed PNGs and checks the 4 × 5 grid cell by cell (10 R cells at the
  logo's positions, the rest and everything outside the tile colour), size, no alpha and sRGB. With `main`'s old Light
  PNG put back, the Light case fails (checked locally).
- Device check passed (owner, iPhone, `cdf53235`, 2026-12-11: "Das icon passt"): home screen in light, dark and tinted.

### Decided
- **Built from the grid:** Figma has no app-icon frame (all ten pages and their top-level children checked via Codex,
  2026-12-11). ADR 0031 §5 records the icon.

### Open
- Nothing in code. The widget extension's empty icon set is unchanged.

### Blocked on the owner
- The merge: with the beta build (the icon is not behind `app.design_ryft`).
