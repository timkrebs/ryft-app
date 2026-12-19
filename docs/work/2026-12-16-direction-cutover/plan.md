# Package X (app part): the Direction cutover checklist, the kill switch proven

Brief: head architect, 2026-12-16 (RFT-228, scope row 9). Gate G2 is Monday 2026-12-21: the owner turns
`app.design_direction` on for everyone. Branch `feat/direction-cutover`, one PR, device first (uncommitted until the
owner's iPhone test).

## Findings before the change (origin/main c1d981ff)

- **The cache won.** `FlagStore.init` latched `designDirectionLatched` from the account's cached `GET /v1/config`
  (`config.<account>` in SwiftData). The fresh read ran only after the first frame (`FeatureFlags.run`), and its answer
  was cached for the *next* launch. A flip to off therefore needed two cold launches to take effect, and a phone whose
  last read said on opened Direction once more after the kill switch.
- **The icon was already the Direction wordmark** (#234): `AppIcon`, `AppIconDark` and `AppIconTinted` hold the owner's
  exports (pinned by `AppIconTests`), and `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES` is set for the app
  target's Debug and Release. No change was needed.
- **The launch screen** was `Background` (#0A0C0B, Nocturne).
- **Signed out, there was no fresh read.** `GET /v1/config` needs a session. The old code reached the compiled
  Release default (off) without a signed-in account cache.

D9 (head architect, 2026-12-16): signed out → last known, else Direction

## Tickets (one PR)

| # | Ticket | Owner | Acceptance |
|---|---|---|---|
| X1 | Design read fresh at launch | Codex (lead verifies) | Signed in: wait up to 1.5 s total for session restore and `GET /v1/config`. Use the fresh answer (a missing key is off), then the account cache, then off in Release (the branch default in Debug). Signed-in Demo data skips the request and uses the account cache and signed-in fallback. Signed out, including a restore past the deadline: use the device's last signed-in rollout value if known. Signed out with no known value: open Direction in every build. The Debug direction argument, launch flags, Developer override and harness rule decide immediately. Later answers, account changes and Demo data switches leave the running design latched. |
| X2 | Launch screen Cloud | Codex | `UILaunchScreen.UIColorName` is a new `LaunchCloud` colour (#F2F2F4, no dark variant), equal to `DirectionColor.cloud`; the root's waiting view and the armed launch overlay draw the same colour. Test pins the plist key, the asset and the token. |
| X3 | Version 1.1.0 | lead | `VERSION` 1.0.0 → 1.1.0 (marketing version on the xcodebuild command line; build number stays the UTC build time from `scripts/build-number.sh`). `make release` needs a clean `main` and pushes, so the raise is done by hand here; merging the PR makes `release.yml` tag v1.1.0 and upload to TestFlight Internal. |

## Risks

- Every signed-in cold launch now holds on the Cloud screen until the config answers (≤ 1.5 s). Typical answer ~0.3 s.
- With the design unknown at `RyftApp.init`, the old launch animation is skipped on those launches (the kill-switched
  old app opens without the Nocturne sequence).
- Readers of the latch before it resolves (deep links at cold launch, onboarding bootstrap) wait for it or are shown
  harmless.
