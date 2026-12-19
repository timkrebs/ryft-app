# Package U, tier 1 · plan (2026-12-17)

Brief: Package U of the beta launch (RFT-227), scope row 9. Gate G2 (2026-12-21): the old-look list holds tier 2 and 3
only. Owner's decision D3: every missing screen is built 1:1 from its frame in `Missing screens` (`226:2126`); no frame,
no build.

Base: `feat/direction-u1` in `.worktrees/direction-u1`, stacked on `origin/feat/direction-c` (`84f85254`, PR #252,
not merged yet; C owns the workout screens). Uncommitted until the owner's device test.

## What C already did
C built every tier-1 workout screen from these frames and compared most of them (`../2026-12-15-direction-c/r5-compare.md`),
but with PNGs taken before its fixes, and it left "fresh EN/DE captures" to the lead. C never compared N3 (Add exercise,
five variants) or N16, and nobody has read N15's four frames.

## Tickets

| # | Ticket | Owner | Acceptance |
|---|---|---|---|
| U1-0 | Old-look sweep test | Codex | `DirectionOldLookSweepTests` lists every route (tab, push, sheet, cover, deep link, quick action, notification tap, gate) that resolves to an old-look view with the flag on: the route, the view type and the N-number. It is exhaustive over the route enums: a new case fails until it's listed. It scans `Ryft/Direction*` and the direction branches of the root for constructed old-look screens. It fails when an old view is used where a Direction view exists. Its list equals `old-look.md`. |
| U1-1 | N15 sync banner 1:1 with `236:2402/2560/2717/2872` | Codex | Four variants match their frames in EN and DE; the 0.4 s / 0.6 s timing and the `banner` motion stay as S built them; VoiceOver unchanged. |
| U1-2 | N16 Today · No night 1:1 with `236:3031`, `238:2528` | Codex | Recovery without a score is a plain white card (no tint, no pill, no bars); the copy is §0.3's; Sleep says "No sleep recorded" with "Add sleep"; after the check-in, the estimate as drawn. |
| U1-3 | Workout tier 1 (N1, N2, N3, N5, N9, N10) checked with fresh captures, fixed where they differ | Codex | Each frame and variant compared in EN and DE after the fixes; every prototype tap of the frame works; the app's keypad stays (N9). |

U1-1 to U1-3 touch separate files but share the worktree's one DerivedData (disk: 51 GB free), so they run one after
the other.

## Risks
- C's PR #252 is red on CI (`Build, unit tests, UI smoke`). Stacking means its fixes must be merged in later.
- C and main both move: merge `origin/feat/direction-c` (or `main` after C merges) before the commit.
- The N-numbers past N17 aren't in this repo; the sweep test names the frame where one exists in `226:2126`.
