# U2-E: Direction Splash and Misconfigured build

Read `docs/work/2026-12-18-direction-u2/codex-common.md` first and follow it. U2-D and U2-C are already in the tree,
uncommitted; don't change them.

## Frames
- `Splash` 253:3876 — the RYFT tile centred on the page background.
- `Splash · Checking your account` 253:3890 — the tile and "Checking your account…" under it.
- `Misconfigured build` 253:3908 — the tile, "This build is misconfigured", "It's missing RYFT_API_URL. Install the
  latest version of RYFT." (the missing keys come from `PlatformConfig`, as `MisconfiguredBuildView` lists them).

## Build
1. Direction views for the three (plain inputs). Reuse the app-mark/tile the Direction launch overlay and app icon use
   (`Ryft/Direction/Root/DirectionLaunchOverlay.swift`, `DirectionLaunchMetrics`, `DirectionAppIconTests`); don't draw
   a second logo.
2. `Ryft/App/RyftApp.swift` `AppRootContent`: with `direction` on, `.restoring` and the first-run wait show the Direction
   splash, and `!PlatformConfig.isComplete` shows the Direction misconfigured page. Keep `SplashView`'s behaviour 1:1:
   read `Ryft/App/SplashView.swift` (when it shows "waiting", after which delay, its accessibility, its transition and
   the launch barrier/signpost). Flag-off: unchanged. Make sure the Direction launch overlay
   (`LaunchHost.swift`, `DirectionLaunchSequence`) and the splash don't fight: no double logo or jump at hand-off;
   check on the simulator with a cold launch (demo off, no account is fine for `.restoring` → signed out).
3. Sweep: move "AppRootContent restoring or waiting for the account" and "AppRootContent incomplete configuration" to
   Direction. Update the flag-on scan in the sweep test only as far as the change requires.

## Tests
- Flag on → Direction splash for `.restoring` and the first-run wait (with "Checking your account…" when SplashView
  would say it), misconfigured page when the config is incomplete; flag off → the old views (a source or hosted test).
- AX5 German for the three; the misconfigured title and sentence wrap without mid-word breaks.
