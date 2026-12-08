# Figma slice C: Today's first screenful (`t1`, C1–C5)

Brief: ios-lead, 2026-12-08. Source: `docs/work/2026-12-03-figma-handover/audit-2.md` § 2 C, § 4 (C-1 to C-5),
`r2/compare/t1.md`. Branch `figma/today-t1`, one PR. All of it is behind `today.redesign`, which stays **off** by
default. The owner checks it on his phone with the Debug flag override. A later PR turns it on.

## Goal
With the flag on, the stance is visible in the first screenful: a compact orbit, one row of three tiles, then the brief.

## Tickets
| Ticket | Acceptance (flag on) | Review |
| --- | --- | --- |
| C1 Compact hero | Smooth ≈ 236 pt orbit with the numeral and label inside, a solid `.display` numeral when scored, and the score guide reachable as a button. No 7-day readiness change (C-4). Pending and calibrating states work. One spoken summary. No clipping at AX3 | iOS lead |
| C2 One tile row | Three equal `GlowTile`s at ≈ 92 pt with 12 pt gaps, and no strain ruler in the tile. Schlaf leads with `sleep_performance` % as served (C-2). The row becomes a column from the first accessibility size | iOS lead |
| C3 Compact brief | Stance and "Why" on one line. The Train ruler shows 0/7/14/21 with no "so far" caption. Fuel macros on one inline line. Recover as one bedtime row. Confidence flows. Every brief state still renders | iOS lead |
| C4 Status link | Status control centred below the card, 44 pt target, same conditions and sheet as today | iOS lead |
| C5 Check-in due | When `RecoveryStatus.needs_checkin`, a "Check-in" action in the ring's centre opens `CheckinSheet` and replaces the note | iOS lead |
| C6 Landing | Out (C-3: no landing for the beta) | — |

With the flag **off**, Today uses the existing layout. The existing `TodayLayout` and tile tests cover that path.
The new tests cover the compact presentation.

## Constraints
- Slice D (`figma/glass`) rewrites `Card`/`GlowTile`, so they are used as they are and not edited here. The muscle
  map (slice A) and Fitness are out of scope.
- #216 changes `Seams.swift` and decodes `DailyScore.strain_target`, but this slice needs neither. The brief's Train
  band reads `CoachBrief.train.strain_target`, which is already on `main`. #216 also edits `TodayTiles`, `TodayView`
  and `TodayViewModel`. Whichever of the two PRs merges second resolves the conflicts, by merging `origin/main`.
- Strings in EN and DE, with targeted catalog edits only.

## Decisions made while building
- **C5 offers the check-in whenever it is due** (changed in fix round 1, Codex r1 finding 1; the first version showed
  it only on the missing-readiness path). The hero shows "Check in" when the check-in card is `.due` and the sheet
  names the store's wake day. That holds with no score, a pending or empty orbit, and missing HRV or RHR. The action
  fills an empty centre. It sits under the ring below a numeral or the baselines count, and under the import card
  during the first import. The pending copy and any blocker note stay as their own lines. Only the same day's
  `.noReadiness` note is replaced. A tap rechecks the card and the day it was drawn for. Skipped and queued
  check-ins show nothing. The rules live in `TodayCompactHeroContent` and are tested there.
- **Tile titles never share the ⓘ's hit region** (fix round 1, finding 2). The title reserves the guide's full 44 pt
  target plus its 8 pt inset, less the tile padding (`TodayLayout.Compact.tileTitleTrailingInset`). If it can't fit
  even at 0.7 scale, it moves below the guide's row. German coordinate-tap UI tests cover the default size, AX3 and
  AX5 (`TodayCompactTileUITests`).
- **The ring's centre text stops growing at xxLarge.** The ring keeps its size, and at AX3 the label reached the
  inner ring. The tiles and the brief carry the large text, and VoiceOver reads the gauge's value.
- **Captures are dark only.** The app is dark-only (ADR 0016), and light captures came out byte-identical.

## Risks
- The numeral inside the ring at AX3.
- Three tiles about 112 pt wide, which needs the column fallback.
- Conflicts with #216 in the Today files.
