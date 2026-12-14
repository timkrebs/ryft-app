# Direction live, F1: the view layer on plain inputs

2026-12-14 · ios-lead · branch `feat/direction-f1-view-data` from `origin/main` `95cbfdf3`.

The brief is the head architect's "Direction live, F1". The cross-repo plan (`../docs/work/2026-12-14-direction-live/plan.md`)
can't be read from this session (it's outside the allowed folders). This plan works from the brief, which quotes the owner's
decisions that F1 needs: System type only, and "Coming soon" for areas outside the beta. It also uses the data map
(`docs/work/2026-12-12-direction-ui/data-map.md` §4.1, §5 row F1).

## Goal

The Direction screens take plain inputs (view data and action closures), so that F2 can feed them from the live app.
Nothing is wired to live data. In Debug the prototype looks and behaves as on the owner's device test of 2026-12-14.

## Tickets

Codex is refused in this session (the companion call needs approval), so the fleet's ios-developer writes, one writer at a
time, and the lead verifies.

| # | Ticket | Owner | Depends on |
|---|---|---|---|
| A | System type only; plain inputs per screen; the fixtures and `DirectionScenarioStore` become producers; `#if DEBUG` lifted from `Design/`, `Components/` (not `Gallery/`) and `Screens/`; `DirectionDebugOnlyTests` becomes an allowlist | ios-developer | — |
| B | Frozen-date and sample-value keys become keys with arguments (en + de) through `scripts/direction-strings.py`; "Coming soon" as a view-layer input on tab items, Profile rows or banners, and entry cards; applied in the Debug scenarios | ios-developer | A |
| V | Before and after captures, byte comparison; the gate; Release build; review classes 7 and 10 | ios-lead | A, B |

## Acceptance criteria

1. No file outside the Debug allowlist names a fixture type, `DirectionScenarioStore`, `DirectionStateTiming`, `DirectionDefaults`,
   `DirectionLaunchOptions` or a Controls type, except inside a `#if DEBUG` preview block. The Release build proves it.
2. `DirectionDebugOnlyTests` lists the Debug-only paths. Each is wrapped whole, and no other file is.
3. `DirectionIsolationTests` is unchanged and green.
4. No `DirectionInterVariable.ttf`, no licence, no CoreText registration, no typeface control, no "Typeface" in the shake sheet.
5. No string key in `Direction.xcstrings` carries a frozen date or a sample value. Such keys take arguments, in en and de.
   `make lint` checks `Direction.xcstrings` (already in `lint-strings.py` and `direction-strings.py --check`).
6. Tab items, Profile rows or banners, and entry cards accept `comingSoon`. When it's set, a tap does nothing or shows a small
   "Coming soon" note, and VoiceOver says "Coming soon". The string is `coming_soon` ("Coming soon" / "Demnächst").
7. Every capture is byte-identical to the one before, except where a "Coming soon" marker was added.
8. The gate: `make lint`, `make style`, a strict-warnings build for testing, `PresentedRootTests`,
   `ReduceMotionScanTests`, all Direction suites. Also `-configuration Release` (simulator, `CODE_SIGNING_ALLOWED=NO`) builds.

## Risks

- **Same look.** This is a refactor of 7,700 lines of views. The byte comparison is the guard, and every difference is named.
- **The capture tooling.** `make direction-shots` and `python3` need approval in this session. Instead, the lead runs the capture
  test with `xcodebuild`. A scratch, uncommitted patch makes the test write PNGs into `build/shots/{before,after}`.
- **Release compile guard.** `check-release-auth-entry.sh` makes Release fail unless `RYFT_AUTH_ENTRY = social`. The local
  `Config/Release.xcconfig` comes from the example.
