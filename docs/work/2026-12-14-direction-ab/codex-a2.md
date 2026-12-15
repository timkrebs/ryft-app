# Codex task A2: W7, profile, settings and privacy in Direction, and the account switch

Read `docs/work/2026-12-14-direction-ab/codex-common.md` first; its limits, traps, review classes and gate apply. Task A1
(sign-in and onboarding, see `codex-a1.md`) is already in this working tree, uncommitted: build on it, don't undo it.

## Context
- Under `app.design_direction`, `DirectionLiveRoot` shows `DirectionAppShell` with `DirectionUnwiredContent`. Opening
  Profile today shows "Not connected yet" (`DirectionUnwiredRoute(.profile, …)` in `DirectionAppShell.swift`).
- Direction's Profile views are in `Ryft/Direction/Screens/Profile/` (`DirectionProfile`, `DirectionProfilePage`,
  `DirectionProfileDataPages`, `DirectionProfileResourcePages`, `DirectionAppIconPicker`). Their input is
  `DirectionProfileInput` (`DirectionProfileData` + `Binding<DirectionProfilePreferences>` + app icons). The Debug prototype keeps
  the preferences in memory (`DirectionProfileStore`).
- The current app's owners (data map `docs/work/2026-12-12-direction-ui/data-map.md` §1 "Profile and settings" and §2 Writes):
  `ProfileViewModel` (identity, email, tz, consent text, `reviewConsent`, export via `DataExport`, `logOut`, `deleteAccount`,
  the delete confirmation and its failure path), `BodySettingsEditor` (birth year, sex, weight, max HR, baseline sleep, with
  the named Art. 9 consent for sex and weight and the recompute after a weight change), `AppState.patchUser` for goal and tz
  (through the settings write queue `SettingsWrite`/`SettingsWriteFailure`), `NotificationSettingsViewModel` (categories →
  `PATCH /v1/me/notifications`, permission state), `BedtimePlanner`/`SleepSchedule` (bedtime, wake, wind-down reminder),
  `Settings` (`heroNumerals` etc.), `AnalyticsOptInRow`/`Analytics.setOptIn`, `CrashReportsRow`, `OnboardingCoordinator.withdrawConsent`.

## Do
1. **A live Profile input in `Ryft/DirectionLive/`** (e.g. `DirectionLiveProfile.swift`) built from those models on every
   render, and an app-shell content mode in which the Profile route shows the real `DirectionProfile` while the other tabs stay
   exactly as F2 left them (unwired). Rows that belong to later packages (devices & sync, Apple Health, training, journal,
   Plus, Ryft Age, What's new, how RYFT scores, advanced) keep F2's "Not connected yet"/Coming soon behaviour. Wire: account
   (name, email, time zone, sign-in methods if cheap, log out, delete), body and baselines, goal, notifications, bedtime and
   wake, units and display, privacy and data (consent state and withdrawal, analytics opt-in, crash reports, export,
   deletion), and the privacy policy link. The app icon picker may use `DirectionSystemAppIcons` if trivial.
2. **Inputs must be honest:** a value the account doesn't have yet (no weight, no birth year, learned baseline pending) shows
   the current app's honest state, not a sample number. Change `DirectionProfileData`'s non-optional fields to optionals (or
   add state enums) where needed, and keep the Debug fixtures/previews compiling.
3. **Every control writes through the existing write path.** Replace the in-memory preferences binding, in the live path, with
   one whose setter diffs old vs new and calls **exactly one** existing model method per changed field (no write when nothing
   changed; no write on render). Nothing in `DirectionLive/` calls `APIClient`/`PlatformAPI` directly. Sex and weight go through
   `BodySettingsEditor` with its consent gate; a weight change triggers the same recompute as today. A failed write keeps the
   user's answer visible and shows the existing failure copy (`SettingsWriteFailure`), with retry where today has it.
4. **Log out** calls the same path as today (`ProfileViewModel.logOut` → `AuthService.signOut`, whose `beforeSignOut`
   deregisters push). **Delete account** uses the existing deletion flow with its confirmation and its failure path (today's
   copy). **Export** uses the existing `DataExport` share flow. Sheets end with `presentedRoot()`.
5. **Consent withdrawal (Health data) and the analytics opt-out are reachable from Profile → Privacy and never hidden behind
   any flag** (only `app.design_direction` itself chooses the root; inside Direction no flag may hide them).
6. **Account switch:** switching account A → B with Profile or any of its pages open (and with any A1 gate open) shows nothing
   of A. The Profile view tree is keyed by `AccountBinding(env)` like the shell; drafts live only inside it; nothing in
   `DirectionLive/` caches account values.
7. **Strings:** EN and DE for everything new; reuse existing `Localizable` copy for the consent, delete and export texts by
   resolving it in `DirectionLive/`.

## Tests (each must fail without the change it covers)
- Class 1: Privacy → withdraw calls `OnboardingCoordinator.withdrawConsent` (or today's path) and, with the existing sync test
  doubles, a queued upload does not leave afterwards; sign-out + sign-in keeps it withdrawn. Setting sex/weight without the
  named consent sends nothing.
- Class 3: A → B with Profile and its pages open shows B's values only (derive the input for A, switch, derive again; assert no
  A value, e.g. A's email or weight, appears).
- Class 4: log out deregisters push once; a relaunch (new `PushRegistrar` from persisted state) does not repeat the removal;
  deletion is not re-sent after a relaunch (reuse today's mechanisms and their tests; add a Direction-path test that calls them).
- Class 6: a failed deletion keeps the account signed in and shows the failure; a failed settings write keeps the edited value
  and shows the failure.
- Class 7: withdrawal, analytics opt-out and deletion are present in the live Privacy input with every remote flag absent and
  with every flag off.
- Class 8: no new log, breadcrumb or analytics event with an account ID, email or health route.
- Class 10: German complete; toggles and rows 44 pt; VoiceOver labels name the value (e.g. "Weight, 72 kg").
- The preferences binding: setting an unchanged value writes nothing; changing one field calls one method.
