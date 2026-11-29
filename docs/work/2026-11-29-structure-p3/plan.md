# P3 — the Nutrition tab's own layout (flag `app.structure_v2`)

Brief: head-architect, 2026-11-29. Structure plan: `../docs/work/2026-11-27-structure/plan.md` (RYFT root). P2 = #155.
One ticket, one PR (`feat/structure-p3`). Codex drafts, ios-lead reviews behaviour and owns the PR.

## Goal
With `app.structure_v2` on, the Nutrition tab (tab 4) shows its own one-scroll day layout built only from data the app
already fetches. With the flag off nothing changes: the tab doesn't exist, and Today's pushed diary (`NutritionView`
without `tabMealEditor`) and Today's Quick log view keep today's code path, views and identifiers.

## Data (no new fields, no new routes)
| Section | Source |
|---|---|
| Day header, meals | `GET /v1/nutrition/daily`, `GET /v1/nutrition/meals` (the diary model, unchanged) |
| Targets | `GET /v1/nutrition/goals` (`targets["energy_kcal" / "protein" / "carbohydrates" / "fat"]`), already used by Settings |
| Week strip | `GET /v1/nutrition/summary?from&to` (one existing range call, already used by 7-day history) |
| Score row | `NutritionDaily.nutritionScore` (full access, as today) |

Left out: net energy (C1, not served); Recent/Favourites (the app has no list route for them, only a favourite toggle).

## Acceptance criteria
1. Flag off: `NutritionView` without `tabMealEditor` renders the old `diary` unchanged (same identifiers, strings).
2. Flag on, signed in with Nutrition: top to bottom, day header (date, previous, next, Today when not today) · intake
   summary (energy vs target, protein/carbs/fat vs target, bars; tap → details with all nutrients) · score row (full
   access) · pending card when a draft exists · meals of the day (Breakfast, Lunch, Dinner, Snacks, and Other only when
   used), each with items, kcal and an add button · quick actions (Log meal, Scan barcode) · week strip (7 days intake
   vs energy target, tap selects the day) · Coaching / 7-day history / Settings links.
3. The add button opens the existing meal editor for that meal type, on the day shown; save/Back returns to the tab on
   that day and the meal shows under its section; the summary, score and week-strip entry for that day update.
4. Editing or deleting a meal updates the summary, the score and the week strip.
5. Switching days fetches at most one daily+meals read (cached as today) and at most one summary call per week window
   (cached); no request loop; goals load once per model (and on pull to refresh).
6. Empty states: no target (values without bars + "Set targets" link to the targets editor), no entries (sections show
   "Nothing logged" + add), Nutrition unavailable (the existing P2 messages, unchanged).
7. Dynamic Type to AX5 (bars and kcal wrap/stack, no truncation of values), VoiceOver: summary reads "Energy, 540 of
   2,200 kilocalories" style values, week days read date + intake + target, order top to bottom; Reduce Motion: no
   animated bars.
8. Strings in en + de in `Localizable.xcstrings` (targeted edits); `make lint` clean.
9. Analytics: none new; the tab already reports `screen_viewed` `nutrition` (#155).
10. Tests: unit (section grouping, kcal per meal, week window + selected-day override, goals mapping, flag-off path),
    one UI test with the flag on through `NutritionSimulatorView`; `UISmoke` unchanged.

## Risks
- Shared files with P4 (Fitness): `Localizable.xcstrings`, `RyftApp.swift`. P3 adds strings only and doesn't touch
  `RyftApp.swift`.
- Codex broke invariants that compiled in #151: review behaviour (AC 1, 3, 4, 5) by reading the code paths, not the diff.
