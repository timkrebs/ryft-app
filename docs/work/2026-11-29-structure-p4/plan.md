# P4 — the Fitness tab's sections from the C1 contract (D304)

Brief: head-architect, 2026-11-29. Structure plan: `../docs/work/2026-11-27-structure/plan.md` (RYFT root).
Contract: `../plattform/docs/API.md` → "Fitness fields: training load, net energy and tiles (D304; not served yet)",
`DayDetail.muscles` (platform PR #264, merged 2026-11-27). Server PRs #268, #269, #271 serve the fields later; today
the server sends none of them.

## Goal
Behind `app.structure_v2`, the Fitness tab shows, top to bottom: Strain today (unchanged) · Training load · Cardio
fitness · Muscles · Workouts (the existing Train section and Activities). Each new section appears only when its
data is present. With the flag off, nothing changes.

## One ticket, one PR (`feat/structure-p4`)
Owner: Codex (draft, one run), then ios-lead (review and fixes). Reviewer: code-reviewer (one pass).

Acceptance criteria (each one is a test):
1. Today's responses decode exactly as before. `day_detail.json`, `days.json`, `day_unscored.json` and the cached rows
   all decode, with every new field `nil`.
2. The API.md examples decode, as fixtures: the scored day, the new account and the muscles.
3. An unknown `state` (load or freshness), or a malformed `training_load`, never fails a day's decode. The day still
   decodes, and only the affected part is missing.
4. A cache round-trip (`WireCoding`) keeps the new fields.
5. Sections:
   - Training load shows when `training_load` is present. When a part has `state` null and `days_with_data` < 21,
     it shows "building your baseline", never a ratio.
   - Cardio fitness shows when `vo2max` or `hrr_bpm` is present, and each tile hides on its own.
   - Muscles shows when `muscles` is non-empty.
6. Flag off: `StrainPage` shows none of the new sections, and the identifiers and the Strain title are unchanged.
7. A UI test with the flag on, in demo mode, finds the three sections. The smoke test is unchanged.
8. English and German strings, Dynamic Type up to AX5, VoiceOver labels and values on every tile and row, and no
   animation without Reduce Motion handling.

Out of scope:
- Net energy (`DailyScore.energy`, `DayEnergy`): P3 (Nutrition) owns it.
- Active time (`active_min`): decoded, not shown, because the brief's target lists no tile for it.
- The 28-day load chart (needs `GET /v1/days` ranges in the Fitness model): a later step.

## Risks
- `Models.swift` and `Localizable.xcstrings` are shared with P3, which runs in parallel. Keep the edits small and
  additive, and keep the catalog diff to tens of lines.
- One xcodebuild at a time on this Mac: check `pgrep` and CI before each build.
