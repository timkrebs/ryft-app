# Package A review (2026-12-14/15)

Reviewers: security-privacy-reviewer (opus), code-reviewer (sonnet). Both read-only on the uncommitted tree. No blocking
findings. Debugger fixed two test bugs in `DirectionLiveHostedTests` (UIKit-backed controls invisible to `nodes()`; the rig's
account hook read `auth.accountID` once); no app bug.

## Sent back to Codex (fix-up task)
| # | From | Finding | Fix |
|---|---|---|---|
| S1 | security | `DirectionLiveProfile.swift:97`, `DirectionProfileLivePages.swift:162`: usage-analytics switch always shown; the current app shows it only when `Analytics.showsToggle` | Show only when `env.analytics.showsToggle` (same rule as `AnalyticsOptInRow`) |
| S2 | security | `ProfileAccountPresentations.swift:8-9`: the export file is removed only if `isCurrent()` | Always delete the export file on dismiss |
| S3 | security | `DirectionConsentGate.swift:56-58` fixes `showsCrashChoice` once; `DirectionLiveGates.swift:172` checks live → Agree enabled but inert | One source: pass the live value in the input |
| C1 | code | `DirectionLiveProfileSettings.swift:30-33` + `ProfileAccountSettings.swift:30`: second goal tap while saving dropped silently | Ignore taps while saving (rows disabled immediately) or surface the refusal; test two rapid edits |
| C2 | code | Wind-down/wake/notification branches of the preferences setter unreachable from the live UI; wind-down discards the failure and can reorder across an await | Delete the unreachable branches |
| C3 | code | `anUnchangedPreferenceSendsNothing…` can't fail without the diff | Also assert analytics opt-in, crash reporting, `heroNumerals`, planner schedule unchanged |
| C4 | code | Missing tests: failed time-zone write keeps the draft and shows the message | Add |

## Accepted as is (noted in the PR)
- Withdraw also offered on consent to an older policy version (more permissive; fine under Art. 7(3)).
- Flag-off behaviour changes that make things safer: `NotificationSettingsViewModel` ignores another account's prefs, binds the PATCH to the account, clears the failure on switch; `OnboardingTrackerSteps` account guards.
- `DirectionLiveGates.swift:11` renders nothing while `isLeaving` (account hint may be blank for a frame).
