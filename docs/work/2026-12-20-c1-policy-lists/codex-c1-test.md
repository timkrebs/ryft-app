# Codex task C1-b: rewrite the policy table test to the head architect's decisions (test only)

Worktree: `/Users/tim.krebs/Development/Projects/ryft/app/build/wt-c1-policy`. Edit ONLY
`RyftTests/Analytics/PolicyNamingTableTests.swift` (it exists; rewrite it). Do not touch `Ryft/` or any other test in
this task. Don't commit, push or stash. Don't run xcodebuild (your sandbox has no CoreSimulator; the lead runs it).
Scratch goes to `build/scratch/`.

## Read first (read-only)
Platform repo `/Users/tim.krebs/Development/Projects/ryft/plattform`: only `git -C … ls-tree`, `show`, `log`,
`branch -r`; no fetch, pull, checkout or edit.
1. `git -C … ls-tree --name-only origin/main web/content/legal/en/privacy/`: the published versions. Every file there
   is a row (if there are versions before 2026-11-28, they are rows too).
2. 2026-12-22 is not on `origin/main`; it is on `origin/legal/publish-2026-12-22`. Read its §3, §7 and §7a there and
   say whether its text matches the head architect's rule (12-17's §7 and §7a plus one drinks line). Use what the file
   says; if it differs from the rule, report the difference.
3. For every version, §7 (and §3 for sex and weight, §7a for crash reports): which of these it names.

## The purposes (columns)
- Analytics events: `sync_triggered`, `sync_completed`, `quick_log_action`, `meal_photo`, `hydration_action`,
  `coach_action`, `notification_opened`, `recovery_checkin`, `plus`, `onboarding_step_result`, and the four
  food-logging events `nutrition_search_completed`, `nutrition_food_opened`, `nutrition_food_logged`,
  `nutrition_diary_reopened`. Food logging is one purpose for the four. A version names it only if its §7 has the
  food-logging line (2026-12-08: "for food logging: …"). Check 11-28 and 12-01 yourself and quote.
- Crash reports: `CrashReportingPolicy.namingPolicyVersions`.
- Sex and weight: `ConsentState.profileBodyVersions`.
- Drinks: `hydration_action` (no other app-side drinks list exists).

## The test (decisions of the head architect, 20 Dec)
- One table, a row per published version, each row commented with its source file and sections. The comment above the
  table says: the rows equal the files under `web/content/legal/en/privacy/` on platform `main` (plus 2026-12-22 from
  `legal/publish-2026-12-22` until it merges); **a new published version that nobody adds here fails the review, not
  this test.**
- Keep the event enum column set, and assert `Set(AnalyticsCatalog.namingPolicyVersions.keys)` equals all 14 events.
  An event named in no version is still a key, with an empty set (it's always dropped). Comment that.
- For every row **except 2026-12-22**: each app list equals the table for its purpose, in both directions (missing
  fails, extra fails), with the purpose and version in the message.
- **2026-12-22, one way only:** no list may name 2026-12-22 for a purpose its text doesn't name. The purposes it names
  that the lists don't carry yet are one explicit constant in the test, `pendingFor20261222` (a set of purpose names),
  with the comment "U3's commit round empties this". Assert: for each purpose 12-22 names, either the list has
  2026-12-22 or the purpose is in `pendingFor20261222`, and never both (a purpose in pending that the list already
  carries fails, so the constant empties as U3 goes). `hydration_action` is NOT pending: after the fix it lists
  2026-12-22.
- Every version that appears in any app-side list is a row of the table.
- No assertion about a "current policy version" (the app has none compiled; the consent flow uses
  `GET /v1/config` → `privacy_policy_version`). Say so in one comment line.
- Swift Testing, `@MainActor` as now, no wall clock, no locale, no `as!`, lint-clean (no extra blank lines, line length
  ≤ 120).

The test must, against the current `Ryft/` (origin/main), fail on exactly: `hydration_action` (12-17 extra),
`meal_photo` (12-17 extra), `coach_action` (12-17 extra), and the four nutrition events (12-08 missing, plus any earlier
version whose text names food logging). If you expect it to fail on anything else, stop and say why.

## Return
- the version list from `ls-tree`; the table with a quote per "named" cell (short);
- whether 12-22's file matches the rule, and its §3 (does it name sex and weight?);
- the exact failures you expect on origin/main's code.

## Addendum (lead, after your first pass)
Your stop was correct by the letter, but `hydration_action` missing 2026-12-22 on origin/main is expected: the fix adds
it. Proceed and write the test. Expected red on origin/main = your table (hydration 12-17 extra + 12-22 missing;
meal_photo and coach 12-17 extra; the four nutrition events missing as keys / for 11-26, 11-28, 12-01, 12-08).
Rows: all eight versions (2026-10-20, 2026-10-26, 2026-11-26, 2026-11-28, 2026-12-01, 2026-12-08, 2026-12-17,
2026-12-22). Check §3 of 2026-10-20, 10-26 and 11-26 for sex and weight, and §7a/§7 of each for crash reports, and say
in your answer; if any of them names sex and weight or crash reports, the test will fail on it: report that, don't hide it.
12-22's §3 names sex and weight: mark the row so, and put "sex and weight" in `pendingFor20261222` (the list doesn't
carry 12-22 yet), along with the other 12-22 purposes the lists don't carry (everything 12-22 names except drinks).
