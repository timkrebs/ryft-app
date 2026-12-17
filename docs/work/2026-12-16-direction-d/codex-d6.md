# D6 · Capture tests for Age, Fuel, Plus and the What's new sheet (test-only)

First read `codex-common.md` (incl. the Update). Test code only; no app change.

Add one opt-in capture test (same pattern as `DirectionLiveProfileResourceTests.capturesLiveProfileD1()` and
`DirectionLiveHostedTests.capturesLivePackageB()`: `@Test(.enabled(if: … RYFT_DIRECTION_LIVE_SHOTS_DIR …))`, language
from `RYFT_SHOT_LANG`, 402 × 874 window, `waitForTransitions` + `settle`, PNG named `<frame>-<lang>.png`) that writes:
- `134-1165` RYFT Age with a served `ok` answer (use an existing Age fixture from `RyftAgeTests`/the API.md example;
  `age.enabled` on), opened from Health;
- `144-2054` RYFT Age loading (hold the `/v1/age` read with `RequestHold`);
- `116-1024` (EN) / `148-1864` (DE) the live Fuel tab (Coming soon);
- `134-1505` the RYFT Plus cover opened from Profile's banner;
- `157-1948` (EN) / `157-2265` (DE) the What's new sheet: render `DirectionWhatsNewSheet` with the live input over the
  live Today the way the shell would (`showsWhatsNew: true` in a test-only shell state, or present the sheet view
  directly with `directionPresented()`), without changing `DirectionLiveRoot`.
Put it in `RyftTests/Direction/DirectionLiveAgeTests.swift` or a new `DirectionPackageDShotsTests.swift`. Make sure it
compiles in the strict typecheck. Finish within 10 minutes.
