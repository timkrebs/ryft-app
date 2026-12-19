# D3b · Failures from the lead's simulator run after D3 (do these first, then D2c)

First read `codex-common.md` (incl. the Update: no simulator for you). Everything so far is in the tree uncommitted:
keep it. The strict build passes. The lead already fixed one D3 bug: `DirectionLiveAge` overrode
`directionProfileEntry` with `.top` on every render (16 Profile tests timed out); it now uses
`.transformEnvironment` and only sets `.path([.body])` while the birth-year jump is pending. Keep that.

Failures (serial run):
1. `DirectionStringTableTests` "Every localized use in Ryft/Direction/ …" — 11 problems, e.g.
   `Ryft/Direction/Screens/Details/RyftAge/DirectionRyftAge.swift:96/101/104: Text(verbatim:) outside the Debug controls,
   the specimen and a #Preview`. Use `Text(String(…))` like the rest of Direction (search the file for every
   `Text(verbatim:` you added, in all files you touched).
2. `DirectionLiveSourceTests.liveViewsStoreOnlyPresentationStateAndAccountScopedFormDrafts()` line 77:
   `Ryft/DirectionLive/DirectionLiveAge.swift stores ["opensBirthYear", "showsMethod", "retry"]`, allowed `[]`. Read the
   test's rule; D2b solved the same thing for `DirectionLiveProfileBody` by moving state into the model and allowing
   only a sheet's presentation state. Do the same: the method sheet's `showsMethod` may be allowed as presentation
   state only if the test's rule permits it (extend the allow-list for this file with a one-line reason, as D2b did);
   move `retry` into `RyftAgeViewModel` (e.g. a `retry()` that bumps its own key) and derive `opensBirthYear` from
   app state (`state.showsProfile` + a one-shot request on `AppState`/`ScreenModels`), or justify it as presentation.
3. `DirectionLiveProfileHostedTests.privacyRowsAndTogglesAreLocalizedAndHave44PointTargets(language: "de")` line 239:
   `consent.actionNames.contains(String(localized: "Withdraw consent", locale: Locale(identifier: "de")))` fails — the
   VoiceOver action on "Health data processing" (D2b) isn't named in German. Make the action's name follow the
   page's locale (the title is `Text("Withdraw consent")` from the main table; build it with the environment locale or
   pass a `String(localized:locale:)`).

Then do `codex-d2c.md` (review findings on D2) in the same task.

Gate: `make lint` as far as your sandbox goes plus the later checks by hand (`check-rounding`, the strings checks),
`make style`, your typecheck. Finish within 15 minutes; report per item.
