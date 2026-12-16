# Package S: pull to refresh and automatic freshness (Direction)

Brief: head architect, 2026-12-15 (owner: "wenn der Nutzer den Bildschirm nach unten zieht, automatisch aktualisieren und
den automatischen Sync verbessern"; the sync should feel calm and continuous). Base `659f454f` (#243). Worktree
`.worktrees/direction-s`, branch `feat/direction-s`, uncommitted until the owner's device test.

Timeline and gaps: `timeline.md`.

## Tickets (one PR after the device test; Codex implements, the lead verifies)

| # | What | Gaps | Files | Acceptance (tests on `TestClock`) |
|---|---|---|---|---|
| S1 | Sync freshness | G1, G2, G3, G7 | `Health/HealthKitManager.swift`, `Sync/HomeSyncModel.swift`, `Sync/` (a small follow-up + `SyncLog`), `App/RyftApp.swift` call sites | resting HR + respiratory rate observed `.immediate`; a foreground ≤ 5 min after a background upload with days pending runs the home sync and re-reads after `current`; after a cut-off, status reads at 5/15/45 s then stop, foreground only, cancelled on background/account switch; each trigger logs a public reason code; flag-off behaviour pinned |
| S2 | Direction pull + status line | G4, G5, G6 | `Direction/` (pull detector, status line, numeric transitions), `DirectionLive/` (refresh action per screen, status mapping, catch-up rule) | pull → sync → screen reads in order; rapid pulls one upload; offline ends at once with the offline line; 0.4 s / 0.6 s timing; Reduce Motion static; VoiceOver announces only a finished sync with new data; banner only for real catch-up; EN + DE |

## Decisions

- **Custom pull, not `.refreshable`.** The system control draws UIKit's spinner, which can't take Direction's style or
  stand still under Reduce Motion, and it would be a second spinner beside the status line (design rule 2). The pull is
  detected with `onScrollGeometryChange` + `onScrollPhaseChange` (iOS 18); the status line is the only indicator, and an
  accessibility action "Refresh" gives VoiceOver the same path.
- **The pull runs the flag-off path** (`ScreenModels.pullToRefresh()` → `HomeSyncModel.sync(.homescreenPullToRefresh)`),
  so coalescing, the analytics events and the consent gates in `SyncService` are the existing ones.
- **"Up to date" comes from `SyncIndicatorState.upToDate`**, which needs a `current` status after the newest upload.
- **G2 reuses the home pipeline** (anchored read sends nothing, `stillScoring` waits) rather than a second poller; G3's
  follow-up is the only new wait and is bounded (3 reads).
- **One indicator: the banner (owner, 2026-12-15 19:10, overrides Figma `137:1033` here).** The status line above the
  title is removed; `DirectionLiveSyncLine.merge` folds the routine line and a real catch-up into one state (offline and
  error first, then catch-up, then updating; idle = no banner), and that merged state goes through the 0.4 s / 0.6 s
  presenter, so the banner changes state in place. `DirectionSyncBannerSlot` is the only place that draws it. The
  prototype's own Figma status lines (calibrating, fixtures) are left as they were.

## Risks

- Shared code (`HomeSyncModel`, `HealthKitManager`) changes the flag-off app too: G1–G3 are fixes there as well; tests
  pin that the flag-off pull and foreground keep their order and their events.
- Two more observed types wake the app more often; both are daily or nightly summaries.
