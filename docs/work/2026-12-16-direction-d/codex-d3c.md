# D3c · Review findings on D3 (RYFT Age), code-reviewer

First read `codex-common.md` (incl. the Update). Everything so far is in the tree uncommitted: keep it. Each fix with a
test that fails without it.

1. **BLOCKING · `RyftAgeViewModel.swift` ~250 with `ConsentState.swift` ~170–172.** `canRead` requires
   `namesRyftAge(version)`, which is an exact match on `"2026-12-01"`. D337 says that's the *first* naming version: the
   next policy (every user re-consents through the general gate) would hide Age for everyone with no request and no
   prompt. Fix: accept every policy version from `2026-12-01` on (ISO date compare, as other version gates in
   `ConsentState` do; check `profileBodyVersions` for the house pattern). Restore a test with a later version (the test
   at `RyftAgeViewModelTests.swift` ~146 was changed from "2026-12-17" to "2026-12-01": put a later-version case back).
   Then the `403 consent_required` path (~327–335) is reachable again: add a test for it (policy differs → consent
   review offered; same policy → Age hidden without prompting).
2. **404 hides the row.** Add the missing test: after a bare 404, `DirectionLiveAge.entry(…).visibility == .hidden`
   (the row on Health disappears, not just the presentation).
3. **`APIClient.swift` ~509/~782 (`CodedAgeNotFound`).** A 404 *with an unknown code* now shows the failed card and
   changes the export's entry from `not_served` to `failed` (`DataExport.swift` ~238) and drops the request ID. Per the
   contract only a bare 404 hides; decide: keep "failed" for a coded 404 but carry the request ID (as the Plus variant
   does), keep the export's previous `not_served` for any 404, and test both.
4. **Log suppression (`APIClient.swift` ~759).** Remove `if path != "/v1/age"`: `signpostRoute` already redacts the
   route to `{private}`; keeping the request ID in the error log matches every other route.
5. **Retry-After with no value.** After a 429/503 with no earlier value, "Try again" does nothing until `Retry-After`
   passes and nothing reloads when it ends. Schedule a reload at `retryNotBefore` (through the clock, no wall clock in
   tests) or include it in the load key.
6. **Top-level `not_enough_data` status** hides Age in Direction while the flag-off app shows its collecting state.
   Show Direction's collecting (locked) card for it too, the same as the flag-off app.
7. Rename `RyftAgeTests.theFlagDefaultsOn` (it now checks off).

Gate: `make lint` as far as your sandbox goes plus the later checks by hand, `make style`, your typecheck. Finish
within 12 minutes; report per item.

## Also (security-privacy-reviewer)
8. `RyftAgeViewModel.swift` ~337: after an Age-local 403, `env.consent.refused(.consentRequired, at:)` records an
   account-wide refusal, while `APIClient` keeps a `/v1/age` 403 feature-local (`featureLocalConsentRoutes`). Trace
   whether that now opens the app-wide consent screen. Intended behaviour: offer the existing consent review only when
   the policy differs (contract), never block the rest of the app for an Age-only refusal. Make it so and test it.
9. `RyftAgeViewModel.swift` ~290: capture the demo API before the call (or assert `env.isDemo`) so a demo read can't
   resolve the real API after a suspension.
