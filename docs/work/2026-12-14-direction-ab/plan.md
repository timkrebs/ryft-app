# Direction live, package A: the account (W1 + W7)

Branch `feat/direction-ab` in `.worktrees/direction-ab`, from `origin/feat/direction-f2-live-root` (F2, PR #243).
Left uncommitted for the device test (owner, 2026-12-14); package B continues in the same worktree.

## Goal
With `app.design_direction` on, the whole account lifecycle runs in Direction views on the existing services. With it off,
nothing changes.

## Tickets (one Codex task each, in order, same worktree)
| # | Ticket | Owner | Acceptance |
|---|---|---|---|
| A1 | W1 sign-in + onboarding skin over `AuthService` + `OnboardingCoordinator` | Codex | Every gate `AppRootContent` shows has a Direction view under the flag, in the same order, with the same copy; the coordinator's gates decide; no new upload path; the mock flow and `direction.onboarded` are gone; flag off renders the current views (test) |
| A2 | W7 profile, settings, privacy over the existing models | Codex | Every control writes through `BodySettingsEditor`, `NotificationSettingsViewModel`, `SettingsWrite`, `BedtimePlanner`, `ProfileViewModel` (export, log out, delete, consent); nothing in `DirectionLive/` calls `APIClient`; withdrawal and deletion reachable regardless of flags |
| A3 | Tests per review class (1, 3, 4, 6, 7, 8, 10) | Codex, in A1/A2 | Each fails without its fix |
| A4 | Gate + review | lead; code-reviewer, security-privacy-reviewer | `make lint`, `make style`, strict build-for-testing, scan tests, touched classes |

## Risks
- Consent (class 1): Direction must not write sex or weight without the named consent; agree and withdraw only through the coordinator.
- Account switch (class 3): no `@State` holding account values in `DirectionLive/`; the inputs are derived on every render, and the shell is keyed by `AccountBinding`.
- The live preference binding: a `Binding<DirectionProfilePreferences>` whose setter dispatches to many models can drop or double writes. The adapter diffs old against new and calls exactly one model method for each changed field.
