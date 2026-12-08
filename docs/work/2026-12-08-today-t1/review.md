# Review: compact Today (C1–C5)

code-reviewer (read-only), 2026-12-08. No blockers. With the flag off, every path the reviewer traced renders as it
does on `origin/main`. That covers:
- `Shared/OrbitGauge*`: the compact branches apply only to the new `.compact` size;
- `BriefCard`, `BriefRow` and `PillarConfidenceLine`;
- `ScoreGuideButton`, whose default stays `.leading`;
- `CoachBriefPresentation.card(setup:)`;
- `TodayView`.

| # | Finding | Outcome |
| --- | --- | --- |
| 1 | Debug probe code left in the preview and the capture test | Removed (it came from the capture diagnosis) |
| 2 | The C5 condition in `TodayView` is untested | Fixed: moved into `TodayCompactHeroContent.checkinInputs` and tested for the wrong day, skipped, waiting, nil and due |
| 3 | A blocked no-HRV day never shows the check-in in the ring | Kept at first; reversed in fix round 1 (below) |
| 4 | Two new keys have no `comment:` | Fixed in code and in the catalog |
| 5 | Some strings use `String(localized:)` without `bundle:`/`locale:` | Kept: matches the existing Today code. On a device the process language is the app's |
| 6 | The check-in button in the ring shrinks to half at AX5 | Fixed: capped at AX1, with a minimum frame instead of a fixed one |
| 7 | Light previews and captures in a dark-only app | Light captures dropped (they were byte-identical). The light previews went dark in fix round 1: CI's Nocturne gate (`NocturneGateTests`) refuses light previews |

Found in the captures (lead): at AX3, "Tagesform" reached the inner ring. Fixed by capping the centre at xxLarge.

Capture diagnosis (debugger): a window hosted in the unit-test app reports `scenePhase` `.background`, so
`CoachBriefLoading` never read the brief. The capture sets `.environment(\.scenePhase, .active)`. App behaviour is
unchanged: on a device the scene is active.

## Fix round 1 (Codex r1)

| # | Finding | Outcome |
| --- | --- | --- |
| 1 | Due check-ins disappear from the hero when no score is available | Fixed: the action shows whenever the card is due for the wake day, the explanation stays, and a tap rechecks (`TodayCompactTests`) |
| 2 | The score guide intercepts taps on compact tile titles | Fixed: the title reserves the full 44 pt target or reflows (`TodayCompactTests`, `TodayCompactTileUITests` in German at default, AX3, AX5) |
