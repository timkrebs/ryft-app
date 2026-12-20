# C1: stopped at the brief's stop rule (ios-lead, 2026-12-20)

Worktree `app/build/wt-c1-policy`, branch `fix/hydration-policy-2026-12-22` from `origin/main` 815033ef. Nothing
committed or pushed. Uncommitted: `RyftTests/Analytics/PolicyNamingTableTests.swift` (Codex, 81 lines) and this folder.
No production line changed.

## Sources
Platform `origin/main` c1ca7537 (2026-12-20 17:11): `web/content/legal/{en,de}/privacy/<version>.mdx`. Verbatim §7 and
§7a for 12-17 (en, de) and §7 for 12-08 are in `build/scratch/c1-sources.md` (git-ignored). 2026-12-22 is not on
platform `main`; it is on `origin/legal/publish-2026-12-22` and `origin/legal/privacy-import-hydration`. Its row uses
the head architect's rule (12-17 §7 and §7a plus one drinks line).

## The table (from the texts)
| Purpose | 11-28 | 12-01 | 12-08 | 12-17 | 12-22 |
|---|---|---|---|---|---|
| sync_triggered, sync_completed (§7 "for each sync …") | ✓ | ✓ | ✓ | ✓ | ✓ |
| quick_log_action (§7 "which action you chose in Quick log") | ✓ | ✓ | ✓ | ✓ | ✓ |
| notification_opened, recovery_checkin, plus, onboarding_step_result (§7) | – | – | – | ✓ | ✓ |
| meal_photo | – | – | – | **–** | – |
| coach_action | – | – | – | **–** | – |
| hydration_action / drinks | – | – | – | **–** | ✓ |
| crash reports (§7a) | – | – | ✓ | ✓ | ✓ |
| sex and weight (§3) | ✓ | ✓ | ✓ | ✓ | §3 not checked |

## What the table found wrong on `origin/main`
1. `hydration_action: ["2026-12-17"]`: the brief's defect. Confirmed.
2. **`meal_photo: ["2026-12-17"]` and `coach_action: ["2026-12-17"]`**: neither the English nor the German §7 of
   2026-12-17 names a meal-photo or coach event. API.md 2026-12-10 (D433): "Privacy 2026-12-17 narrowed to the beta's
   scope … no longer covers the daily coach brief …, meal photos …, hydration". Same defect as 1. Call sites:
   `MealPhotoFlowModel.swift:333`, `MealPhotoReviewModel.swift:335,374,381,385`, `BriefCard.swift:212`,
   `CoachRow.swift:61`, `AthleteStatusStore.swift:299`, `CoachBriefModel.swift:132`.
3. **Four food-logging events are not gated at all**: `nutrition_search_completed`, `nutrition_food_opened`,
   `nutrition_food_logged` and `nutrition_diary_reopened` pass under every version. 12-08 §7 names them ("for food
   logging: …"); 12-17 §7 has no food-logging line. Call sites: `NutritionFoodPicker.swift:450`,
   `NutritionLogContext.swift:18,56`, `NutritionMealEditor.swift:96`. Whether a 12-17 user can reach them is not checked.

The brief says to stop before changing any list other than hydration. The test can't pass with only the hydration fix,
so I left all three cases alone.

## Decisions the head architect needs
- **A.** Fix 2 and 3 as well? Proposed: `meal_photo` and `coach_action` get `[]`. As listed today they would come back
  with the version that names them. The four nutrition events get the versions that name them (11-28/12-01 to be read,
  12-08). Every change to what leaves the phone is your call.
- **B.** The 2026-12-22 row against "don't add 12-22 to any other list". Exact equality fails for 12-22 on every event
  that the text names, because those events don't list 12-22 yet. Proposed: mark the row "published, not in force".
  For that row the test checks only "listed ⇒ named". U3 flips the row and adds the versions in one commit.
- **C.** There is no compiled "current policy version". The consent flow uses `GET /v1/config` →
  `privacy_policy_version`. Proposed substitute: every version in any list must be a row of the table. That test is
  written and passes.

## Not done
- The red run on the simulator. Codex's sandbox had no CoreSimulator and no GitHub DNS. Its red run (12 issues,
  `build/scratch/policy-red.log`) was a SwiftPM harness with the three lists copied verbatim from 815033ef, not the
  Xcode test.
- No fix, gate, review, push or PR.
