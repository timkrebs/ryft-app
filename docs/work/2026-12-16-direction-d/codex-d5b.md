# D5b · Last fixes (lead's gate run + code-reviewer on D4/D5)

First read `codex-common.md` (incl. the Update). Everything is in the tree uncommitted: keep it. The lead already made
`DirectionNutritionScore.swift`/`DirectionNutritionQuality.swift` handle the now-optional Fuel values ("—"); keep that.

1. **Failing test** `DirectionLiveHostedTests.accountSwitchRemovesThePreviousAccountFromEveryTab(tab: .fuel)` line 24:
   `window.node(requestLabel, exactly: true) == nil` fails — in the busy scenario the Coming-soon Fuel page still shows
   the app-wide read status with the request ID (`DirectionReadStatus`). Fuel loads nothing, so it shows no read status
   (no busy/offline/error line, no request ID). Fix the Fuel tab, keep the test.
2. **Should-fix (code-reviewer) · `DirectionLiveRoot.swift` ~103/107/233.** With the legacy Nutrition tab hidden,
   tapping Fuel sets `showsFuel = true` without changing `state.selectedTab`; only `onChange(of: state.selectedTab)`
   clears it, so a deep link or notification that routes to the already-selected tab (e.g. `.today` via
   `DeepLinkRouter`) leaves the user on Fuel. Fix: clear `showsFuel` on every router open too (or keep the Fuel
   selection in `AppState`). Add a hosted test: select Fuel from Today, then the router opens Today → Today shows.
3. **Nit · `DirectionFuel.swift` ~18.** Daily balance stays tappable under Coming soon (opens a second Coming-soon page)
   while meals and tiles are disabled. Disable it like the others; adjust the test near `DirectionLiveHostedTests` ~70
   that relies on it.
4. **Nit · the Plus test** checks that Continue/Restore didn't close the cover immediately after `activate()`. Wait for
   a dismissal window (e.g. `eventually` with a short bound on the test clock / a couple of run-loop turns) before
   asserting it's still presented.

Keep the What's new highlight copy as Figma's ("Log a workout, meal or note from any tab"): it is the frame's text
(owner's 1:1 rule); the lead reports it.

Gate: `make lint` as far as your sandbox goes plus the later checks by hand, `make style`, your typecheck (include the
Direction detail views this time). Finish within 12 minutes.
