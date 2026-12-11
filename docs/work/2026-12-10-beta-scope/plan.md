# RFT-220 · The beta ships the core (app)

Brief: `docs/briefs/2026-12-10-beta-scope-app.md` (root). Scope: owner's scope file of 2026-12-10, both tables.
One PR, `beta: the core features on, everything else off by default`, branch `feat/beta-core-scope` from
`origin/main` `ed9425d7`. Codex drafts, ios-lead owns. Device first: committed locally, pushed after the owner's
device check.

## Tickets (one PR)

| # | Ticket | Acceptance (tested) |
|---|---|---|
| T1 | Compiled defaults | `FeatureFlagsTests` pins the off set: `today.recommendation`, `coach.enabled`, `nutrition.enabled`, `nutrition.recognition`, `plus.enabled`, `nutrition.diary_enabled`, `hydration.enabled`, `activities.recording`, `activity.live_hr`, `activities.manual`, `train.import`, `app.glass`, plus `push.enabled` and `app.design_ryft` unchanged (off). Everything else on. |
| T2 | Strain target without the coach | With `today.recommendation` off and `score.strain_target` present: the Today tile and the Strain board show the range and the needle; Strain's detail lists the reasons. Absent: nothing, no placeholder. No brief card, Why sheet, coach row, coach setup or guardrail category. |
| T3 | Entry points closed | One test per off feature: tabs, Quick log, Profile, Settings, deep and universal links (`/h/*`), notification actions, widgets, first run. A link to an off feature lands on Today. Quick log's Add sleep opens the check-in (or is absent). No empty section, no "Coming soon", no Plus badge, no paywall. |
| T4 | Nothing runs | No request to an off feature's routes, no background work, no HealthKit type only it needs, no notification, no analytics event. |
| T5 | What is on a tester's phone | A queued write of an off feature is held in the outbox (not sent, not dropped, not stalling others), sent once the flag comes back on. Server data untouched. Allow-listed accounts still get the pilot when the server says so. |
| T6 | Tests | Above, plus the UI smoke at the beta defaults; UI tests of off features turn their flag on explicitly at launch. |

## Decisions

- A rollout rollback holds queued additions and edits. The app still completes erasures that the account already requested.
- Export my data still reads the signed-in account’s saved meal pages and status history after a rollout rollback.
- With Plus off, Delete account keeps the Apple billing notice for a cached App Store subscriber and the general billing note in Demo data. The Profile slot and purchase entry stay hidden.

- **Demo data follows the beta.** `MockPlatformAPI.demoFlags` no longer turns on off features (`activities.manual`,
  and in DEBUG `activities.recording`, `activity.live_hr`, `train.import`, `today.recommendation`), so a tester who opens
  Demo data sees the beta. UI tests of those features pass `-RyftFlags` instead.
- **The direct Garmin connection** (`connect.garmin`) is a server gate; the app has no flag for it and gets none. A
  direct provider without a connection and without an accepting offer isn't listed, so no "Coming soon" or
  "Currently unavailable" row. A connection that exists stays visible so it can be disconnected. Garmin as a tracker
  through Apple Health is core and unchanged.
- **The strain target's reasons** are listed on Strain's detail, one tap from Today. The Today tile keeps its range and
  needle. That keeps the edits in `TodayView.swift`/`TodayTiles.swift` to one line each, next to Ryft light 4a.
- **No `today.strain_target` flag in the app**: the server decides by sending `score.strain_target` or not.
- **Strings**: as `make lint` (`lint-strings.py`) requires, every new string has its English source and its German
  translation.

## Risks

- Collisions with Ryft light 4a (`feat/ryft-light-heute`): `TodayView.swift`, `TodayTiles.swift`,
  `TodayQuickLog.swift`, `Localizable.xcstrings`. The head architect orders the merges.
- Tests that pin counts (notification categories, Quick log rows, flags): trap 7.

## Fix round r1 (2026-12-11): the head architect's Codex review, twelve findings

Brief: `docs/briefs/` (root), "#230 fix round 1 (Codex r1)". Codex writes in one thread, four batches
(A nutrition 1/2/5/6, B sync+import 3/4/10, C My Day+Garmin 7/12, D hydration 8/9/11); ios-lead builds, tests, reviews.
Device first: committed locally, pushed after the owner's device check.

Decisions:
- **F1** A rollout or account change tears the photo review down locally (`dismissLocally`); the unconfirmed draft
  stays on the server. The user's Cancel, Close and swipe-down still discard it.
- **F2** A queued meal carries the grant it was saved under (`Consent`, compared by `grant`). A withdrawal (recorded or
  unresolved) unbinds it; a regrant never replays it: the card asks for an explicit Save. Older drafts with no grant
  count as unverifiable. The same binding goes on a saved training import (`PendingImport.consentGrant`), which then
  needs Try again.
- **F3/F4/F5** The check runs in the transport before every attempt (after credentials, App Attest and retry waits):
  body-mass pages recheck account, pilot, weigh-in opt-in and grant; import writes recheck account, job, pending items,
  rollout and grant; a meal rechecks that the same request is still pending. Discard is disabled only once a request
  is dispatched.
- **F6/F8/F9** Removal-only controls in Profile → Privacy & data with the flag off: saved meals (Delete only), Delete
  recovery profile, Stop writing water and caffeine to Apple Health (only with a stored opt-in), and a sticker deletion
  that hit a revision conflict (Delete anyway, with a confirmation / Keep).
- **F7** Erasing an owned entry is separate from adding or editing it: Delete stays in My Day and activity detail.
- **F10** Reopening the import rollout rearms the timer for the retained `retryAt`.
- **F11** A sticker scanned signed out waits for the bound account's known hydration flag.
- **F12** The provider page keeps the disconnect result (Disconnected, revocation pending) until the user leaves it.
