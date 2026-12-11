# RFT-220 · Review log

Round 1: code-reviewer and security-privacy-reviewer on the diff after Codex's follow-up (2026-12-10). Lead's own
review before that (round 0) sent back: deletions held with the flag off, the account export losing meals, the App
Store billing note dropped, the request gate ignoring the method, a build error, a SwiftFormat error.

## Blocking (sent back, round 2)

| # | From | Finding | Decision |
|---|---|---|---|
| B1 | security | The photo AI consent can't be withdrawn: the row is hidden and `POST /v1/me/ai-consent` is gated. | Fix. A withdrawal always stays reachable (Art. 7(3)): decline-only row while a grant is stored; a `declined` post passes the gate. |
| B2 | security | Recognition memory can't be turned off or erased with the flag off. | Fix. The card stays in a turn-off/delete-only mode while a setting exists. |
| B3 | security | The Nutrition privacy page (stop weigh-ins, delete glucose, remove goal) is hidden outside the pilot. | Fix. Restore `isSignedIn && !isDemo`; with the pilot off the page offers only removals, no opt-ins. |
| B4 | both | A deleted manual night is held while `activities.manual` is off (`permits`, `enabled`, `startReplay`). | Fix. Any tombstone is an erasure. |
| B5 | code | `$uploadFeature` wraps callbacks, so the rescore run's core requests (`/v1/days`, `/v1/sync`, `/v1/me`, `/v1/config`) are checked against an off feature and cancelled. | Fix. Scope the task-local to the feature's own API call, or map the feature's own routes in `FeatureRoute` and drop the fallback. |

## Should fix (sent back, round 2)

| # | From | Finding | Decision |
|---|---|---|---|
| S1 | code | `.today` links (widget, push taps) now close Quick log and Profile and pop Today. | Fix. Reset only for a link rewritten from an off feature, and respect `holdsProfile`. |
| S2 | code | A CSV opened while signed out is dropped (compiled default off), even for accounts the server enables. | Fix. Keep the signed-out wait; `receive` drops it after sign-in if the account's flag is off. |
| S3 | both | No billing note in Demo data with Plus off, though Delete account deletes the real account. | Fix. Demo keeps the general note. |
| S4 | code | `NutritionMealOutbox.pending` fetches and decodes on every read, including view bodies. | Fix. Cache it, invalidated by `revision`. |
| S5 | security | The automatic meal resend checks consent only at start. | Fix. Consent gate (`.nutritionDiary`) inside the per-attempt check. |
| S6 | security (nit) | `nutritionPilotAccount` pairs `auth.accountID` with the flag store's possibly older account. | Fix. Use the flag store's account. |
| S7 | security (nit) | With hydration off, removing RYFT's water samples from Apple Health is held. | Fix. A removal is an erasure. |
| S8 | code (nit) | Reasons come from the score's target while the zone can come from the brief's. | Fix. Reasons only when the zone is the score's. |
| S9 | code (nit) | "Why this target" vs "Warum dieser Zielbereich?". | Fix. No question mark in either. |
| S10 | code (nit) | Two catalog keys no longer used. | Fix if nothing references them (surgical removal). |
| S11 | code (nit) | `TrackerPickerView`'s Continue waits on a network refresh during the first run. | Fix. Never block the first run on the network. |
| S12 | code | Untested: `TrainImportUploader` hold/resume, night deletion, the automatic resume wiring, `APIClient` with `allowsFeature`. | Fix. Tests for each. |

## Round 2 (re-verification after the fixes)

- Both reviewers: every finding above fixed. Security: every consent given for an off feature can be withdrawn in the
  app, and all of a user's data for an off feature can be erased. The request gate lets only a decline through.
- Code review, one new should-fix: a sticker scanned while signed out was rewritten with the signed-out (compiled)
  flags and lost. Lead fix: `DeepLinkRouter.open` keeps the raw link pending while signed out, and `route` checks the
  account's flag when it opens (`BetaScopeTests.aStickerScannedSignedOutWaitsForTheAccountsFlag`).
- Partly: S10's check is a scratch script, not a test (the strings lint covers the catalog); S11 skips the direct
  connection step while the provider list is still loading (nit, accepted: the connection is off for the beta).
- Gate run, lead fixes: every DEBUG UI-test launch crashed on `TrainStore.swift:70` (the store opened before
  `AuthService.shared`), because the environment read `FlagStore.shared.launchFlags` too early. It now parses the
  launch argument directly (`FlagStore.launchValues`). Two recognition-memory repository tests turn learning on and
  now opt into the photo log. A deprecated `withValue` overload in `TrainImportUploader` failed the strict build.

## Open for the platform

- Security: if the platform answers a meal-photo consent *decline* with `404` while recognition is off for the
  account, the withdrawal does nothing. The platform must accept a decline whatever the flag says. Duplicate-key
  bodies are a theoretical gap on the client gate; the platform must refuse a grant while recognition is off.

## Not changed

- `CLAUDE.md` says English only, while the catalog, `lint-strings.py` and the brief require German. We follow the
  lint and the brief. The owner or the head architect should correct `CLAUDE.md`.
- The photo-discard retry queue lives in memory for the session (pre-existing); not widened here.

## Round 3 (2026-12-10, after the device test): nightly UI tests

- Code review of `0329c4a8`: no blocking findings.
  - Fixed: `testNoRowWithTheBetaFlags` checked absence too early (a bare `.exists`, and a 3 s wait started before
    Today rendered). It now waits for `today.tile.strain` and then for 10 s of absence on both tabs.
  - Open (pre-existing, not in the beta scope): a provider page goes blank when its provider leaves `providers`
    after a disconnect without an accepting offer. Follow-up: pop the route or keep the last row, with a fixture
    for it.
- `DirectConnectionsUITests.testProviderStatusAndExplicitDisconnect` was red on the nightly run because of an app bug,
  not timing: the pushed provider page kept a stale `loading`, so Connect stayed disabled after a disconnect.
  Before the fix it passed 2 of 4 runs; after it, 6 of 6.

## Round r1 (2026-12-11): the head architect's Codex review, 12 findings

All twelve fixed (plan.md → "Fix round r1"). Lead verification sent back before review: F1 also stopped the user's
own Cancel/Close from discarding (restored); two strict-build errors in tests; a `ScoringLedgerTests` case that
expected pages to keep leaving after sign-out (now: nothing leaves once the account is gone, class 3).

Code and security reviews, two passes each (A+B, then C+D plus re-verify). No blocking finding. Sent back and fixed:

| From | Finding | Decision |
|---|---|---|
| code | Meals saved with a stale policy were stored without a grant and never replayed. | Bind the grant unless consent is required or a withdrawal is held. |
| code | Try again with a stale policy needed two taps. | Revalidate first. |
| code | A gate closing during a weigh-in wait read as "declined"; an account switch too. | `HeldAtGate`; `CancellationError`. |
| code | The privacy removals said nothing offline. | Offline line, reload on reconnect. |
| security | An unresolved withdrawal let a saved import replay when the server still showed the grant. | `TrainImportUploader.consentWithdrawn()` on both withdrawal paths. |
| security | Try again could bind an import while `train.import` is off. | Rebind only with the flag on. |
| both | A late 2xx after a withdrawal left an accepted meal pending. | Remove the entry when its request ID matches. |
| code | Delete anyway had no decided state; a cancelled lookup showed as a failure; no message for the waiting state. | Fixed, with tests. |
| code | The Garmin page hid a connection that came back. | The live row wins; only the pending footer stays. |
| security | A sticker lookup 404 deferred forever; `stopWriting` didn't verify its save. | 404 with the flag on = gone; 404 with it off keeps the decision with an honest line (the platform answers 404 for every hydration read while off). The save is verified. |
| security | The App Attest renewal task inherited the lookup task-local; a signed-out link could outlive an account change. | Cleared. |

Accepted, unchanged: Discard stays disabled during a 429/503 wait after a dispatch; Delete recovery profile shows
even when none exists; the Apple Health opt-out's analytics source stays `settings`.

Open for the platform: `docs/API_REQUESTS.md` → "Erasing a sticker while hydration is off": while off, the tag GET is
404, so a conflicted offline deletion can only finish when stickers are back. A recognition draft left by a rollout
expires after 24 h (`API.md`), so the rollout teardown leaves nothing lasting.
