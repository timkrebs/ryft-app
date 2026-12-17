# Direction live, package C: Train, active workout, check-in, journal, no-device Today (W4 + W5)

2026-12-15 · ios-lead · branch `feat/direction-c` from `origin/main` `b1434035` · uncommitted until the owner's device
test.

## Goal

With `app.design_direction` on, Train, the active workout, the morning check-in, the journal and the no-device Today
work on the user's real data through the existing models and outboxes, 1:1 with their Figma frames. Flag off: unchanged.

## Tickets (Codex writes, the lead verifies; one writer at a time)

| # | Ticket | Frames | Acceptance |
|---|---|---|---|
| 0 | Figma reads | 176:*, 178:*, 226:*, 231:*, 232:*, 236:3031, 238:2528, 242:*; taps for the Train frames | Every frame has TSX, PNG, notes and interactions; `frames.md` and `calls.md` (C1…C120) updated; `figma/package-c-frames.md` is the build spec |
| 1 | W4 read side: Train tab, Train Load, Muscle groups, Select activity, Profile · Training | 116:770, 148:1774, 133:956, 137:1205, 144:1690, 133:1101, 133:1278, 144:2197, 144:3009, 144:2815, 138:1338 | Same input → same numbers as flag-off Train; honest states (3.1); EN/DE; account switch; day rollover |
| 2 | W4 active workout over `SessionController` | 176:1897, 176:2001, 176:2118, 176:2200, 176:2324, 226:*, 231:*, 232:* | Start from Quick Add and from the App Intent; Live Activity; sets through `TrainStore`/`TrainSyncService` (offline queue, relaunch); finish shows on Train |
| 3 | W5: check-in, journal, no-device Today, Add sleep; B nits; `recovery_missing` | 139:1231, 139:1318, 139:1376, 139:1468, 139:1547, 139:1636, 178:1985, 178:2064, 242:*, 138:1374, 236:3031 (copy) | 5 steps ↔ 1–10 (2,4,6,8,10; nearest step on read); soreness bool; consent gate; journal on `JournalStore`; Add sleep local and says so; `recovery_missing` decodes and shows "no night" in Recovery detail and flag-off Today |
| 4 | Gate, captures, review | all | lint, style, strict build, touched classes, scan tests; Figma-vs-simulator EN/DE |

## Decisions

- **Check-in read-back tie:** a stored odd value lies between two steps; it reads back as the lower step (3 → step 2,
  i.e. 4 is not claimed). Values 1 and 2 read as step 1. This never overstates what was stored.
- **Soreness read-back:** `true` reads back as "a little" (the lower of the two levels that write `true`).
- **Today frames are out of scope:** `176:2404` (workout running on Today), `178:2156` (journal prompt on Today),
  `236:3031`/`238:2528` (Today without a night) touch `Ryft/Direction/Screens/Today/*`, which round 4 owns. They go to the
  head architect's next brief.

## Risks

Shared files with the parallel worktrees: `DirectionAppShell.swift`, `DirectionRoute.swift`, `Direction.xcstrings`,
`figma/frames.md`, `figma/calls.md` (package C numbers its calls C1… to avoid collisions).
