# Review, round 3 (lead verification, 2026-12-15)

## Lead fixes on Codex output
- F3: the skeleton only replaces the tracker Today layout (`data.hasTracker`); a no-device Today keeps its own page.
- F4: Codex changed the flag-off `TodayPresentation.decide` (pending night → tiles from `prior.last` instead of the last
  day with a readiness). Reverted: the flag-off Today stays as it is until cutover. The same rule now lives in
  Direction only (`DirectionLiveMeasurements.lastScoredTiles`).

- F2: About you seeded its draft once from the coordinator's user, still account A's at the switch; B saw A's birth year
  (class 3, caught by `switchingAccountsDiscardsTheOpenAboutYouDraft`). The draft is now rebuilt when `user.id` changes.
- F2: Codex's job stalled in "verifying" (cancelled); lead fixed its test compile errors (`User.maxHr` is a `let`,
  `User` ambiguous with Supabase, a private `@Observable`, a main-actor default argument) and a raw `.precision`.

## Gate (lead, working tree)
- `make lint`: passes (`Import fold: 1065 golden keys agree`).
- `make style`: `0/1322 files require formatting`.
- Strict build for testing: `** TEST BUILD SUCCEEDED **`, no warnings.
- 16 classes: all pass except two, still open:
  - `DirectionLiveHostedTests/consentChoicesStartUntickedAndReadAsSingleControls(language:)`, German case: labels,
    values, 44 pt and button traits are right in both languages (diagnosed by a file dump); the tap → "Ausgewählt" wait
    times out after 6 s. Not yet diagnosed.
  - `SignedOutOnboardingTests/aboutYou()` (flag-off): passes alone, fails when run in parallel with the hosted tests
    (likely trap 13, keyboard owned by a new About-you weight test). Not yet diagnosed.
- Round 3b (lead, 2026-12-15 afternoon):
  - Consent, German: test bug. `copy()` used `String(localized:table:locale:)`, which returns the process's English
    for these keys, so the German case had 8 issues (lines 292–298 plus the "Ausgewählt" wait). It now reads
    `Bundle.main.localizedString(…, localizations: [locale.language])`. Both cases pass. The product was right, so this
    doesn't change the device build.
  - `SignedOutOnboardingTests/aboutYou()`: not trap 13. It fails **alone** too (9.2 s). Its `saved:` preview's `.task`
    calls `saveAboutYou(1990)`, and the year patch now goes through `env.auth.withBoundAccount(sent.binding)`
    (working-tree change). That throws `CancellationError` for a demo binding, and `AppState.preview()` is
    `demoOverride: true`, so the save is silently dropped and the year picker stays. A dump showed this. Proposed test
    fix: build the saved state on a non-demo, signed-in state. Open: is a cancelled save in demo mode intended for
    the flag-off About you? The owner decides.
  - `DirectionLiveCatchUpTests/capturesLiveTodayLoading()` added (env-gated like `capturesLivePackageB`) for `137:1033`.
    Not run yet.
- Not done: side-by-side simulator captures against 132:749, 132:850, 137:1033, 116:494; code-reviewer and
  security-privacy-reviewer for rounds 2 and 3. Stopped at the budget.
