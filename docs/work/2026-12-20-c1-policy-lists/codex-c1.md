# Codex task C1: `hydration_action` names privacy 2026-12-22 only, and one test for every policy list

You work in the git worktree `/Users/tim.krebs/Development/Projects/ryft/app/build/wt-c1-policy` (branch
`fix/hydration-policy-2026-12-22`, from `origin/main` 815033ef). Edit only inside this worktree. Do not commit, push
or stash.

## Step 1: read the privacy texts (read-only)
The privacy texts live in the platform repo at `/Users/tim.krebs/Development/Projects/ryft/plattform`. That checkout
is stale and belongs to the owner: never pull, checkout, switch, stash or edit there. You may run
`git -C /Users/tim.krebs/Development/Projects/ryft/plattform fetch origin` and then read only through
`git -C … ls-tree -r --name-only origin/main` and `git -C … show origin/main:<path>`. Also read
`origin/main:docs/API.md` (changelog, D306, D315, D322, D337, D389, D433, and whatever names the policy versions).

Find the published privacy policy texts for the versions **2026-11-28, 2026-12-01, 2026-12-08, 2026-12-17 and
2026-12-22** (English is authoritative; the German text must say the same). Note: per the head architect (19 Dec),
2026-12-22 equals 2026-12-17's §7 and §7a plus one drinks line. If 2026-12-22 isn't on platform `origin/main` yet,
say so and use that rule for its row.

For each version record which of these purposes its text names:
- each analytics event that is in `AnalyticsCatalog.namingPolicyVersions` today (`sync_triggered`, `sync_completed`,
  `quick_log_action`, `meal_photo`, `hydration_action`, `coach_action`, `notification_opened`, `recovery_checkin`,
  `plus`, `onboarding_step_result`);
- crash reports (Sentry);
- sex and weight (profile body: sex, weight, the Apple Health body mass);
- drinks (hydration).

Quote the sentence or bullet that names each purpose, with the file path and section, in your final answer.

## Step 2: the test (write it before the fix)
Add `RyftTests/Analytics/PolicyNamingTableTests.swift` (Swift Testing, like its neighbours). It holds:
- **One table**: a row per published policy version above, each listing the purposes its text names (events, crash
  reports, profile body, drinks). Comment each row with its source: the policy version, file, section.
- **Assert each app-side list equals the table for its purpose**, exactly, in both directions (a version missing from
  a list fails; a version listed for a purpose its text doesn't name fails), with a message naming the purpose and the
  version:
  - `AnalyticsCatalog.namingPolicyVersions[event]` for every event, and the set of keys equals the events the table
    covers (a new gated event without a table column fails);
  - `CrashReportingPolicy.namingPolicyVersions` = rows naming crash reports;
  - `ConsentState.profileBodyVersions` = rows naming sex and weight;
  - drinks: `hydration_action` is the drinks event. There is no separate app-side drinks list today
    (`git grep` confirms; check again). If you find one, assert it too.
- **The current policy version is a row.** The app has no compiled current version: the consent flow uses
  `GET /v1/config` → `privacy_policy_version` (`ConsentState.latestPolicyVersion`). So assert instead:
  - every version that appears in any of the three lists is a row of the table (a new version that someone adds to a
    list without a table row fails);
  - `ConsentState.namesRyftAge` and the other version helpers are untouched (don't test them here).
  If you find a compiled constant that the consent flow sends (grep `Ryft/` for it), assert it is a row as well and
  name it in your answer.
- No wall clock, no time zone, no locale. No `as!`. It must pass SwiftLint/SwiftFormat (`make style`).

## Step 3: red, then the fix, then green
1. Run the new test on `origin/main`'s code (before any fix) and keep the failing lines. It must fail on
   `hydration_action` (listed for 2026-12-17, whose text names no drinks). If the table shows **any other list
   wrong**, STOP: do not change that list; report it with the quoting sentence. Only `hydration_action` may change.
2. The fix: in `Ryft/Analytics/AnalyticsCatalog.swift` set `"hydration_action": ["2026-12-22"]` and correct the doc
   comment above the table (around line 66–72) so that it says which version names what: §7 of 2026-11-28 … 2026-12-17
   names the sync events and the Quick log action; 2026-12-17 adds meal photo, coach, notification opens, the morning
   check-in, Plus and onboarding step results; drinks (hydration_action) are named first in 2026-12-22. Do NOT add
   2026-12-22 to any other list or event (that's a later round).
3. Update the existing tests that pin the old value or rely on `hydration_action` passing under 2026-12-17:
   `git grep -n -E 'hydration_action|hydrationAction|namingPolicyVersions|"2026-12-17"' -- RyftTests`. In particular
   `RyftTests/Analytics/AnalyticsPolicyGateTests.swift` (the pinned table at ~line 44 and the `current` filter at ~59),
   and any hydration test that expects a hydration event to reach the sink under 2026-12-17 (`HydrationScanCoordinatorTests`,
   `HydrationStoreTestSupport`, `HealthKitHydrationSyncTests`). Change a test's expectation only where the old one
   encoded the defect; say which and why. Add one gate test: under consent and policy 2026-12-17 a `hydration_action`
   is dropped; under 2026-12-22 (both consented and in force) it passes; the other 2026-12-17 events still pass under
   2026-12-17.
4. Run, green: the new test, `AnalyticsPolicyGateTests`, `CrashReportingGateTests`, and every test class touched or
   that references `hydrationAction`/`hydration_action`/`namingPolicyVersions`/`profileBodyVersions`.

## How to build and test
Every xcodebuild passes `-derivedDataPath build/DerivedData` (inside this worktree; nothing in
~/Library/Developer/Xcode/DerivedData, nothing in /tmp; scratch goes to `build/scratch/`). Use the simulator
`RYFT C1` (id 0E169660-8796-4749-9225-84EC7A9080F1), e.g.
`xcodebuild build-for-testing -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator,id=0E169660-8796-4749-9225-84EC7A9080F1' -derivedDataPath build/DerivedData RYFT_STRICT_WARNINGS=YES`
then `xcodebuild test-without-building … -only-testing:RyftTests/<Class>`. Pipe output through `grep`/`tail`, not to
/tmp. Run `make lint` and `make style` yourself at the end and report their last lines.

## CI traps (app)
1. Every presentation ends its content with `presentedRoot()`. 2. Every animation goes through the Reduce Motion
helpers. 3. SwiftLint and SwiftFormat apply to tests: no `as!`, no extra blank lines; `make style`. 4. A warning is an
error on CI (`RYFT_STRICT_WARNINGS=YES`). 5. New entitlement keys go on the allow-list. 6. Contract model types compile
in the models-only build (`make lint`). 7. A test that pins a count changes with the feature: search the tests for the
old value. 8. Run the test you wrote. 9. Every user-facing string has English and German. 10. No wall clock in a test.
11. No `navigationDestination(isPresented:)` inside `NavigationStack(path:)`. 12. Both toolchains compile the app
(Swift 6.2/Xcode 26 and Xcode 27). 13. A hosted test that raises the keyboard owns it. 14. No dependence on host time
zone or locale.

## Review classes: before you finish, read your own diff against these and say for each: tested / not applicable, why
1. Consent and withdrawal: consent in force checked when data leaves the phone; withdrawal stops queued and in-flight.
7. Flags, rollouts and config: unknown/absent is off; turning back doesn't reopen what was closed.
9. Numbers come from the head architect: policy versions. Use only the versions named in this brief.
Plus: could any event sent today stop by mistake, or start under a text that doesn't name it?

## Return
- the table (version × purpose) with the quoting source per cell that is "named";
- the red output on origin/main's code (failing lines), then green;
- any other list the table found wrong (and that you did NOT change);
- the files changed and why each existing test changed;
- the last line of `make lint` and `make style`.
