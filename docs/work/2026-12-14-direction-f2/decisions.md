# Direction F2, live root decisions

2026-12-14 · `feat/direction-f2-live-root`

- **One app, one launch latch.** In Debug, `-RyftDirection` wins, followed by `-RyftFlagsOff` / `-RyftFlags`
  and the saved Developer flags override. Then the capture rule turns Direction on for `-Direction…` arguments
  and keeps the current app for other non-system arguments. After those Debug checks, use the account's cached
  `app.design_direction` value or the build default (on in Debug, off in Release). A config refresh, account switch
  or Demo data switch leaves the latch in place. Both roots share the app environment and scene handlers. Direction
  uses the light scheme and skips the Nocturne launch overlay. The system launch colour stays `Background`.
- **State follows the current account.** Signed out → restoring → busy → offline → sync or page error → loading →
  no device → calibrating → empty → ready. Restoration uses the shared splash. A current-account 429 or 503 with
  `Retry-After` supplies the countdown and live request ID on every tab. The cached data label uses `AppState.staleSince`.
  Only an explicit “Just my iPhone” selection gives the no-device state. An empty selection keeps the device screens.
- **Navigation uses `AppState.selectedTab`.** Today ↔ Today, Train ↔ Strain, Health ↔ Insights and Fuel ↔ Nutrition.
  Sleep falls back to Direction Today, Profile opens Direction's profile route, and links to unwired details open
  their tab. The current app's feature visibility governs which tabs can be selected.
- **Reuse the current presenters.** Until W1, Direction sign-in opens the existing Welcome, and the shared root
  presents the existing `OnboardingCoordinator` gates, permission primers and notification pre-prompt. Until W4,
  Quick Add and the existing workout entry points use the current Start Workout and live session presentations.
- **Unwired screens say “Not connected yet”.** The notice is available in English and German and has a combined
  VoiceOver label. Fuel, Nutrition, RYFT Plus, Ryft Age and Garmin retain their Coming soon markers. The live shell
  uses real status and dates. The sample values stay in previews and Debug fixture scenarios.
- **Retired prototype entry.** `DirectionHostApp`, the network tripwire, the inert background handlers and the
  stored `direction.prototype` and `direction.onboarded` choices are gone. Debug scenario arguments still open the
  fixture root with shake controls. Profile → Developer → flags controls the next launch.
- **F1 follow-ups.** The Debug-only scan catches view files wrapped whole, even with an import outside the wrap.
  The allowlist covers `Launch/` as a folder. The write scan follows the remaining system app icon writer to its
  button action, and a separate scan forbids `UserDefaults` throughout the Direction view layer.
- **PR CI.** The iOS PR workflow has no Release build. Adding a Release build is a separate CI change.
