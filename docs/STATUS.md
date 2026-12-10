# Status — 2026-12-07

## 2026-12-10 · The beta ships the core (RFT-220)

- Done (committed locally on `feat/beta-core-scope`, not pushed: the owner's device check comes first).
  - Compiled defaults: the coach (`today.recommendation`, `coach.enabled`), `nutrition.diary_enabled`,
    `hydration.enabled`, `activities.manual`, `activities.recording`, `activity.live_hr` and `train.import` are now off;
    the pilot, the photo log, Plus, glass, push and Ryft light stay off. Demo data follows the beta.
  - The strain target (range, needle; reasons on Strain) shows whenever `score.strain_target` is served, without the
    coach. The platform serves it with `today.recommendation` only until D433 (`today.strain_target`) is deployed.
  - Every entry point of an off feature is gone. A link to one lands on Today. A request gate in `APIClient`
    (`FeatureRoute`) refuses an off feature's writes and reads.
  - Queued writes wait on the phone and go out when the flag returns. Erasures, withdrawals and the account export
    always go through.
- Verified on the iOS 27.2 simulator only:
  - `make lint`, `make style`, and a build for testing with `RYFT_STRICT_WARNINGS=YES`.
  - The full Unit plan on the pre-final build: 5 failures. Four were tests assuming the old on defaults (fixed), and one
    was an App Attest timing flake under 3 workers. The 29 suites touched since then pass: 368 tests, including
    `PresentedRootTests` and `ReduceMotionScanTests`.
  - Every UI smoke class passes, `NutritionUITests` and `StoreSmokeUITests` re-run after their fixes.
- Code and security reviews: two rounds each, in `docs/work/2026-12-10-beta-scope/review.md`.
- Open: the device checklist (owner), then the push and the PR. Platform D433 for the strain target. Collides with
  Ryft light 4a in `TodayView.swift`, `TodayTiles.swift` and the strings catalog.

## 2026-12-08 · Meal photo recognition memory (M12)

- Done. The meal photo review marks remembered food choices and uses their proposed portions. Profile → Privacy and
  data shows the server's learning switch and offers erasure. The nutrition archive includes remembered choices and
  open-week correction contributions when supplied. English and German.
  Shown only while `GET /v1/me` carries `recognition_memory` (platform #344, `nutrition.recognition_memory` off);
  without it nothing changes. Demo data serves the setting.
- Verified on the iOS 27.2 simulator only: the nutrition, meal photo, Profile, export and decoding suites (496 tests,
  1 worker), `make lint`, and dark captures of Privacy and data and the review with "Your usual" (EN/DE, default and
  AX3/AX5; `RecognitionMemorySettingTests.writePrivacyShots`, `MealPhotoShotsTests` `review-personal`).
- Open. A device pass with VoiceOver once the flag is on for a test account.
- PR #217 review round 1. A profile update that answers after a newer `GET /v1/me` keeps that GET's learning setting.
  A learning change that overlaps a GET is settled by a fresh GET. The erasure's progress and outcome live in
  account-scoped state (`AppState`): Privacy shows "deleted" after a `204`, and a refused or unconfirmed erasure with
  Try again when the user comes back. Regressions in `RepositoryTests` and `RecognitionMemorySettingTests`; the profile,
  privacy and repository suites pass on the iOS 27.2 simulator (1 worker), and `make lint` passes. Simulator only.
  Readback confirms only an accepted GET, and Privacy shows the erasure outcome even when the server omits the setting.

## 2026-12-08 · Figma audit 2 and the build slices (docs only)

- Done: `docs/work/2026-12-03-figma-handover/audit-2.md`. All 61 frames compared with `main` at c584ae05 (0 same, 52
  differ, 9 missing), 93 captures in `shots/r2/` (iPhone 16 simulator, German, Demo data, the 13 flags), per-frame
  lists in `r2/compare/`, contract answers in `r2/contract.md`. Slices A (muscle map, L), B (photo log, L; B0 a Debug
  draft mode for the phone, M), C (Today's first screenful, M), D (glass, M), E–J, K (not served).
- Found on the way: RYFT Age drops the `locked`/`not_enough_data` answers without `progress` and `window` (D339/D351);
  `DailyScore.strain_target` (D331) isn't decoded; 12-hour times under German on the simulator.
- Open: the owner's decisions in §4 (R-1 first: what goes in before the 13 Dec stop). Simulator only; nothing on a
  device.

## 2026-12-08 · TestFlight signs for distribution, no development certificate

- Done: `_testflight.yml` archives unsigned (`CODE_SIGNING_ALLOWED=NO`, no API key), ad-hoc signs the archive with each
  target's entitlements file (`scripts/adhoc-sign-archive.sh`), and `-exportArchive` re-signs with the cloud-managed
  distribution certificate. No runner creates an Apple Development certificate any more (run 48015090796 hit the
  account's limit on an aws runner). A locked login keychain gets a temporary keychain for the export. The dry run
  now prints and checks each bundle's entitlements (`scripts/check-entitlements-signed.py`, self-tested in `make lint`).
- Verified on this Mac: the unsigned Release archive builds (Xcode 27.2). Not verified: the ad-hoc re-sign and the
  cloud-signed export. They run only on a runner with the ASC key, so the post-merge dry run proves them:
  `gh workflow run nightly.yml -R timkrebs/ryft-app --ref main -f dry_run=true`.
- Codex r2 fixes: "Restore keychain settings" is its own `always()` step right after the export; it restores and then
  compares the default keychain and the full ordered search list with the snapshot. "Clean up" no longer stops at a
  failed `rm`. The snapshot records read success apart from content (an empty list is valid); without a trusted
  snapshot the export fails before changing any keychain setting. Exercised with a fake-`security` harness (11 cases:
  empty list, failed read, failed `rm`, reordered list); real `security list-keychains -s` with no arguments is
  unverified on a runner.

## 2026-12-08 · Hydration B2 (M11, dark behind `hydration.enabled`, stacked on #211)

- Done. CoreNFC sticker writer (`NFCTagWriterService`): one NDEF URI record `https://ryftlab.de/h/{uuid}`, read back
  and verified; seven outcomes with EN + DE sentences; "Write sticker" in setup, "Write again" in the editor.
  `HealthKitHydrationSync`: opt-in switch on the Stickers sheet (asks iOS only then); each live log writes water (mL)
  and caffeine (mg, when > 0); undo/delete/fed tombstone/50 % remove or replace RYFT's samples by UUID; the water UUID
  goes to the server as a queued `PATCH healthkit_sample_uuid`; other apps' water for the day shows as "from Apple
  Health" and counts toward the total. Plan: `docs/work/2026-12-08-hydration-b2/plan.md`.
- Review fixes. A device-local, account-scoped journal records HealthKit operations before they run and retries
  unfinished work per sample type. Sync identifiers and increasing versions recover interrupted saves,
  replace portions and let the same account undo a drink after signing back in. The sticker writer reads the tag
  first and checks its contents again in a new session after an overwrite is confirmed.
- Codex review r2. Late HealthKit saves are removed while earlier completed versions are kept. Drink changes and HealthKit
  intents commit together. Drink IDs give both phones the same sample identifiers. NFC confirmation and read-back
  compare the complete record. One test per fix, each shown to fail with its fix reverted.
- Residual. Signing out, switching accounts or switching mirroring off cancels in-flight saves, including during a
  sign-out that is later aborted. Those drinks then stay unmirrored until they are logged again. Without Apple Health
  on the device, queued deletions stay in the account document (one per drink) because nothing completes them. HealthKit sync-version replacement, source-scoped deletion and the two-session NFC flow need verification
  on an iPhone. Legacy samples with only an external UUID need the original on-device map. The device-local journal
  (IDs, kinds, intents and versions only) is never pruned for an erased account, so its pending cleanups wait forever.
  Decide whether account erasure should run them once or drop the file. Cross-device replacement and deletion
  have unit-test coverage and need a check on two iPhones with iCloud Health sync enabled.
- Verified on the simulator only (fakes): 273 tests in 21 hydration, HealthKit and Nutrition suites, iOS 27.2,
  1 worker; `make lint`. NFC writing and HealthKit write/read/delete are unverified on a device.
- Blocked on the owner (Xcode): + Capability → Near Field Communication Tag Reading
  (`com.apple.developer.nfc.readersession.formats` = `TAG`). Until then the writer reports "NFC is unavailable".

## 2026-12-08 · Hydration B1 (M11, dark behind `hydration.enabled`)

- Done. The app side of platform PR #342 at `c9e200ff` (D390–D395, not merged): wire models, the client, the five
  `409` codes, `HydrationGuide` (formula 1.0.0, all eight vectors), an offline-first `HydrationStore` (per-account
  mirror and change feed, an ordered queue replayed by `client_log_id`, `hydration_sync_reset`, the conflict table,
  erasures kept through sign-out), the `/h/{uuid}` link and `HydrationScanCoordinator` (setup, restore, 120 s
  duplicate sheet, ask 50 %/100 %, haptic and the 4 s banner with Adjust and Undo), the Nutrition card, the sticker
  sheets and list, and Add water in Quick log. EN + DE. Plan and decisions: `docs/work/2026-12-07-hydration-b1/plan.md`.
- Codex review r1, all seven fixed with a test each. Queued writes follow their consent grant, a missing edit checks the change
  feed, ambiguous drinks wait for a decision after a reset, sticker setup uses the server revision, scan success waits
  for a local save, the 50 % action uses the full serving, and the banner appears and starts its timer on the active surface.
- Review r2 adds a regression test for each fix. Each drain revalidates consent before sending data writes. A late
  refusal for a replaced grant leaves the current grant open and resumes draining its writes in the same pass.
  `Retry-After` schedules an account-bound retry, with a dashboard action for retrying immediately. A bare `404`
  backs off when the reconciled log or edited sticker is still live.
- Known residual (F1). A withdrawal and regrant on another device between this phone's `GET /v1/me` and its write can
  still admit a drink staged under the old grant until the platform checks the expected grant ([API request](API_REQUESTS.md#hydration-the-expected-consent-grant-on-data-writes-open-2026-12-08)).
- Known residual (F4). A queued sticker restore whose `404` came from a flag flip is dropped while its tombstone still
  exists. The user can restore it again from Recently deleted. Review r1's test pins that drop, and r2 did not change it.
- Known residual (F1). When the revalidating `GET /v1/me` sends nothing (`.me` is waiting out a `Retry-After`), data
  writes stay queued without a scheduled retry. The next log, the card appearing or a reconnect sends them.
- The r2 change lets the hydration outbox, not `APIClient`, record a data write's `403 consent_required`
  (`APIClient.deferredConsentGate`, hydration paths only), so it can tell a stale grant's refusal from the current one's.
- Review r2 was verified on the simulator only (iOS 27.2): 236 tests in the hydration, Nutrition, Quick log, router and
  `APIClientStatus` suites, each new test revert-checked. The card's new failed state and Try again were not captured
  as a preview shot.
- Verified on the simulator only (iOS 27.2) before review r1: unit suites, and the previews as shots (`HydrationShotsTests`, EN/DE,
  default and AX3). Nothing on a device: a real sticker scan needs the Associated Domains capability and the AASA.
- A sticker scan waits up to 5 seconds for the account's first config. If it still hasn't arrived, RYFT asks for another scan.
- Open: B2 (CoreNFC writer, HealthKit water and caffeine, `healthkit_sample_uuid`).
- Blocked on the owner: Signing & Capabilities → + Associated Domains → `applinks:ryftlab.de`, once ryftlab.de's AASA
  lists `/h/*` for the app.

## 2026-12-08 · Light mode program, PR 1: ADR 0030, the handover update, tokens for both modes (docs only)

- Done: ADR 0030 (light mode, following the system appearance) supersedes ADR 0016. `CLAUDE.md` and the handover
  (`docs/work/2026-12-03-figma-handover/`: `tokens.md`, `README.md`, `muscle-map/ui.md`) are updated, and Figma wins
  where they differed. `docs/work/2026-12-08-light-mode/` holds the Figma reads (Nocturne in Dark and Hell, the
  Komponenten specs, the frame index of both pages), the token table with measured contrast, and the plan for PRs 2–6.
  20 Figma calls.
- Decided (no owner question, per the instruction): ADR 0030 instead of 0029, which the glass PR #219 already uses.
  New tokens `textInverse` and `ring`, and `onSignal` stays `#0A0C0B` in both modes. Light `surface` is `#FFFFFF`
  (the light card's fill) and light `surfaceRaised` is `#E7E6E0` (the light off-switch), because Figma didn't return
  the variables. PR 2 reads them, and Figma wins. The widget and the Live Activities stay dark, because no frame
  draws them (the control stays system-styled). The flag is `app.light_mode`: config keys are open, so there is no contract change. Brand
  colours under 3:1 on the light ground keep their value. They are never text there. A data series gets a 1 pt ink edge
  (or is drawn in ink over the colour) so it reaches 3:1 by itself, and a small mark that carries a state alone gets the
  ink outline. PR 6 removes the flag and lets the launch screen follow the system.
- Open: PR 2 (Theme and Typography, the flag), PR 3 (components, after #219), PR 4a–4f (tabs; 4a after #220), PR 5
  (muscle map), PR 6 (cutover: the flag goes). The Figma file has no `f12`: `f7b` is the 61st frame. The Hell page has no Komponenten frame.
- Blocked on the owner: nothing.

## 2026-12-07 · Crash reports (ADR 0028)

- **Opt-in decision.** Crash reporting defaults to off for each account. First-run onboarding and re-consent ask
  eligible accounts once, and Profile → Privacy and data lets them change the answer. Opting out stops Sentry
  and purges the queue. The earlier simulator results below cover the SDK and privacy-version gate before this change.
  The row is hidden in Demo. Simulator (iPhone 18 Pro, iOS 27.2, 1 worker): the crash-reporting, consent,
  onboarding/first-run, Profile/Privacy, analytics prompt and policy-gate and privacy-manifest suites pass (334 tests
  in 26 suites), and `make lint` passes. Pending: preview captures against the brand board, the question on a device,
  and a report from a device after opting in.
- **Done.** Added the privacy-version gate, Profile switch, Sentry adapter, scrubbers, unit suites and dSYM upload step.
  Simulator (iPhone 18 Pro, iOS 27.2, 1 worker): the crash-reporting suites, the analytics policy gate, the privacy
  manifest, Profile data, consent withdrawal and the launch suites pass (125 tests). `make lint` passes. The Release
  build has zero warnings in our code. Nothing was verified on a device.
- **Done, with the package.** The owner added sentry-cocoa 9.36.1 (`Ryft` target only) in Xcode. Debug and clean
  Release builds have zero warnings in our code. The adapter's checks on real SDK objects run inside the app
  (`CrashReportingSelfCheck`, Debug only), because the test target can't import Sentry. 60 tests in 8 suites pass,
  and `make lint` passes. Simulator end-to-end run through the gate with its Debug override: `Sentry test error
  1796666930`, captured at 2026-12-07T18:08:50Z; a 2.4 KB request got HTTP 200 0.5 s later.
- **Open.** Arrival in Sentry is to be confirmed in the `ryft-ios` project. Merge condition: the published privacy
  2026-12-08 must name Sentry and describe opt-in crash reporting.
- **PR #208 review round 1.** Disabled HTTP breadcrumbs, removed report URLs, normalized stack and image paths, and
  closed transport and cache access on confirmed withdrawal, opt-out and account departure. The crash gate reads
  the confirmed `GET /v1/me` consent and closes in the same turn a confirmed withdrawal is stored. Simulator (RYFT
  sentry, iOS 27.2, 1 worker): the crash-reporting, Profile/Privacy, consent-withdrawal, analytics-policy and
  privacy-manifest suites pass (71 tests in 10 suites, then the three Profile subpages suites), with one new regression test per finding. `make lint`
  passes. End-to-end run through the gate's Debug override: `Sentry test error 1796669628`, captured at
  2026-12-07T18:53:48Z; a 2.35 KB request got HTTP 200 0.2 s later. **Known residual:** an SDK file write
  already in progress can recreate files in a retired cache directory after purge. Later starts use a fresh
  directory and remove retired files.
- **PR #208 review round 2.** Crash reporting waits for a fresh account read, and TestFlight keeps dSYMs if the pinned
  CLI (`@sentry/cli` 3.8.3 via `npx`) cannot upload them. Simulator-verified (iOS 27.2): crash-reporting, privacy,
  analytics-policy and privacy-manifest suites, 72 tests. Open: the next TestFlight run must show its archive's dSYM
  UUID in Sentry.

## 2026-12-07 · Log a meal from a photo (D3, alpha, dark)

- Done. The app side of platform #334 (D370–D374):
  - wire models and fixture tests for every contract example, `User.ai_consents`, `AIConsentPost.purpose` and the
    five new error codes;
  - on-device photo prep: upright, long edge 1568 px, JPEG, and only allowlisted JPEG segments (no EXIF, GPS, XMP,
    ICC or thumbnail);
  - the 45 s request rules, pinned to the account;
  - the gates: `nutrition.recognition` (compiled off), the diary flag, the Plus feature map, age 19+ by birth year,
    and the AI consent for `meal_photo`;
  - the AI consent sheet, the Profile → Privacy and data card, the food-picker entry, Analysing, the editable Review
    and the outcome messages, in EN and DE;
  - Photos or Videos in `PrivacyInfo.xcprivacy` and `docs/APP_STORE.md`.
- Hidden for everyone today: every server serves `ai_consents: null`, and the flag is not seeded.
- Owner decisions (2026-12-07): the Plus introduction sells photo meals (`shippedInThisBuild = [.photoMeals]`, the
  Plus feature follows `nutrition.recognition`), so for a user without Plus the entry opens the Plus introduction; the
  best match stays preselected and Save still needs the tap; at accessibility sizes the Save bar holds only Discard and
  Save, and the caption moves into the list.
- Codex review r1, all six fixed with a test each (`docs/work/2026-12-07-meal-photo/review.md`, round 3): the consent
  revision is read before the camera or library opens and bound to that photo; local gates are rechecked before every
  POST; an opaque cover hides the flow outside `.active`; Discard counts only after a `204`, and a failed one retries
  for the same account; the consent copy matches policy #338; the consent read-back decides.
- Codex review r2 (last round), all four fixed with a test each, and each test was run once with its fix reverted and
  failed: capture and every image POST need the shared health-data upload gate (`UploadPath.mealPhoto`: consent to
  the policy in force) and no local withdrawal (recorded, in flight, unresolved) or consent refusal; each explicit
  Don't allow in Profile submits from a fresh model (only the inline retry reuses the failed one); the image POST
  uses its own fail-fast session (no `waitsForConnectivity`, 45 s), so a resend after a drop passes the gate hook
  again; the camera presentation gets the same opaque cover outside `.active`.
- Known residuals: a pending discard lives in memory only (the server expires the draft after 24 h); the app-switcher
  cover is verified by test only, **the owner checks it on an iPhone**, including the camera's Use Photo screen
  (open the app switcher there: RYFT's card must show the dark cover, not the photo).
- Simulator only (iOS 27.2, 1 worker): meal photo, Nutrition, consent and Plus suites, 492 tests in 36 suites passed
  after the r2 fixes. `make lint` passed. The camera and a live server are **not** verified: the camera needs a device,
  and nothing is served until D2.
- Reviews: code-reviewer, security-privacy-reviewer and ui-validator. Findings and decisions are in
  `docs/work/2026-12-07-meal-photo/review.md`.
- Blocked on the owner, lawyer or platform:
  - the privacy text and `NamesMealPhotoAI`;
  - the transfer basis for Anthropic (USA);
  - App Store Connect's App Privacy answers;
  - the requests MR1–MR3 in `docs/API_REQUESTS.md`.

## PR #206 · Demo day review fixes

- Strain, Sleep, My Day and the activity seed follow the frozen demo day. The account's clock resumes when Demo data is switched off.
- Demo day detail uses the requested Gregorian day across time zones. Merge fixtures and their test clocks share the frozen mock day.
- Checked on the iOS 27.2 simulator (1 worker): 298 tests in 47 suites (Strain, Sleep, My Day, activities, Repository,
  Today, the picker) pass normally and with `RYFT_MOCK_NOW` on the prior day; each new test fails with its fix undone.
  `make lint` passes. Simulator only.
- Known residual (demo only, needs a phone time-zone change while the demo is open): demo activity lists still filter
  by absolute timestamps, so an activity can move to the neighbouring day's list. Day detail keeps its day.
- Round 2 (Codex r2): the demo day freezes on the first Demo read, not at a signed-in launch. Train's demo history
  seeds lazily after launch and after reset. My Day keeps the selected day as a Gregorian key in the phone's current
  calendar. Strain's tests take every date from one read of the test clock. iOS 27.2 simulator, 1 worker: 314 tests in
  30 suites pass with the normal clock. With `RYFT_MOCK_NOW` on the prior day, all pass except the one below. Each new
  test fails when its fix is undone. `make lint` passes. Simulator only; no device check of a launch before midnight
  followed by the first Demo entry after it.
- Known residual (test only, already on the previous head): `TodayPresentationTests.everyRowHasADemoScenario` fails
  for `.watch` when the frozen demo day is behind the wall clock (`RYFT_MOCK_NOW` on the prior day, or a run across
  midnight). The scenario takes Today's facts from the live clock, while the preview state's today comes from the
  frozen window.

## 2026-12-07 · Figma changes for the beta (Q5, Q11, Q12, Q14, Q41)

The owner accepted the audit's proposals on 2026-12-04 (`docs/work/2026-12-03-figma-handover/audit.md` §6). There are
three PRs, one per tab.
- **Today (this PR, Q11 and Q12).**
  - Done. Today has the compact header: the lock-up and its trailing controls. The greeting, its sub-line and the
    Calendar button are gone. My Day opens from its card. The sync status line sits small below the header. The
    readiness ruler is gone, and the orbit's label row carries the band and the seven-day change.
  - Done. The two empty states that only the sub-line explained get a note under the orbit: no night scored yet, and
    a scored day without readiness. 24 catalog keys that are no longer used are removed.
- **Q14.** Already so: the coach brief card is first under the tiles, above My Day (#184). Nothing changed.
- **Onboarding (Q5).**
  - Done. Back sits beside the step strip. It re-opens only About you (from Wear) and Wear (from the next screen).
  - Not done: Back into consent, invite, the analytics opt-in, Apple Health or notifications. Those are gates or
    system prompts.
  - So About you, which follows consent, shows no Back in a normal run.
- **Nutrition (Q41).** Done. The serving preview has a Meal type row. The choice applies on Add to meal.
- Checked on the iOS 27.2 simulator (1 worker): targeted unit suites for each PR and `NutritionUITests`, plus
  `make lint` on this PR.
- Simulator only: no preview captures, and no device run for any of the three.
- #203's CI failure in `aFailedLoadUsesTheStatusLineAndKeepsCachedReadiness`: the test cached the day after its
  failure (fetchedAt = now), so the policy rightly showed no card. The test now caches it first, moves past 2 h and
  fails three loads in a row. Product code unchanged.

## 2026-12-07 · Conditional goal-profile writes (CB12)

- Coach setup and Training goal settings use D381 preconditions for versioned profiles and for creates.
  Both handle conflicts before another write. Training goal removal also uses the last visible version.
- Coach setup and Training goal settings compare a fresh GET with the expected profile whenever they have no
  `version`, including after a `null` read. Creates send `If-None-Match: *`.
- Training goal removal stays available from Nutrition privacy when the pilot is off. That row now shows for every
  signed-in account, not only while Nutrition is available. If the profile cannot be read after a DELETE conflict,
  the removal intent is kept and "Delete your training goal and coaching history anyway?" asks for fresh confirmation
  under the bound account. An unconditional DELETE surfaces `429` and `503` failures without retrying. A profile read
  as `null` offers no removal.
- Before the review fixes, simulator only (iOS 27.2, 1 worker): coach setup, goal-profile seam, Training goal editor,
  nutrition, decoding, APIClient and analytics suites, 187 tests passed. Lint passed and the D381 contract examples
  decoded with the app's models. Device and live-server checks are pending.
- Review fixes (round 1), simulator only (iOS 27.2, 1 worker): coach setup, goal-profile seam, Training goal editor,
  nutrition diary and editor safety, decoding, APIClient, consent and profile-data suites, 251 tests passed.
  `make lint` passed. Each new regression test failed with its fix reverted.
- Review fixes (round 2, last), simulator only (iOS 27.2, 1 worker): a goal-profile DELETE without `If-Match` makes
  one attempt (no resend on `429`/`503`) and the next try needs a new confirmation; with `If-Match` it keeps the normal
  retry. Training goal settings compare a fresh GET before a versionless or create PUT. Coach setup, Training goal
  editor, editor safety, goal-profile seam and decoding, and APIClient suites: 133 tests passed; each new test failed
  with its fix reverted. `make lint` passed. Known residual: against a server that ignores D381 preconditions, a change
  landing between that GET and the PUT can still be overwritten; only server-enforced preconditions close it.

## 2026-12-07 · Coach Why score guide

- Done. The guide opened from the Why sheet uses Today's resolved scores on every tab. Three tests cover a newer history
  score, Recovery withheld during calibration, and a morning check-in estimate.
- Checked (iOS 27.2 simulator, one worker). The Coach and score-guide suites pass: 261 tests in 12 suites. Each new test
  fails with the old link's content (the cached day detail's score). `make lint` passes. Not checked on a device; the
  link sits behind `today.recommendation` (off by default).
- Review round 1. The guide shows only the explainer when the brief and score dates differ. Fitness and Sleep use the
  same resolved score as Today after a history refresh. The guide restores the morning check-in estimate when it opens.
  Checked (iOS 27.2 simulator, one worker): the Coach, score-guide, Fitness and Sleep suites pass, 533 tests in 57
  suites; each new test fails with its fix reverted. `make lint` passes. Not checked on a device.
- Review round 2 (last). Round 1's change to Fitness and Sleep is reverted: both read what they read before this PR.
  The Why sheet gets the originating tab's day and the values it shows (Nutrition: none). A guide section keeps its
  values only when that tab, the brief and Today's resolved score agree on the day and the values; otherwise it opens
  explanation-only. Today's guide shows Readiness only as the gauge presents it (none beside the baseline counter).
  Opening the guide restores only the account's cached Recovery status (no request, no outbox pass).
  Checked (iOS 27.2 simulator, one worker): the Coach, score-guide, Fitness, Sleep and Recovery suites pass, 389 tests
  in 22 suites. `make lint` passes. Not checked on a device; behind `today.recommendation` (off).
  Known residuals: from Fitness or Sleep the guide shows only that tab's section (Strain, Sleep); Sleep's section shows
  values only for a scored night. `main` has moved on (#200, picker day boundary); the branch needs a merge before it
  lands.

## 2026-12-06 · Analytics consent paths, PR #199

- Done. The matching restored account keeps its earlier analytics answer when no wipe is owed. An unanswered consent
  withdrawal holds analytics through sign-out, expiry and relaunch. A failed deletion keeps the answer, even when
  expiry starts a wipe.
- Checked on the iOS 27.2 simulator (1 worker): `AnalyticsAskTests` and the analytics, consent, withdrawal-hold,
  auth, wipe, gate-sweep and first-run suites (538 tests); each new test fails with its fix reverted. `make lint`.
  One AX3 import-card layout check in `NocturneGateSweepHostedTests` fails; this change touches no UI.
- Simulator only: no device run.

## 2026-12-05 · Analytics ask over the tabs, PR #199

- Done. The buttons and swipe belong to the session that opened the question. An answer stays on this iPhone for
  that account until deletion. The question waits for tab sheets to close, and a late gate preserves a swipe decline.
- Open. Build and unit tests, including the hosted Today presentation test, need a run in Xcode.

## 2026-12-06 · #198 Train discard residuals, the last review round

- Done: the three findings of review round 2, each with a test that fails without its fix. (1) A DELETE an older build
  queued without an account survives a sign-out or expiry. The wipe binds it to the leaving account, and that account
  sends it when it signs in again. A deletion wipe drops it. With no account known, it's marked and never sent. Until a
  wipe happens, the signed-in account sends it, as `main` did. (2) An unbound write made on or after 1 Dec 2026 (which
  `main`'s replay never sent) no longer blocks a discard. (3) A PUT the platform refused outright (a 4xx other than
  401, 403, 404, 408, 409, 426 or 429) no longer leads to a DELETE. Earlier unanswered attempts still do.
- Known edges, accepted: a build from before RFT-124 that was still in use after 1 Dec could have sent an unbound
  write that (2) now ignores. A legacy DELETE kept from a wipe with no known account stays queued, unsent, and keeps the
  store from being reset.
- Simulator only (Train suites on iOS 26.1 and 27.2); nothing on a device.

## 2026-12-04 · RFT-194: what each score means, one tap from the score

- Done: an ⓘ after the orbit's label row and after each tile's title (Recovery, Sleep, Strain) pushes "What shapes your
  scores?" at that score (Readiness stays at the top, under "Readiness and Recovery"). The guide: one sentence each for
  Readiness and Recovery, then per score what it measures, the scale, what moves it and the values the tiles show (a
  withheld or estimated Recovery and an earlier day as the tiles show them). `no_hrv` / `no_rhr`: the missing signal,
  and the app's name only when the catalog says it doesn't share it. Strain from 18 says "all out" in the orbit's and
  the widget's VoiceOver (one threshold in `Shared/`). Public beta What to Test in en + de (`TESTFLIGHT_NOTES.md`).
- Visible: the ⓘ takes the room the series had beside a 2-up title, so the sparkline and the dots sit under the title
  from the default size; the first-week "calibrating" pair grows from 124 to about 136 pt.
- Open: the readiness sentence comes from the guide's audited footer and the audit's formula test; `SCORING.md` was not
  readable from this session. The suggested-range line waits for RFT-193. Simulator only, nothing on a device.
- 2026-12-05, Codex r2 (the last round): every section, Strain without a score too, opens at the top on a 390 × 844
  phone (room under the last section). Readiness says how the strain adjustment grows (14 to 21, up to 10) and that it
  stays within 1–100; Recovery its 7 baseline days and bands. `sleep_estimated` (an existing `DailyScore` field) is
  decoded: an estimated night is labelled in Sleep and left out of Recovery and Readiness. The stacked ⓘ under the
  orbit reserves its 44 pt, so it no longer covers the words above. The guide's percent values follow the region (a
  no-break space in German). Simulator only; the routes are checked on hosted pages, not by a finger on a device.

## 2026-12-04 · RFT-144 Plus store and state

- Done (step 1 of 3, dark behind `plus.enabled`): `Ryft/Plus/` — the StoreKit 2 listener from launch, purchase with
  the account's token, every verified Plus transaction posted to `POST /v1/me/plus/transactions` (finished after `200`
  and the three `409`s only), restore, Plus read only from `GET /v1/me` and cached with the user, one feature check from
  the config's map. Wire models and fixtures from API.md (D362–D365, B2's `plus_purchase_not_found`). Design:
  `docs/work/2026-12-03-plus-storekit/design.md`, ADR 0027; reviews in `review.md` there.
- Verified on the simulator only: `PlusModelsTests`, `PlusLogicTests`, `PlusStoreTests`, and the real-StoreKit
  `PlusStoreKitSessionTests` (buy, renew, expire, refund, restore on a fresh install, interrupted purchase, offline,
  `409 plus_other_account`, account switch). A sandbox purchase, refund and restore on a device are open (owner).
- Blocked on Apple: the subscription group and products in App Store Connect, the Paid Apps agreement, sandbox testers.
- Done (step 2): the Plus introduction (`Ryft/Features/Plus/`), its quiet teaser row and the product rows; names, prices
  and periods only from StoreKit; checked against guideline 3.1.2 (table in the PR). Not wired into Today yet: the brief
  card (#183/#184) isn't on `main`; the two-line hookup is in `plan.md` → Risks.
- Done (step 3): the Profile slot and the Plus page (plan, renews/ends, grace, test purchase, stale, Manage subscription,
  Restore with its outcome); the deletion note on Account and Your data, and the delete alert's paragraph for a renewing
  subscriber.
- Verified on the simulator only (dark, AX3, German shots; reviews in `review.md`). Device only: Apple's
  manage-subscriptions sheet, from the page and after the delete alert.
- Open: the German "Ask" wording for Ask to Buy, pre-existing English words in German Profile ("Given", "Not set",
  "Email"), the privacy manifest and App Privacy (Purchase History).

## Contract

- Last API.md changelog entry mirrored: **2026-12-03, the coach's daily brief (D358-D361, RFT-171)**.
  `GET /v1/coach/brief` and `GET /v1/coach/decisions` are in `Networking/Models+Coach.swift` (decoded tolerantly, as
  API.md's A4 note asks), with ten fixtures `RyftTests/Fixtures/coach-*.json` copied verbatim from API.md and
  `CoachBriefDecodingTests`. The brief is read on Today behind `today.recommendation` (below); `GET
  /v1/coach/decisions` is not read yet. Requests CB1–CB6: `docs/API_REQUESTS.md` -> Coach brief.
  Run `make check-swift` in `../plattform` to compare the mirror.
- Also mirrored (older changelog entries, both 2026-11-30; platform PRs #281 and #287): **the status switch (D332)**.
  `GET`/`PUT`/`DELETE /v1/me/status` (`PlatformAPI.status()`, `putStatus(_:)`, `deleteStatus()`), `StatusState`,
  `StatusPeriod`, `StatusPut`, `AthleteStatus` (open) and `StatusInput` (closed) in `Networking/Models+Status.swift`;
  `DailyScore.athleteStatus`/`sleepRegularity`/`socialJetlagMin` and `TrendSeries.statusPeriods` (optional, tolerant);
  `GET`/`DELETE /v1/me/status` are open behind the invite gate. Fixtures `status-state.json`, `status-put.json`
  (verbatim), `StatusDecodingTests`, `APIClientStatusSwitchTests`. **Not mirrored yet:** `DailyScore.strain_target`
  (`StrainTarget`, `FormState`): the coach brief carries the range the app shows. The status is health data:
  `DailyScore.athleteStatus` is never written to the day cache; `TrendSeries.statusPeriods` is kept in the trend cache
  (Insights paints from it) and stripped from every cached trend when the confirmed grant changes.

## 2026-12-05 · Coach A4 step 5: guardrail state, "Set up your coach", the two notifications (RFT-171)

**Done (PR `feat/coach-guardrail-setup`, stacked on step 4)**
- Guardrail: the "Fuel first" panel under Fuel on Today (no new view; calm, no warning colour or icon); the Why sheet's
  Fuel section names it.
- "Set up your coach": the card's no-plan Fuel row and the Nutrition row open the steps indicated by `setup.missing`.
  The sheet confirms adulthood with `PATCH /v1/me` before writing the goal profile, and offers the Nutrition-to-Recovery
  enrollment for body mass. A fresh goal-profile GET prompts for confirmation or reload after an intervening change.
- Notifications: `NotificationCategory.coachGuardrail`; the "Plan changes" row only when `GET /v1/me` lists the key;
  a lock-screen placeholder without a value; `MORNING_SCORE_BODY_BRIEF`, `COACH_GUARDRAIL_TITLE`, `COACH_GUARDRAIL_BODY`
  in the main table (EN + DE exactly as API.md, `manual`, no argument).
  After the PR #196 review, the page refreshes `GET /v1/me` on entry and follows later user refreshes while edits are pending.

**The build that carries the push strings:** the first TestFlight build archived from `main` after the whole A4 stack
(#183, #184, #194, #195 and this PR) is merged. Its number is the UTC archive time `yyyyMMdd.HHmmss` (nightly at
01:00 UTC, or `release.yml`). Until testers run a build at or above that number, `today.recommendation` stays off for
them: an older build shows the raw key.

**Verified:** simulator only; shots in `docs/work/2026-12-04-coach-a4-steps-3-5/previews/pr-c/` (local). Push delivery
needs a device and the APNs key (not tested).

**PR #196 review verification:** simulator only (iOS 27.2, 1 worker): CoachSetupModelTests, PushAndDeepLinkTests,
ProfileSubpages(Shots/Writes)Tests, NotificationsAccountTests, NotificationsReminderPageTests, FeatureFlagsTests and
the coach brief/rows suites passed; CoachSetupUITests 7/7; `make lint` green.

**Final PR #196 review:** coaching starts in the account calendar year the user turns 19. The opening profile read skips
satisfied goal and height steps, and intentional goal changes clear disallowed fields after showing what will be cleared.
Recovery retries reconcile unanswered saves before a replacement. Done waits for the account's current-day brief.
Regression coverage is in `CoachSetupModelTests`.

**Open:** CB8 / G10 (document the fields that clear `setup.missing` and the coaching age rule) in `docs/API_REQUESTS.md`.

## 2026-12-05 · Coach A4 step 4: the coach rows in Fitness, Nutrition and Sleep (RFT-171)

**Done (PR `feat/coach-rows`, stacked on step 3):** one `CoachRow` per tab behind `app.structure_v2` and
`today.recommendation` (Fitness under the strain tiles, Nutrition first, Sleep in Day mode before the night cards),
kicker "Today's brief · {Stance}", each opening the Why sheet at Training, Fuel or Recovery. One owner
(`CoachBriefModel`) and one read across tabs (`CoachBriefLoading`). Nutrition keeps the rest-day rule.
**Verified:** simulator only; shots in `docs/work/2026-12-04-coach-a4-steps-3-5/previews/pr-b/` (local).

After the PR #195 review, confirmed Nutrition writes, Nutrition pull-to-refresh and reconnects revalidate the shared brief.
Fitness and Sleep use the account day for row placement, and a dated Nutrition row omits today's deficit tag.
**Verified:** simulator only (iOS 27.2, 1 worker): CoachBriefModelTests, CoachRowsTests, NutritionDayLayoutTests,
CoachBriefPresentationTests, AthleteStatusStoreTests, 193 tests passed; `make lint` green.

The final PR #195 review round covers late meal saves, reconciliation after an edit timeout, account time zone changes,
and the coach brief's account-midnight refresh on a visible tab.
**Verified:** simulator only (iOS 27.2, 1 worker): CoachBriefModelTests, NutritionDayLayoutTests, CoachRowsTests,
CoachBriefPresentationTests, AthleteStatusStoreTests, InsightsDataTests, TrendStatusDaysTests, 242 tests passed; each new
test fails with its fix reverted; `make lint` green.
**Fixed (2026-12-07):** the Fitness and Sleep pickers can reach the account's day and its coach row when that day is
ahead of the phone's today (`AccountClock.lastSelectableDay`). Otherwise the pickers end at the phone's today. The default
selection, the Volt dot and VoiceOver's "Today" stay on the phone's today.
**Verified:** simulator only (iOS 27.2, 1 worker): DayPickerBoundTests (4 new, each fails with the helper returning the
phone's today) plus the Strain, Sleep, Coach and My Day suites, 366 tests, 365 passed. The one failure,
MyDayNocturneTests "Offline with nothing saved…" (Try again frame under 44 pt), is in a view this change doesn't touch.
`make lint` green.

**PR #200 review:** Fitness and Sleep keep their selected calendar day through phone time-zone changes and keep
the same-day load running through phone midnight. Sleep applies an account-ahead link once that account's profile arrives.
Sleep and Fitness now restart a day's load when that day's own detail changes, not when today's does: a past day left
selected is checked again when the tab reappears, not at every refresh of today.
**Verified:** simulator only (iOS 27.2, 1 worker): 3 new DayPickerBoundTests, each fails with its fix reverted; the
Fitness/Strain, Sleep, Coach and Repository suites, 564 tests, all passed. `make lint` green.
**Open (known residual):** `Repository.refreshDay` can still start separate `.day` and `.today` requests for the same
day across phone midnight (for example Today's refresh at midnight while Sleep loads that day). A late older response
can overwrite newer detail and mark it fresh. Coalescing them would mean separating the request's identity from the
scheduler's priority and from Sync details' records, which every screen shares, so it is left for its own change.

## 2026-12-05 · Coach A4 step 3: the status sheet, the paused brief, status days in trends (RFT-171)

Plan, spec, design note, review: `docs/work/2026-12-04-coach-a4-steps-3-5/`.

**Done (PR `feat/coach-status`, stacked on #184)**
- `AthleteStatusStore` (memory only, same gate as the brief) and the status sheet from the card's control: five
  choices, "until I change it" or a last day; a status `403 consent_required` moves no app-wide gate and shows an inline
  line (no privacy version names the status yet); a `404` hides the control. After a write the brief reads again
  (paused), Today revalidates and cached trends count as stale.
- Insights: status days are marked (dotted spans, a labelled bracket, a legend) and left out of Avg, Min, Max, the
  usual range and "vs 7 d"; served values verbatim when no status day is in the window.
- The data export adds the periods from `GET /v1/me/status`.
- A stale brief's Fuel delta line is dated. German stance words: „Leichter“ (ease), „Regenerieren“ (recover).
- PR #194 review fixes bind status writes to the sheet's account and confirm uncertain writes with a fresh read.
  Saving refreshes the brief for the account day. Historical pauses show their date, and the card uses today's
  confirmed status when it is known. The sheet uses the account calendar for the Last day chip and waits for a successful
  status read before Save. Retry and reconnect preserve the draft.

**Verified:** simulator only (iPhone 18 Pro). Unit and UI tests one class at a time; review shots in
`docs/work/2026-12-04-coach-a4-steps-3-5/previews/pr-a/` (local, not committed), dark, default and AX3, EN and DE.
Not compared with the canvas (owner).

The PR #194 review fixes passed on the iOS 27.2 simulator (iPhone 18 Pro, one worker): the status store, brief model,
brief presentation and Nocturne foundation suites, 151 tests, plus `make lint`. The updated previews are not captured yet.

**Open**
- Removing past status periods (a Profile → Data "Status history" row with `DELETE /v1/me/status`) before any privacy
  version names the status (review A5).
- CB10 (which versions name the status), CB11 (`Trend` averages without status days) in `docs/API_REQUESTS.md`.

## 2026-12-03 · Coach A4 steps 1–2: the brief's components and the brief card on Today (RFT-171)

Plan, spec, design note and review: `docs/work/2026-12-03-coach-a4-brief-card/`.

**Done**
- **Step 1 (#183):**
  - the components of plan 13.4 in `Design/`, each with a `#Preview` per state, built from the nine fixtures (Mara = 1, Jonas = 2)
  - the pure mapper `CoachBriefPresentation`
  - English and German strings
- **Step 2 (stacked on #183):**
  - the brief read, with a per-account cache, wiped on sign-out and deleted on a consent withdrawal
  - `CoachBriefModel`
  - Today's card under the three tiles and above My Day, behind `today.recommendation` (compiled off; Demo on in DEBUG only)
  - the Why sheet "How today was decided"
  - the status control is hidden until step 3

**Verified:** simulator only (iPhone 17, iOS 26.1).
- Unit and UI tests, run one class at a time.
- Previews in `build/previews/step1/` and screenshots in `build/previews/step2/` (local): default, AX3 and German.
- Not on a device. Nothing here needs one.
- **Not compared with the "RYFT · Coach" canvas:** this session couldn't open it. The owner compares; the artboards are listed in both PRs.

**Open**
- Steps 3–5:
  - the status sheet and control, the paused brief, status days in trends
  - coach rows in Fitness, Nutrition and Sleep (`app.structure_v2`)
  - the guardrail state
  - "Set up your coach"
  - the morning brief and guardrail notifications (A3's push keys)
- **Before the January privacy version:** `GET /v1/coach/decisions` in the data export, with the export offered before a consent withdrawal (API.md A4).
- Not done: an answer that lands after its caller was cancelled is dropped, which costs one extra read when you return to Today.
- Owner decisions:
  - German "Ruhiger" for Ease
  - German "Erholung" is both the Recovery tile and the brief's Recover row
  - stance "Recover" next to the row "Recover" on a guardrail day
  - the existing confidence marks (half for estimated, empty for missing)

**Blocked on config:** `today.recommendation` stays off until the platform serves A2 and the January privacy version is in force (D358).

## 2026-12-04 · Figma hand-over, step 1: the audit on a simulator

- Done (docs only, no code): every frame with a counterpart captured in demo mode on an iPhone 16 simulator (393 × 852,
  German, `app.structure_v2` and the other features on), 66 captures at 1x in `shots/` with `shots/index.md` (how each
  screen was reached, or why there is none). Codex compared the 61 frames with Figma's screenshots in five batches;
  ios-lead checked three entries per batch and corrected five (`review.md`). `audit.md` now has the comparison per
  frame (§5), 60 questions for the owner (§6) and the frames to change in Figma (§7).
- Found: 40 frames differ from their counterpart, 19 have none (goal and finish steps, status, live cardio, muscle
  sheets, photo log, weekly review, coach chat, RYFT Plus, the recovery detail), and 2 are in open PRs (`o8` in #182,
  `t4` in #184). 32 changes fall to the app (rule 6, mostly layout and grouping), 53 to Figma (served figures, privacy,
  the catalog's words).
- Open: the owner's answers to §6; `o8` and `t4` after #182 and #184; `p5`'s consent rows on an account. Seen while
  checking, not yet a bug: the Sleep and workout captures print 12-hour times under `de_DE`; check on a device set to
  German. Simulator only, nothing on a device.

## 2026-12-03 · Figma hand-over: frame index, tokens, first audit, muscle map spec

- Done (docs only, no code): `docs/work/2026-12-03-figma-handover/` with the 61 frames and their node links, Figma's
  variables and text styles against `Theme` and `Typography`, a first audit of each frame against the app, the muscle
  map's spec with its figures as path data (`muscle-map/muscle-map.json`), and the brief for the implementing and the
  reviewing agent. One question for the platform in `API_REQUESTS.md` → Muscle map.
- Found: the prototype was drawn without the app's code. Eight topics where the frames move, not the app
  (`audit.md` §1): first-run steps, the training load's two parts, the 18 muscles and three states of
  `DayDetail.muscles`, the language, text contrast, hit targets, the tab bar's two forms, served figures only.
- Open: the audit was made from the source at `8c6eebf`, not on a simulator; step 1 of the brief repeats it with
  captures. The frames that have to change in Figma.
- Decided by the owner on 2026-12-03: three muscle states as in the contract, colour strength from `sets_7d`, and the
  glass look for the whole app (`tokens.md` → Glass, with the contrast, Reduce Transparency and performance checks it
  needs). The frames were updated to match. Five smaller decisions stay open in `muscle-map/ui.md` §7.

## 2026-12-03 · RFT-195 the Release build signs in with Apple and Google

- Done: Release is `social` (Continue with Apple and Continue with Google only). Create account, Log in and password
  recovery are not reachable. Debug and the tests stay `legacy`. `AuthEntry.welcomeOptions` drives Welcome, with tests
  per entry, and a `Welcome · social` preview.
- Codex r1 fixes:
  - The committed `Config/Production.xcconfig` sets the entry per configuration, so a stale local `Release.xcconfig`
    archives `social` too. A compile guard (`ReleaseAuthEntryGuard.swift`) fails any other non-Debug build. `make archive`
    and CI's TestFlight job check the archived `Info.plist`, and `make lint` runs `check-auth-entry`.
  - In `social`, Log out on an email-only session opens Sign-in methods first: link now, or log out anyway with a
    warning.
  - A held legacy recovery marker is spent without the password form.
  - Google's identity-conflict redirect shows the conflict message, with no exchange.
  - The support recovery path for signed-out email accounts is in `docs/AUTH_ROLLOUT.md` (unverified).
- Codex r2 fixes:
  - Onboarding's "Use another account" (invite gate) and the account hint's "Use the other account" go through the
    same check as Log out: an email-only session in `social` gets a warning (add Apple or Google, or sign out anyway)
    and keeps its session until then. The `social` hint never says to log in with email. Tests in
    `LogOutSignInMethodTests` (model, hosted invite gate, hint text).
  - Every archive must be `social`, in any configuration and with `DEBUG` added: the compile guard reads the entry and
    the build action from `OTHER_SWIFT_FLAGS`. A real Debug `xcodebuild archive` fails in the `Ryft` target now. An
    optional Run Script phase for the owner is in `docs/AUTH_ROLLOUT.md`.
  - `check-release-auth-entry.sh` works in a temporary copy of the project and `Config/`, and checks that the
    developer's `Config/` is unchanged.
- Verified in the simulator: a Release build, signed out, shows only Apple and Google. Not on a device.
- Open (owner): the reviewer's way in. Proposal (a), the reviewer's own Apple ID plus an invite code and Demo data, is
  drafted in `docs/TESTFLIGHT.md` → Review Notes, pending the owner's answer. Hosted checks: `docs/AUTH_ROLLOUT.md`.

## 2026-12-03 · RFT-192 first run, PR 1 (gaps 1, 2, 3, 8)

- Done: "Not now" on Connect Apple Health defers the request (`health.introDeclined`); bootstrap, the launch observers
  and the foreground sync stay paused, and Today's Health hint offers Connect Apple Health. Today's and Profile's
  requests clear the deferral. The Health primer names the next screen and "Turn On All". A step indicator on every
  first-run screen counts only this account's steps (`FirstRunPlan`). The first run's splash caption shows after 1.5 s.
- Device only: the Health sheet after Continue, and after Not now → Today's Connect Apple Health.

## 2026-12-03 · RFT-192 first run, PR 2 (gaps 4, 6, 7)

- Done: one notification primer (`NotificationPrimer`, a lock-screen example with no health value in its title) as a
  first-run step after Apple Health, only while `push.enabled` and iOS hasn't asked; Today's second chance uses the same
  component (`PushPrePromptCard` and the first import's question are gone). "Not now" never asks iOS and keeps Today's
  card out of the same run. Tracker setup: Done is the one pill, Check sync a text action, the lead says when the first
  sync runs. `onboarding_step_result` (step, result), enum-only, tracked but not sent until a privacy version names it.
- Device only: the notification prompt after Continue.

## 2026-12-02 · Analytics: the fence let no batch through

**Done**
- Cause, proved by a test that fails on `main`: posthog-ios 3.98.2 builds the batch URL with `URLComponents` and an
  empty `queryItems` list, so it sends `https://eu.i.posthog.com/batch?`. `PostHogFence.blocks` wanted `query == nil`
  and cancelled every batch, the lifecycle events included. Debug logging is off, so no log said so. Fix: an empty query
  counts as none, and any query with something in it is still blocked. `PostHogFenceTests` builds the URL as the SDK
  does. It also runs the real SDK end to end, with a recorder right behind the fence, so nothing reaches the network.
- Ruled out: the `.required` read-back (the test passes against the real 3.98.2 config), `beforeSend` and the
  catalogue (an existing test queues `screen_viewed` through the real SDK), the start trigger (`setOptIn` starts the
  sink in the same launch), and the flush (the SDK's queue timer doesn't need swizzling).
- The privacy-version gate is now per event (`AnalyticsCatalog.namingPolicyVersions`). The sync events and Quick log
  are covered by 2026-11-28 and 2026-12-01. `recovery_checkin` by none: neither §7 names the check-in, so its set is
  empty and it never leaves (it stays listed, since an unlisted event passes).
- Codex review r1 (privacy), nothing queued outlives the rules it was captured under. posthog-ios 3.98.2 runs
  `beforeSend` only at capture, uploads a stored batch as it is, and keeps a batch the fence cancelled for the next
  flush, so the queue has to go:
  - The first start of each build drops the SDK's stored queue before the fence opens (`PostHogSink.queueBuildKey`).
  - The queue goes when eligibility shrinks: opt-out, sign-out, demo, a closed flag, and a policy or consent change
    that stops naming an event already covered (`Analytics.reevaluate`, stop and start again with the same id). What
    the queue may hold is kept in `defaults` (`analytics.queueCovers`), so a later launch under narrower rules, or with
    the gate closed, drops a queue an earlier process left. `observeInputs()` re-runs the gate when sign-in, demo or
    the consent standing change, not only at the next event; a withdrawal calls it directly.
  - A withdrawal, unanswered (`withdrawalUnresolvedSince`) or answered (`withdrawnAt`), closes analytics for every
    event, across relaunches.
  - A per-build drop that can't delete a queue file starts nothing (fails closed) and tries again at the next start.
  - Reviews (code-reviewer, security-privacy-reviewer, round 2 on the fix): the persisted coverage, the answered
    withdrawal, the fail-closed drop, the observation test and the bounded test waits came from them. Accepted as
    documented: a batch the SDK's timer already read into memory may pass if a restart reopens the fence within those
    milliseconds, like a batch already on the wire.
  - Sign-out and in-app deletion close the gate and drop the queue synchronously as they start
    (`AuthService.onLeaveStart`, `isLeaving`), before the push deregistration is awaited, until they end.
  - Real-SDK tests (`PostHogFenceTests`): a control shows a stored queue is sent at setup unless dropped; with the
    drop, an older build's queue, an opt-out, an unresolved withdrawal, a narrowed standing and a stalled sign-out
    send none of what was queued.

**Open (user):** a device run to see events arrive in PostHog (the PR has the steps). Verified only in the simulator so far.

## 2026-12-02 · Metrics audit fixes A1: one rounding rule, and the numbers shown wrong (RFT-173)

- Done: F-01/F-33 one rule (half away from zero, API.md:2981 / SCORING.md:551) in `App/Rounding.swift`, used by `Fmt`,
  `MetricSpec` and every display of a served number; `scripts/check-rounding.py` in `make lint`. F-02 volume as SCORING.md
  (body weight × factor − assistance, unilateral × 2), "–" when unknown; the session PUT's `volume_kg` is unchanged. F-03,
  F-11 (e1RM 0.1 kg), F-13 (RPE ≥ 1), F-36 (served day). F-04 bedtime strip on wall clock; F-06 fetch time kept, no plan
  for another wake (F-05's account zone reverted, below). F-07 raw night 20:00–13:00, main block, overlaps once. F-44
  unstaged minutes in the stack; F-46 missing summary days unknown. F-16 is #176's. Two contract questions in
  `docs/API_REQUESTS.md` (F-44, F-46). Each finding has a test that fails on the old code (`RyftTests/AuditFixes/`); the
  AuditD pins that moved: `halfKiloRounding` (tenths), `rawNightWindowStartsAt20…`, the volume tests take the exercise.
- Simulator only (unit tests). Device open: the bedtime strip and its VoiceOver on both clock-change nights, last
  night's card with a morning nap or overlapping Watch/iPhone records.
- Open: the rounding lint does not catch `String(format: "%.1f")` or an explicit `.toNearestOrEven` (review note).
- **F-05 reverted (owner's decision):** the sleep planner, Tonight, the wind-down reminders and the wake alarms are back
  on the phone's clock, weekly repeating alarms exactly as on `main` before #178. Removed: the account-zone calendar
  (`SleepSchedule.calendar(accountTimeZone:)`), the planner's zone tracking, `WakeAlarmPlan` (fixed instants), the zone
  observers in `RyftApp`, the one-hour grace pass, the `alarmsKnown` reconciliation for instants (`62ae1e7`, `5016b63`)
  and the fixed zone on bedtime reminders (`7d44d70`; they are floating wall-clock minutes again, like every other
  reminder). Why: the architect's narrow review found three ways the account-zone alarms leave no alarm ringing: a cold
  launch during a snooze (the first pass cancels the ringing or snoozed alarm), a zone change shortly before the wake
  while the plan request runs (the replacement skips that day's wake), and a pass within the hour after the seventh
  instant (no future alarm left). Kept: review 4's check (a cached plan only for its own wake date and minute, now on the
  phone's clock) and "as of" = fetch time. Test: a Berlin account on a New York phone gets planner, reminder and alarm
  on the phone's clock (`SleepFixesTests.plannerAndAlarmShareThePhonesClock`).
  **Follow-up:** an account-zone planner needs its own design (alarms that survive a snooze, a zone change and a week
  without a pass) and device tests (iOS 26 AlarmKit and below) before it ships.
- Architect's review, one fix round (tests in `RyftTests/AuditFixes/`, failing on fe7d1577 first): (1) wake alarms on
  the account's zone, reverted above. (2) `LocalSession.read`: History,
  the finish sheet, Strain and My Day show the served volume or SCORING.md's from the session's own body weight, never the
  PUT estimate or the profile weight. (3) the raw night's blocks take awake segments, as the scorer's. (4) a cached plan
  only for its own wake date and minute. (5) the import preview: the session's body weight or "–".
  Open for the owner: (a) whether SCORING.md also bridges a nap through an awake segment (asleep 01:00–09:00, awake
  09:00–09:20, asleep 10:10–10:40 is now one night ending 10:40); not checked against the platform's doc (outside this
  session's reach). (b) Strain and My Day look exercises up in the store, History in the library: an exercise only in one
  shows "–" in one place.

## 2026-12-01 · RYFT Age residuals from #171's review (RFT-142 follow-up)

**Done**
- VO₂ max: the measured reading and the expected value are checked against separate ranges. The expected value's range
  comes from the FRIEND formula (RYFT_AGE.md §3) at the answer's or the week's calendar age, over every profile
  `PATCH /v1/me` accepts (female or male, 25–350 kg). A valid value can be below 5 or below 0. An implausible value
  becomes nil and its row keeps its years, so the rows still add up to the total. An impossible what-if, a week with an
  impossible age, or a row with impossible years is left out (`RyftAgeBounds.sanitized`). Only a bad headline (age,
  calendar age, delta, range, trend, window, progress) hides the screen.
- Codex round (highs fixed): heart-zone minutes are never written to the day cache, so nothing on the iPhone keeps them
  past a withdrawal. Withdraw consent waits while an export runs. Review record: `docs/work/2026-12-01-rft142-followup/review.md`.
- Export: `GET /v1/age` is asked whatever the cached `age.enabled` says. When the weeks can't be included (`404`, `403`,
  timeout, `5xx`, an answer the app can't read), the file says `ryft_age.status: not_included` with a `reason` and a
  `note`. The share sheet, which "Export my data first" in the withdrawal confirmation also opens, says the same thing
  before sharing: the weeks are missing, and withdrawing erases them. `status: none` when RYFT stores none (`unavailable`).
- Export: every day carries `heart_zone_minutes` and `hr_minutes_awake` (D334, D336), `null` when RYFT holds none,
  never `0`. This closes #171's open item.
- Consent: a new point, "What RYFT calculates", names RYFT Age and heart-zone minutes (privacy 2026-12-01, D337),
  in English and German.
- Unit tests only (three classes run locally, CI runs the rest). Not captured: the consent screen's new point and the
  export notice. Both use existing components (`OnboardingPoint`, the meal-diary notice).

**Open**
- The consent list number (`ConsentState.bodyDetailsList`) is unchanged: no gate depends on the new point.
- From the review, not fixed: a `200` without `history` is exported as `included`. The consent point doesn't name
  `hr_minutes_awake`, the double weighting, or that the minutes are kept whether or not RYFT Age is available. The
  export note has one wording for every reason. `DataExportShareSheet` has no `#Preview`.
- `POST /v1/recompute` after a grant (#171's open item) is still open.

## 2026-12-01 · CI: pull requests on Avrea again, `main` and releases on the MacBook

- `ios.yml`: PR jobs run on Avrea (`avrea-macos-27-8-vcpu`); pushes to `main`, the nightly and manual runs stay on the
  Mac (`gh workflow run ios.yml --ref <branch> -f runner=mac|avrea`). TestFlight and CodeQL unchanged on the Mac. Avrea's
  Xcode Compilation Cache is off (`XCODE_XCCONFIG_FILE` unset; the build fails if it shows up). Forks still refused.
  Details: `docs/CI.md` → Runners. Verified by this PR's own run on Avrea (see the PR).

## 2026-11-30 · Sex and weight (RFT-142 PR 1)

- Done: sex and weight in About you, Profile → You → Body and baselines, and a once-per-account card on Today; shown
  only when `GET /v1/me` has the key `goal` (D306). A refused write never closes the sync gate; a stale consent shows
  the consent step and sends once after it (plan: `docs/work/rft-142/plan.md`).
- #170 Codex round 1: a sex or weight value leaves only under `ConsentState.coversBodyDetails` (fresh policy, a version in
  API.md's `NamesProfileBody` list, no withdrawal open, a confirmed grant this phone recorded from the consent list that
  names sex, weight and the Apple Health body mass), enforced in `AppState.patchUser`; clears always go. A `403` re-reads
  config and `/v1/me` before offering the consent screen. The write capability is this process's own `GET /v1/me`
  (`Repository.takesBodyFields`); a legacy answer ends it, the cached user is display only. A grant from an older build's
  screen asks again (D322). Open: each new privacy version that names them goes into `profileBodyVersions` as API.md lists it.
- Simulator only: the screens (`-RyftScreen body-details-card`, `body-details-sheet`, `profile-body-set`,
  `profile-body-unset`, `profile-weight`, `aboutYou`). Device open: the weight prefill from Apple Health, which needs the
  account's weigh-in sharing (today Nutrition's Apple Health weight).
- #170 Copilot round (2026-12-01): the Weight page's form is keyed by the account, so with the legacy Profile tab an
  A→B switch never shows or saves A's draft (`ProfileWeightAccountTests`); Profile shows a change held for consent; a
  held or in-memory save from Today's card hides it for the session only; sex and weight save errors keep their status
  and request ID behind Details. Verified in CI only (no local build that day).
- RYFT Age (PR 2) shipped as #171, below.

## 2026-12-01 · RYFT Age in Insights (RFT-142, PR 2)

**Done**
- The RYFT Age entry on Insights and the RYFT Age screen, behind `age.enabled`:
  - the age next to the calendar age, its range, and confidence as a word with `ConfidenceLine`;
  - the 28-day sentence;
  - one row per input;
  - up to three what-ifs;
  - the last 12 weeks;
  - "How this is calculated".
- Also: models and fixtures for every `GET /v1/age` example, previews, `-RyftScreen age-*` captures, and tests.
- Codex round 1:
  - `GET /v1/age` reports its `403` like every other request. The version in force (2026-12-01, platform #294)
    names RYFT Age, so a `consent_required` there closes the upload gate.
  - A withdrawal (confirmed or on its way), a new consent, a changed confirmed birth year or another account clears
    the answer and drops one still out (`RyftAgeViewModel.Basis`).
  - Answers with a number outside the contract's range show nothing (`RyftAgeBounds`). The formatters use checked
    conversions.
  - The export carries `ryft_age.history`, and the withdrawal confirmation says that RYFT Age history and heart-zone
    minutes are deleted (English and German).
- Verified on the simulator only.

**Open: must be done before RYFT Age is on for anyone**
- ~~The heart-zone minutes per day that a withdrawal strips are not in the export.~~ Done in the RFT-142 follow-up above.
- `POST /v1/recompute` for 180 days after a grant to a version that names RYFT Age. The app can't tell which version
  does; see `docs/API_REQUESTS.md`.
- Device: the screen with the user's own data once the flag and the consent are on for his account.

## 2026-12-01 · #164 on main after #163's merge, and the parking date of a second expiry (Codex r9 on #163)

- **Done:** `origin/main` (#163 squashed, #166, #167) merged into #164. Where they differed, #163's final rules on
  ownership, parking and `readScope` won: every outbox lookup is `storedSession` (never a parked row), and #164's own
  fetches (`requeueOrphans`, the exercise-held sessions) skip parked rows too: only `unpark` queues those. Adoption has
  one path, #164's `adopt` → `recover` → `requeue` (one save through `TrainStore.rewriteQueue`, which covers #163's
  round-4 one-save rule); #163's inline single-session `adopt` went. #164's evidence rule for custom exercises and its
  back-off are on top.
- **Done (Codex r9 on #163):** a second session expiry of the same account over a refused (owed) wipe dates the
  workouts it parks for the first time from itself, not from the first expiry: `WipeLedger.begin` writes its date on
  the entry (`Wipe.expiredAt`, in the ledger file, so a retry after a kill dates them the same), and `TrainStore.wipe`
  stamps `Wipe.workoutsParkedAt`. Rows parked already keep theirs. Test:
  `TrainResidualRiskTests.aSecondExpiryOverARefusedWipeParksAtItsOwnDate`.
- **Done (Codex against main, privacy):** Sync details' "held for a custom exercise" count (`exerciseHeldCount`) counts
  only the binding in use's workouts that the store's `readScope` admits. Before, demo or a signed-out user over a
  refused wipe saw the former account's count. The count is kept with the owner and scope it was made for and reads 0
  as soon as either changes, so no frame before the refresh shows the old one (Codex's narrow round). Test:
  `TrainSyncTests.aHeldWorkoutIsCountedOnlyForItsOwnAccount`.
- **Done (Codex against main, high 2, confirmed against API.md):** `GET /v1/exercises` lists archived exercises only
  with `include_archived=true`, and a `POST` of an existing id un-archives it and replaces its fields. The app now
  asks with `include_archived=true` (`APIClient.exercises`); the library caches only the unarchived ones, as before, so
  its list doesn't change. In the outbox's evidence (`exerciseNeeds`, the one choke point for recovery, a claim and
  Retry) an exercise the list has, archived or not, is there: never re-posted, and the workout goes naming it. So an
  archived exercise no longer holds a workout, and nothing waits for O2's Retry any more. Tests:
  `TrainSyncTests.anArchivedCustomExerciseIsThereAndNeverPostedAgain` (fails with archived read as absent),
  `aListWithOneArchivedAndOneMissingPostsOnlyTheMissingOne`, `APIClientStatusTests.theExerciseListAsksForArchivedOnes`.
- **Open:** activities and manual sleep parked by such a second expiry still date from the first (`Wipe.since`), the
  same early deletion; not Train, left for the owner.
- **Open, Codex highs left for the owner (data loss, not fixed here):** (1) a refused explicit sign-out, the same
  account back, then an expiry: the ledger keeps the sign-out's reason, so a kill before parking lets `StoreReset`
  erase the newer unsent workouts. (3) A completion the server committed but never acknowledged: recovery's `PUT`
  reopens it, which the server refuses (422), so later local edits stay unsynced. And the medium: the HTTP client
  retries 429/503 itself, so a long `Retry-After` can be cut short.

## 2026-11-30 · Train outbox: O1b orphan requeue + O3 per-op backoff (RFT-127, #164), Codex rounds 1 and 2

- **Done:** #163 (RFT-124) merged in; the merged `drain`, `enqueuePut`, `retry`, `refreshCount` keep both rule sets.
  1. O1b (`requeueOrphans`) only requeues a session whose owner is known (`owner(of:)`: on record, or the demo list) and
     is the binding in use, for that owner. An ownerless one is #163's legacy path (adopted on evidence, else
     quarantined); `uploadedTo` no longer filters anything.
  2. Every recovery (O1b, adoption, claim) and Retry goes through `requeue`: every PUT/complete of the session of any
     binding (not one in flight) is deleted, then a PUT of the current document and its completion are queued, in ONE
     save (`TrainStore.rewriteQueue`). A surviving older-build completion never goes without the current PUT ahead.
  3. Automatic recovery (O1b, the demo list's adoption) re-creates a custom exercise for an account only when it's
     known missing (`POST /v1/exercises` upserts and un-archives, T12; no create-if-absent call). Evidence: that binding's
     `GET /v1/exercises` answer this launch (`TrainLibrary.refresh` → `exercisesListed`, in memory, keyed by owner),
     which lists archived exercises too (round 2, B1). Listed unarchived: no POST. Absent from the list: its POST is
     queued ahead of the workout, in the same save. No list read yet, or listed archived: the workout is queued but held
     with a stored local refusal `UploadAttempt.exerciseUnconfirmed` (`local.exercise_unconfirmed`, `state(of:)` →
     `.failed`), counted in Sync details → Workouts (`exerciseHeldCount`; en/de copy: RYFT hasn't confirmed yet that
     the custom exercise is in the library, and the workout waits on this iPhone). A later list that has it unarchived,
     or lacks it (POST queued ahead), releases it; Retry clears it and may queue the POST (the user asked); an edit keeps
     it. What the user asks for never holds: "Send to my account" (`claimUnownedSessions`) queues the POSTs of the
     custom exercises the account's list doesn't show unarchived ahead of the claimed workouts, as Retry does. Demo's in-memory platform starts over each launch, so demo recovery still queues the POST; Demo data off and
     the demo discard drop the demo's list.
  4. Server-directed waits: a 429 (its backoff) or any `Retry-After` holds the whole binding (`serverHolds`, persisted in
     `defaults` under `train.serverHolds` as binding id → [set at, until], capped at 24 h). Within a launch the hold
     runs on `AppClock.uptime()`, so setting the clock back doesn't stretch it (round 2, S1); at launch a hold set in the
     future or with more than 24 h left is dropped. Edits and Retry don't clear it; a new instance on the same defaults
     honours what's left. An account change drops the bindings that ended; Demo data off and the demo discard drop
     demo's.
  5. A transport failure with the path up (or no monitor) arms a replay on the app clock at `RetrySchedule`'s pace
     (30 s, 2 min, 10 min, 1 h cap), and the session reads "retrying" meanwhile, not offline (round 2, S2); any answer
     clears it. With the path down nothing is armed: NWPathMonitor starts the replay when it's back.
- **Open:** Train's Retry isn't wired in the UI yet, so a workout held for an exercise its account's list shows archived
  waits until O2 brings "Couldn't sync" + Retry (or a "Send anyway"); Sync details names it. The platform has no
  create-if-absent for exercises: one would let recovery settle the archived case without the user (API_REQUESTS, not
  filed here). Device check: none beyond #163's (no HealthKit here).

## 2026-11-30 · Train ops carry their session's owner (RFT-124)

- **Done:** every Train session records its owner when it starts (`LocalSession.owner`: the account's id or "demo"),
  and each of its ops is queued for that owner and sent only through that owner's binding. An account's workout that
  goes on while Demo data is on keeps its sets and completion queued for the account; they go once Demo data is off,
  also after a relaunch. A demo workout's ops never go to the account. Switching Demo data now also starts Train's replay.
- **Done (Codex round 1, `docs/work/2026-11-30-rft124-codex-r1/plan.md`):** a session's owner comes only from positive
  evidence: `owner`, else the demo list (`uploadedTo` is only the DELETE target now). An earlier build's session with
  neither and something to send is adopted when the demo list or the bound account's `train.sessions` cache names it
  (owner written; its PUT/COMPLETE ops from any binding replaced by a PUT, then a COMPLETE, for that owner; a custom
  exercise queued only for another binding queued for it, ahead), at launch, at the start of every replay pass, and
  in `demoModeChanged` / `discardDemoSessions` on the demo list alone. Otherwise it's **quarantined**: sent through no
  binding (signed out included), its ops kept (Demo data off no longer batch-drops demo-tagged ops of such a session),
  `state(of:)` is `.failed(.ownerUnknown)`, `quarantinedCount` drives a warning and "Send to my account"
  (`claimUnownedSessions`, an account binding only) under Sync details → Workouts; Retry doesn't claim one (only that
  confirmed action does). A
  completion's answer is merged with the local sets (`SessionMerge`); a newer local set queues a PUT. A custom exercise
  made in a workout's add or replace sheet is queued for the workout's owner (`queueExercise(_:forSession:)`).
- **Verified (simulator only):** zero warnings in our code; `TrainOpOwnerTests` (both switch directions, replay after a
  relaunch from the file store, an older build's ownerless store quarantined then claimed, claims without an account,
  `uploadedTo == demo` adopted only when listed, PUT before an adopted COMPLETE, a stale completion answer, a custom
  exercise mid-workout during Demo, Sync details' count) and the Train outbox, consent, demo-exit, wipe,
  schema-upgrade and side-switch suites.
- **Done (Codex round 2, 2026-12-01):** (1) the account's `train.sessions` cache is no longer evidence: a build before
  P1b could upload a demo workout's partial copy to the account and queue its newer writes for demo, so only the demo
  list adopts; every other ownerless session waits for the claim in Sync details. (2) A session **expiry** keeps the
  quarantined workouts (the only copy) with their sets, the custom exercises they use and an owed completion's body
  weight, marked `parkedFor` the leaving account (`TrainStore.wipe`, like §8.4's parked activities): hidden from every
  Train query, the library and the outbox, never claimable by another account; the same account signing in again
  (`AppState.accountWillChange` / launch → `TrainStore.unpark`) gets them back quarantined, and nothing goes until it
  confirms "Send to my account". **Sign-out and account deletion keep today's behaviour** (everything Train goes): the
  user chose to leave or to delete, nothing on this phone says the workout is that account's, and parking it under the
  account would keep possibly-demo health data past an explicit sign-out. Another account's sign-out also takes what an
  expiry parked (as for activities); another account's expiry keeps it, still parked for its own account.
- **Verified (simulator only, round 2):** `TrainOpOwnerTests` (history match never adopts, listed or not, then claimed;
  expiry → another account sees, queues and sends nothing → same account back → confirm → exercise, PUT, COMPLETE; sign-out
  and deletion still wipe).
- **Done (residual risks, 2026-12-01, `TrainResidualRiskTests`):** (1) a wipe with no recorded reason while the last
  account's id is still stored and no sign-out or deletion was written down (a kill between the SDK dropping the
  session and the expiry being recorded) is that account's expiry: its unsent workouts park (`AuthService.clearTheWay`).
  (2) A discard closes the workout and starts the replay only once its save is accepted; a refused save is rolled back,
  and the live workout shows "This workout wasn't discarded" with Try again (English and German). (3) Parked workouts
  carry `parkedAt` (the wipe's first attempt); at launch and in the nightly compaction, those parked over 30 days go
  (`TrainStore.deleteExpiredParked`, reads first); a refused deletion leaves them parked and hidden, and the next launch
  tries again. A discard and that deletion save what's pending first, so a refusal rolls back only their own
  changes. Accepted edge: a sign-out or deletion whose ledger write itself failed (full disk), then a kill after the SDK
  dropped the session, reads as an expiry, so that account's unsent workouts stay parked for 30 days.
  `SignInHoldTests.aTruePassAfterARefusalDoesntEndTheDebt` expected a row that round 4's first save now
  writes before the batch delete takes it; the test, not the hold, was out of date.
- Device check: let a session expire with an older build's workout quarantined, sign in again.
- **Open:** a quarantined workout from an earlier version that was a demo one can only be claimed for the account or
  left; there's no "discard" for it in Sync details yet (History's discard still removes it). Device check: after
  updating over a build from before RFT-124 with a workout queued, Sync details names it and "Send to my account" sends it.

## 2026-11-27 · Analytics: the PostHog SDK on the typed allow-list (#137 + #150)

- #137 (posthog-ios exact 3.98.2, `PostHogSink`, `PostHogFence`, the onboarding opt-in step, ADR 0026) is merged with
  `main` (a merge, no force-push), and the "Open (integration with #137)" list below is done:
  - `beforeSend` (`PostHogSink.sanitized`) has no list of its own: a key `AnalyticsCatalog.isDeniedKey` names drops the
    whole event; the lifecycle events keep only `sdkPropertyKeys`; our events keep `sdkPropertyKeys` and their own keys,
    and their own part has to pass `AnalyticsCatalog.check` again; every other event and key is dropped.
  - `personProfiles = .never`; `configuration(for:)` asserts `AnalyticsSDKSettings(config) == .required`
    (`AnalyticsSDKSettings.init(_: PostHogConfig)`), and a test pins it.
  - The opt-in copy (onboarding step, Profile → Privacy) names food search, logging and Sync now, English and German.
  - `PrivacyInfo.xcprivacy` declares Performance Data (not linked, no tracking, Analytics) for `latency_ms` and
    `duration_ms`; `docs/APP_STORE.md` lists it for App Store Connect.
- User decisions (2026-11-27): opt-in, also in the beta; anonymous per-install ID, never `identify`; interactions only;
  PostHog EU; "Discard client IP data" on; retention 12 months; DPA accepted.
- Verified: the simulator build has zero warnings in our code. Unit tests: see the PR (CI runs the Unit plan). Nothing
  has reached PostHog yet: the simulator gets the no-op sink, and `analytics.enabled` is off by default.
- **Open (user):** a Debug device build launched with `-RyftAnalytics`, the flag on and `analytics` in the config: opt
  in, watch PostHog's live events (only catalogue events and the three lifecycle events, no `$device_id`/`$locale`),
  opt out, and check that nothing more arrives. App Store Connect → App Privacy: add Performance Data next to Product
  Interaction and Other Usage Data (`docs/APP_STORE.md`). The privacy policy names PostHog EU.

## 2026-11-29 · Fitness sections (P4)

- **Done (behind `app.structure_v2`, default off):**
  - Fitness shows Training load (cardio and muscular), Cardio fitness (VO₂ max and its 7-day change, HR recovery) and
    Muscles (freshness per muscle, front/back) between the strain tiles and Train.
  - All three come from the C1 contract (D304): optional decoding with fixtures from API.md. A section shows only
    with its data, and with fewer than 21 days the load part says "Building your baseline". Day counts decode exactly:
    a fractional or negative `days_with_data`/`window_days` makes the part unavailable, never rounded into a band.
  - Codex drafted it and the lead reviewed it. Plan and review: `docs/work/2026-11-29-structure-p4/`.
- **Verified (simulator only):** zero warnings; 74 unit tests (both Fitness suites, Decoding, MirrorDecoding,
  Repository); `StructureV2UITests`, including the new Fitness test, with the flag on.
- **Not verified:** decoding against a real server, because the server serves none of the fields yet (platform
  #268, #269, #271). Also not checked on a device: the sections at AX5 and with VoiceOver.
- **Not shown yet:** `active_min` (decoded, no tile in the brief) and the 28-day load chart.

## 2026-11-29 · Nutrition tab layout (P3)

- **Done (behind `app.structure_v2`, default off):** the Nutrition tab's own day: day header (previous, next, Today),
  intake summary vs targets (energy, protein, carbohydrates, fat; tap → all nutrients), score, meals by type with an
  add button that opens the editor for that meal and day, Log meal and Scan barcode, a 7-day energy strip from the
  existing summary call. Only existing routes (`daily`, `meals`, `goals`, `summary`). Flag off: Today's pushed diary
  unchanged. Plan and review: `docs/work/2026-11-29-structure-p3/`.
- **Left out:** net energy (C1, not served); Recent/Favourites (no list route in the app; only a favourite toggle).
- **Verified (simulator only):** see the PR's CI. **Open:** the device checklist in the PR.

## 2026-12-02 · Morning check-in beta

Behind `recovery.checkin`. Plan and review: `docs/work/2026-12-02-checkin-beta/`.

- **Done:** Today shows the check-in estimate in the Recovery arc (dashed) and tile ("Estimated" + source) when there
  is no wearable recovery for the day. Past check-ins (30 days) can be viewed and deleted with the flag off; answers
  within 14 days can be edited with the flag on. Nutrition coaching uses `readiness_display`.
- **Fix round 1 (Codex review of `ddbba71`, `fix-r1.md`; owner decisions 2026-12-02):** no `recovery_checkin`
  tracking (not measured). A new check-in composes bed and wake on the phone's clock; `{date}` follows the wake and
  that offset, refused outside the account's 14-day window (`AccountClock` serves only that window and the history
  range). A draft is stored only with confirmed consent (or a policy not yet re-read) and the flag on; flag off or a
  consent refusal drops queued drafts. Erasure: the intent is kept per account until RYFT confirms the DELETE (lost
  answers, flag off, sign-out); stale status reads after it are ignored. Past check-ins for every signed-in account.
  Today and the widget read the day's newest score (`Repository.latestScore`).
- **Verified in the simulator only (iOS 27.2):** the check-in unit suites and the Demo UI test (save → Estimated →
  Past check-ins → delete). The full unit plan locally: 15 layout failures, identical on main's code, because the
  licensed fonts are missing from this checkout; CI has them. Nothing on a device yet.
- **Open:** the second occurrence of a DST night's repeated hour (F-56); an answer only in the outbox isn't listed in
  Past check-ins; the nits in `review.md`. Travel: the Today card and ring stay on the account's day, so an answer
  saved for the phone's other day shows in Past check-ins (and seeds the sheet), not on the card.

## 2026-11-27 · Recovery without a watch (main merged in 2026-11-29)

Behind `recovery.checkin` (off; contract: platform API.md "Recovery without a watch", platform #260). Plan and review:
`docs/work/2026-11-27-recovery-checkin-ui/`.

- **Done:** the Today check-in card and sheet (24-h sleep dial in 5-min steps with haptics and two VoiceOver-adjustable
  handles, sleep quality, how recovered, soreness, Save/Skip), an account-bound outbox (offline, transient, `401`,
  `404` and `consent_required` keep the answer; `422` shows inline), wearable wins (no check-in on a wearable or
  superseded night), session RPE on the workout's detail (a prompt without heart rate) and after a Train session with a
  `workout_id`, the consent copy naming what the user enters, `recovery_checkin` and `feature_used.session_rpe_saved`
  (tokens only), English and German.
- **Verified in the simulator only:** unit tests (dial math incl. Berlin DST, Kolkata, LA; store; RPE; decoding) and
  the Demo UI test with the flag on. Nothing on a device yet.
- **Review round 2 (2026-11-29, Codex, verified):** recovery writes ask the shared upload gate before every attempt;
  the outbox commits before the sheet closes; sheets open only on the wake day, seeded with the queued answer; DST
  endpoints keep their instants; a remote off closes what's open. Details: `review.md`.
- **Review round 3 (2026-11-29, Codex second pass, all six confirmed and fixed):** the gate is checked again at
  dispatch, on every attempt (check-in and RPE); there is no PUT without a committed outbox; a replay first reads the
  server's answer and never overwrites a newer one (`API_REQUESTS.md` RC1 asks for a conditional PUT to close the last
  window); an open sheet closes, and refuses to save, when its wake day moves on; a gate-open during a load drains the
  queue; queued answers expire only on the account's day, with a notice. Diagnostics now template recovery days
  (`/v1/recovery/checkins/{day}`), reversing round 2's C6 after platform #265. Simulator only.
- **Blocked on the platform/operator:** the flag stays off until a published privacy version names the check-in
  (#252) and the tester is on the allow-list.
- **A4 (2026-11-29):** with `app.structure_v2` on, Quick log's Add sleep opens this check-in when `recovery.checkin`
  is on and the night has no tracker sleep (`offersSheet`, a status read), else the manual Add sleep where My Day
  offers it. `QuickLogSleepRouteTests` cover the four flag combinations; both flags off is main's behaviour.
  Simulator only.
- **Review round 4 (2026-11-29, Codex's last pass, both highs fixed):** the sheet captures RYFT's revision when it opens
  and carries it through Save and the outbox; an online save from the sheet reads RYFT's answer first and, if it changed
  elsewhere, keeps the draft open with a notice and sends nothing. The last dispatched body is on disk next to the draft
  until its outcome is known, so a lost response followed by a correction replays. Simulator only.

## 2026-11-28 · App navigation (P2)

- **Done (behind `app.structure_v2`, default off):** tabs Today · Sleep · Fitness · Nutrition · Insights; + (Quick log)
  and the avatar (Profile sheet, #151's sync state as a badge, long-press sync menu) on every tab's header; one Quick
  log sheet with six actions; the analytics tokens. Plan, decisions and review: `docs/work/2026-11-28-structure-p2/`.
- **Verified (simulator only):** #155's CI is green: Unit plan and UI smoke, i.e. the flag-off smoke unchanged plus
  `StructureV2UITests` with the flag on. Zero warnings, `make lint` (en + de complete). Code review: flag off == main.
- **Open:** the device checklist in #155, never run on a device. #153 wires the morning check-in into Add sleep (A4,
  above).
- **Needs the platform:** `app.structure_v2` in the config's flag list (off), and the privacy-text line for
  `quick_log_action` in the next privacy version.

## 2026-11-27 · Profile groups (P1)

- **Done:**
  - Profile has five groups (You · General · Data · Resources · Legal), one level of sub-pages and Log out at the bottom.
  - Account deletion takes two taps, in two places (Account; Privacy and data → Your data).
  - Devices and sync is one page whether or not `devices.setup` is on: status tile, trackers, Apple Health, the
    strength-to-Health toggle, Sync now on #151's coordinator, and Advanced (rescore, Demo data; catalogue and flags in
    Debug builds).
  - Licences credits BLS 4.0. Nutrition settings has three groups: Targets · Scoring · Data.
  - Codex drafted and ios-lead reviewed: `docs/work/2026-11-27-profile-groups/`.
- **Verified in the simulator** (iPhone 17 Pro, iOS 27.2):
  - Build with zero warnings, `make lint` (English and German).
  - The Profile, consent and body-settings unit suites pass.
  - UI smoke: see the PR.
  - `FocusedPolishHostedTests` (Train, not touched here) fails on this Mac's simulator under load.
- **Open:**
  - Device check of the new paths (PR checklist). Rate RYFT's prompt only shows on a device, and iOS limits how often.
  - "How RYFT scores": the app has no "how it works" links yet.
  - Sex, weight and goal under You wait for C1. The RYFT Plus slot waits for StoreKit.

## 2026-11-27 · Today’s sync indicator

- Today's header has a sync button (syncing, up to date, stale, error; a long press lists each source's last sync). Today's button, pull to refresh, Profile → Sync now and the quiet foreground sync (> 5 min since the last) go through one `HomeSyncModel`. Green only after `freshness` is `current` and today was reloaded (API.md → The sync button, D297).
- Drafted by Codex, reviewed and fixed by ios-lead (the PR lists what changed and why). Unit tests and the new UI test (`HomeSyncIndicatorUITests`, UISmoke) pass on an iOS 27.2 simulator; 16 AX3/320-pt layout tests in other screens fail there and are left to CI's simulator.
- **Simulator only:** haptics, the long-press menu with a real Garmin source, HealthKit permission errors, and the server's `sources`/`freshness` (not served yet; absent fields read as an older server). Device check open.

## 2026-11-27 · Analytics: a typed allow-list and the nutrition and sync events

- `AnalyticsCatalog` is the one list of every event, key and value. `Analytics.deliver` checks each event against it
  before the gate. A deny-listed key, an unknown or missing key, a value off its list, or an email-like or free-text
  value never reaches the sink, and Debug builds assert.
- `AnalyticsSDKSettings.required` pins the SDK settings: replay, autocapture, screen views, rage clicks, surveys,
  flags, push capture, crash autocapture and swizzling are off; person profiles are `.never` and nothing is ever
  identified; GeoIP is off; lifecycle events are on.
- `nutrition_food_logged` sends one event per distinct combination per saved meal, never one per food. Per-food events
  with timestamps would add up to a meal log (privacy review).
- New events, all as tokens: `nutrition_search_completed`, `nutrition_food_opened`, `nutrition_food_logged`,
  `nutrition_diary_reopened`, and `sync_triggered` / `sync_completed` for Profile → Sync now. The existing events
  were checked against the "interactions only" rule, and none changed. See `docs/ANALYTICS.md`.
- Verified in the simulator only: the build has zero warnings, and 231 tests in 12 suites pass. Nothing has been sent,
  because the SDK isn't on `main` (#137).
- **Done in #137 (see above); was open (integration with #137, whichever lands second):**
  - `beforeSend` runs `AnalyticsCatalog.check` for our events and keeps only `sdkPropertyKeys` on `sdkEventNames`;
  - `personProfiles = .never`, and `configuration(for:)` asserts `AnalyticsSDKSettings(config) == .required`;
  - the opt-in copy (the onboarding step and the Profile toggle) names food search and logging and Sync now;
  - the manifest declares Performance Data (not linked, Analytics) for `latency_ms` and `duration_ms`.
- **Decided (user, 2026-11-27; legal #252):** retention 12 months, DPA accepted, "Discard client IP data" on in the
  PostHog project.

## 2026-11-26 · Nutrition meal navigation

- Back clears the destination that opened the meal editor. From food search opened inside a review, Back returns to that review and keeps its items. From Today quick log, cancelling the new meal returns to Today.
- The final simulator snapshot passed 137 unit and six Nutrition UI tests. It includes cancelling food search with the keyboard open from both Today and the diary, and returning from a reopened meal while retaining its original portion.
- Device results, from a separately signed offline preview build that is not in this repo:
  - passed: search, the default 182 g, ½ small = 74.5 g, save and reopen, quick-add and undo;
  - failed: Back in the meal editor, which this change fixes.
  - The candidate's notes also say that the offline preview passed search Back with the keyboard open, and Back from a reopened saved meal, on iPhone 16 Pro with synthetic meal records.
- Landing review (#148): a save or delete that finishes after Back closes only its own editor. The back swipe from Add food keeps a reviewed draft. A definitive 4xx unfreezes Retry save. One six-decimal quantity rule applies everywhere. USDA `carbohydrates_total` counts as carbohydrates. Portions without `sort_order` keep the server's order. All simulator-verified (unit tests and `NutritionUITests` 7/7).
- **Open (device):** retest on a normal signed build against the live account:
  - the header Back;
  - the swipe back from Add food with an unsaved item;
  - a save still in flight while you go Back and open another meal;
  - Coaching → suggested food → Back;
  - the quantity sheet's Back and Apply.
- **Open (production API):** validation. The contract is ryft-platform#248 (D284). The portions show only once the platform's step-2 feature build is live.
- In this repo since 2026-11-26: PRs #147 (the open-beta snapshot) and #148 (this work).

## 2026-11-25 · Everyday Nutrition portions

- Live search shows the available catalog amount and calories. Quick add uses the last reusable selection or an explicit catalog default. Undo or edit the quantity before saving. Foods without either selection open their amount controls.
- German Apple fixture sizes are 149, 182 and 223 g. Choose a household size, tap a multiplier, type a fraction, or use the step controls. Grams and supported milliliters remain available. The editable preview shows energy and macronutrients from the available references. Platform calculates the saved values.
- The meal editor reopens saved portions with their original amount and label. The detail page shows publisher attribution when the catalog supplies it. Meal writes to the previous API omit the added language field when detail metadata is absent.
- The local iPhone 17 Pro simulator build passed 137 unit and six Nutrition UI tests on iOS 27.2 using synthetic data. The German amount screen was captured and checked against the RYFT brand board. Production API and signed physical iPhone verification are separate release gates.

## 2026-11-25 · German Nutrition diary candidate

- German app language requests a German food catalog. The market keeps Germany, Austria, or Switzerland when applicable and uses Germany as the default for German elsewhere.
- Food detail prefers the localized catalog name and offers source-backed portions, grams and supported volumes. Quantity changes update a separate estimate. A saved diary entry still uses Platform's nutrient calculation.
- Food issue reports use the existing authenticated feedback endpoint and contain only the public catalog record ID in the message.
- The new `nutrition.diary_enabled` flag opens the diary and totals. The existing `nutrition.enabled` flag retains the full pilot with scores, coaching and optional imports. Signed-in accounts can stop sharing weigh-ins and delete previously uploaded glucose via Profile → Privacy → Nutrition privacy even when both flags are off.
- German catalogue and Simulator acceptance, English fallbacks outside reviewed surfaces, the signed physical App and production API scope still need release verification. No App release or production change was made.

## 2026-11-25 · RYFT-08 account changes during auth

- Account deletion keeps the account generation that opened the confirmation through the action's task, push cleanup and bearer acquisition.
- Platform requests accept a Supabase bearer only for the published account, including refresh. Regression tests cover an unpublished SDK session and account switches during deletion preparation.
- Simulator and physical device validation remain open for the isolated fix.

## 2026-11-25 · Nutrition and wearable release candidate

- The candidate includes the current consent-onboarding update from main. The user’s existing health-data consent and upload gates apply during tracker onboarding.
- Nutrition meal search and save, direct-provider onboarding and launch dismissal have UI smoke coverage. The simulator fixture holds the launch overlay open for the dismissal test.
- The Garmin Personal API preview is available in Debug builds. A live Garmin activity list was verified on iPhone over USB. Garmin and Suunto partner sign-in depend on provider availability returned by Platform.
- Nutrition stays on the existing allow-list. Use the allow-listed account for a TestFlight smoke pass covering search, save, camera barcode access and the opt-in HealthKit inputs.

## 2026-11-24 · Nutrition diary and coaching

- Today opens Nutrition when the signed-in account has `nutrition.enabled`. The diary uses the account time zone and shows partial nutrient coverage, score components, meal glucose windows, and seven days of history.
- Food search, barcode entry and scanning, private foods, meal edits and deletion, and nutrient targets use the released Platform routes. A pending meal retains its exact create request for a safe retry.
- **Log meal** opens the editor. If an earlier save is pending, the diary offers **Retry save**. New requests use whole seconds so the local draft and the API request agree on the meal timestamp.
- Coaching shows the training-day plan, readiness, fueling targets, energy-availability guardrails, recovery factors, and suggested foods. Nutrition settings include the opt-in recovery profile, training goals, session feedback, and reviewed glucose import from CSV or Apple Health. Sharing Apple Health weigh-ins is a separate opt-in.
- Passed 46 selected simulator unit tests, the score/search/meal-save UI test, 20 focused Nutrition and sync regression checks, and `make lint`. A signed local Debug build was installed and launched on the iPhone 16 Pro.
- Production remains at 0% rollout with one allow-listed account. Use that account with Demo data off, then open **Today → Nutrition**. Production returned HTTP 200 for food search and food detail, and HTTP 201 for a meal save after the timestamp fix. Camera permissions and Nutrition-specific Apple Health reads need an on-device check. The App stays local.

## 2026-11-24 · Direct wearable connections

- Profile → Devices & sync now shows the Platform's Garmin and Suunto catalog, connection state, data capabilities and latest received data. Account linking uses the system authorization browser and an account-bound Platform confirmation. Disconnect asks before deleting direct data.
- The production Platform release is deployed. Garmin and Suunto direct connections remain disabled pending partner onboarding. The production `devices.setup` flag is unset. Use the existing Debug launch override for local device testing.
- The iPhone 18 Pro simulator passed 62 selected unit tests and two UI tests, including the existing tracker setup flow. The direct connection UI also passed on iPhone 17e at Accessibility Medium. The local App lint and entitlement checks passed. The iPhone 16 Pro is paired over USB. The signed Debug build contains the wearable screens, and the RYFT app was observed running on the phone. With Demo data off, Tim confirmed that Garmin and Suunto both show Coming soon, the last status stays visible offline and refreshes after reconnecting, and Check sync finds the expected Apple Health data.
- The App changes are local. [iPhone installation and testing](DIRECT_CONNECTIONS_TESTING.md)

## 2026-11-24: Nutrition catalog client

- The App can call the Platform's authenticated food search, barcode lookup, food detail and portions endpoints. The `nutrition.enabled` flag defaults off.
- Catalog fixtures cover German names, barcode leading zeros, pagination, provenance, explicit nutrient zeros and unknown measurements. The App and tests built successfully, and all 38 tests in the catalog and APIClient status suites passed on iOS 27.2. `make lint` passed.
- The catalog later became the search provider for the diary above. [Local App test and catalog smoke commands](../../plattform/docs/architecture/nutrition/07-implementation-roadmap.md#run-the-app-catalog-tests)

## 2026-11-22: hotfix, a record the platform refuses no longer stalls the sync

- **"sync: a workout without a duration no longer stops syncing"** (`fix/sync-invalid-workout`):
  - The cause: one account's sync answered `422 "workouts[0]: end must be after start"` on every run. A zero-duration workout in Apple Health refused the whole page, its anchor never moved, and the backfill of the streams after it never finished.
  - The fix: `Sync/SyncScreen.swift` leaves out what ingest's `validate()` would refuse, judged on the wire values (whole seconds). An over-long `source_bundle_id` or version is sent as nil. Workout pages are capped at 5 000. Sync details and Report a problem show `invalid N` per stream (counts only).
  - Verification: unit tests against a fake platform that applies `validate()`'s rules, written from the Go source, plus mutants. **Simulator only:** not yet seen on a device with a real zero-duration HealthKit workout. The affected account is the real test once it updates.
  - Platform: SV1 in `docs/API_REQUESTS.md` (P1). Ingest should ignore an invalid record, not refuse the request; only that protects builds already in the field.
  - Follow-ups:
    - **Stall-proofing:** an ios-architect note on bisecting a refused page, and on non-finite values that make `JSONEncoder` throw before any request is sent.
    - **Report a problem:** the "What's included" list could mention the count.

## 2026-11-23: the demo's days stay frozen at launch (`fix/midnight-index-crash`)

- A hosted test run that crossed 00:00 trapped in `MockData.todayDetail.workouts[0]` ("Index out of range"): the mock's nights are built once, at the first read, and `todayDetail` read `.now`, a day the table didn't have. `todayDetail` and the other mock reads now anchor to the day the nights were built for, so they can't trap.
- Unchanged for users: the demo's days stay frozen at launch, so an app left open past midnight shows the new day empty until relaunch, as before.
- Follow-up: roll `MockData` and `MockTrain` over together, keyed by absolute day (the workout→session links need both to move at once).

## 2026-11-22: N3, local reminders (`feat/reminder-scheduler`; its plan and design merged as #136)

Plan and design: `docs/work/2026-11-22-notifications/` (design.md §3–§5, §7, §9–§12; ADR 0024).

- **Done:**
  - `ReminderScheduler` (`Ryft/Push/`) is the one writer of RYFT's local requests: bedtime's wind-down, the journal
    reminder and the "not syncing" fallback. Each kind is a pure plan, and a pass diffs the plans' wishes against
    what the scheduler put on iOS. It reads iOS's pending set once per process. A pass that changes nothing makes no
    system call.
  - **Journal reminder:** on by default at 09:00 once habits are chosen. It covers the next 3 mornings as
    `journal.<asked day>`. An answered day has none, and saving or reading it answered (also from another device)
    removes it, pending and delivered, at once. It is held until quiet hours end. A tap opens the journal sheet on
    that day (`/journal/<day>`). Delivered ones about a day other than yesterday go on app active.
  - **"Not syncing" fallback:** `sync.stale.1` and `.2`, 20 h and 72 h after the last successful sync, between
    09:00 and 21:00 and outside quiet hours. Only when the server's `SYNC_STALE` can't reach this iPhone: when
    `push.enabled` is off, notifications aren't allowed or this account's registration isn't accepted.
  - **Accounts:** the sign-out wipe removes every pending and delivered notification and the wake alarms.
    `notifications.owner` catches what a kill or a store-only retry left. Demo data freezes the account's reminders.
  - **Presentation:** every category has a placeholder for hidden previews. A local notification for another account
    (or arriving in Demo data, the wake notification excepted: it carries no data) isn't presented and opens Today
    only (`PushPresentation`).
  - **Bedtime:** it now offers its reminders to the scheduler (`offerBedtime`). The wake notifications are removed by
    their fixed ids.
  - **Round 2** (`review.md`): the journal reminder and the fallback ship dark behind `notifications.reminders` (off;
    not known yet keeps what's scheduled) and pause while consent is withdrawn or refused. A session that ends clears
    Notification Center and unregisters APNs; an expiry keeps the journal setting. The wake notification below iOS 26
    carries its account and the `WAKE` category, so it shows while RYFT is open. An earlier build's bedtime reminders
    survive the update's first launch; the calendar follows the time zone; nothing is added while notifications aren't
    allowed; a pass remembers its store reads. Notifications never open the sign-in callback or an invite, and with
    nobody signed in none counts as the account's.
  - **Round 3:** no APNs registration behind the invite gate, and none left after a refused `POST` (NT7 is now P1).
    A wipe resumed after the first frame runs its notification step at launch. The wake notification shows in Demo
    data too when its account matches. A shut gate takes the two kinds' delivered ones. Another account signing in
    drops an expiry's parked journal setting. A pass decides by one read of iOS's answer.
- **N4, RFT-115 (2026-11-30, behind `notifications.reminders`):** Profile → Notifications has the journal reminder
  (switch, time chip in 1-minute steps like quiet hours, notes for no habits and quiet hours), hint H on the page
  (`BackgroundAvailability`: refresh off with Open Settings, restricted, Low Power Mode), and permission independent of
  `push.enabled`. Demo data keeps its own choice (`notifications.journalDemo`, never scheduled), so Profile shows
  Notifications in Demo data while the flag is on. Simulator-verified (unit + UI test); not yet on a device.
- **Open (N4/N5):** hint H on Devices & sync and the Today line (ui.md §4.1–4.2), the page's five-group layout and
  renames (K4, K6, K7 route details), `ACTIVITY_SCORED`'s route and preference (design.md §6), N5's fixtures. The
  operator opens `notifications.reminders` now that the page has its switch (API_REQUESTS NT5). Every key is in the catalog, round 3's `HIDDEN_PREVIEW_BEDTIME` ("Bedtime
  reminder") included (c45fa70). NT7 (an account's push token after it leaves) is the platform's.
- **Measured** (Debug, simulator, mock notifier, on the shared CI Mac under load; round 2, review S4): with the journal
  connected (live, habits on, no day cached) and this account's push registration saved, a pass that changes nothing
  makes no system call and no SwiftData fetch, 0.11–0.15 ms (median of 500, two runs; p95 0.14–0.16 ms). Before the
  misses and the record were remembered it made 4 fetches (3 journal days, the record): 0.33 ms (p95 0.55 ms). The
  process's first pass (1 pending read, 1 status read, 7 bedtime and 3 journal adds) 2.3 ms against 3.7 ms (one sample
  each, noisy: 10 ms in a run at load 240). Round 1's 0.10 ms had no journal. 50 syncs inside an hour, at most 1 add.
  Before N3, every bedtime reschedule read iOS's pending set, removed and added all 7.
- **Verification:** simulator and unit tests only. Not verified on a device: delivery at the floating wall times, the
  BG refresh's pass, the sign-out's and the expiry's removal from Notification Center, APNs unregistration, the wake
  notification in the foreground below iOS 26, a time-zone change, the hidden-preview placeholders, and a resumed
  wipe's notification step in a background launch.
- **Your steps (device):** see the N3 handback (journal reminder at 09:00 and its tap, the fallback after a kill from
  the app switcher with `push.enabled` off, sign-out clearing Notification Center, previews hidden on the lock screen).
  Two more:
  - **Another account without a relaunch:** sign out, sign in as another account without relaunching the app.
    Profile → Developer shows a new `didRegister` and an accepted `POST`, and a server alert for the new account
    arrives.
  - **A shared iPhone after an expiry (S-1):** with `push.enabled` on, let account A's session expire, then sign in
    as B on the same iPhone while B is still behind the invite gate: no alert of A's arrives, and B registers
    nothing. Once B redeems its invite (the gate opens), the app registers with APNs at once, without waiting for the
    next app active, and B's `POST` goes out. Once it is accepted, A's alerts still don't arrive and B's do. Until the
    platform answers NT7, an alert of A's between B's registration and the accepted `POST` is the known gap.

## 2026-11-22: Agree moves on at the consent's 204 (`fix/consent-agree-lag`, ADR 0025)

- Done: Agree and continue moves on at the `204`; uploads wait for RYFT's own word (`GET /v1/me` asked after it), for
  a withdrawal on its way, and for one sent without an answer, also after a relaunch, until a `/v1/me` asked later is
  in; Profile → Privacy says "Given" with Check with RYFT, whose failure says what came back, with Details; pauses
  name their cause (`docs/work/2026-11-22-consent-agree-lag/`, review rounds 1–6 in `review.md`).
- Verified: unit tests and the simulator only; the agree line on a device is on the user's list (design.md §6).
- Open: **the journal's writes and the upload gate**: a scoping decision in ADR 0008, with the platform
  (ios-architect). `PUT /v1/journal/{day}` and the behaviour writes never ask the gate (ADR 0008 decision 1 leaves
  them out; the platform gates only `/v1/sync` and `/v1/train/import`), and habits like alcohol may be Art. 9 data
  (security review round 2; see also P2 follow-ups below).
- Open: **"a withdrawal RYFT hasn't heard is sent again"** (option A, ADR 0025 follow-ups; needs an ios-architect note first,
  because it changes decision 3). Keep the hold while RYFT still shows the consent and resend the idempotent `DELETE` on
  check, reconnect and launch; it ends on a `204`, a `/v1/me` without the consent, a new Agree or an account change.
  Acceptance cases include the **residual gap accepted in this PR** (design.md §8, ADR 0025 decision 3): a `/v1/me` stored
  while the `DELETE` is out must not end the hold, and an app killed before the `DELETE` answers must still hold at the
  next launch. The privacy page should then say that uploads stop on the phone at once.
- Open (low): **a stored policy `answeredAt` dated after now** (after a clock change) makes `received` drop every
  `/v1/config` answer until real time passes it (`ConsentState`). That fails closed, but it doesn't resolve on its own.
  The fix should void it, as the agreement and the withdrawal marker are voided when dated after now. On `main` already.
- Open (low): `Push/PushRegistrar.swift:165` and `Features/Train/TrainCoordinator.swift:650` (and `:663`) log
  `error.localizedDescription` as `.public`, which can carry a server's words or a URL; log the status and request ID
  instead (code review round 3). Their owners: notifications and Train.
- Open (low): the shared "Given" key needs a comment for translators (it's also the Privacy row's value); add it with
  the next strings batch (localization-editor).

## 2026-11-20: App Attest follow-up (#129) and analytics phase 1 (#130)

- **#129, "networking: X-RYFT-App-Build, and the App Attest mode from the config"** (D247; `docs/work/2026-11-20-app-attest-mode/`):
  - What it does: every request now carries `X-RYFT-App-Build`, and the attestor follows `GET /v1/config` → `app_attest` (`off`: no probe; `warn`/`on`: attest; absent: today's probe).
  - Status: CI green, ready to merge.
  - Verification: simulator and unit tests only. Production answers `501` until the token key is set, so nothing changes on a device yet.
- **#130, "analytics: the opt-in gate and events, dark (A1 phase 1)"** (D231; `docs/work/2026-11-20-analytics/`):
  - What's in it: phase 1 without the SDK, i.e. the gate, the seam, the opt-in sheet and the Profile → Privacy toggle (a Nocturne row after #127), the events, and 99 tests.
  - Decision B: in phase 2 the opt-in becomes an onboarding step before `health`; the post-onboarding sheet can go then.
  - Nobody sees it until phase 2: the no-op sink can't send.
  - Right after phase 2 merges, the platform refreshes `web/config/app-packages.json` (`npm run licenses -- --sync`) with `posthog-ios` 3.98.2. The privacy text has to name PostHog EU as a processor.

## Domain: ryftlab.de (2026-11-14, `chore/domain-ryftlab`, held until `api.ryftlab.de` and `ingest.ryftlab.de` answer)

Plan: `docs/work/2026-11-14-domain-ryftlab/plan.md`.

2026-11-15: The sync (`POST /v1/sync`) now goes to `RYFT_INGEST_URL` = `https://ingest.ryftlab.de` (platform D217), and every other route to `api.ryftlab.de`, with no fallback between them. A build without an ingest URL fails `PlatformConfigTests`. In Debug, an API override needs its ingest override (compose: `:8081` ingest, `:8082` api). Simulator-verified only.

The domain moved from `ryftapp.de` to `ryftlab.de` as a hard cut: there's no fallback, and `ryftapp.de` isn't served anymore. That covers the API (`api.ryftlab.de`), the legal pages and support, `trackers.json` and universal links. The old name stays in the dated entry "Session 2026-10-23 → 26", in `docs/work/2026-10-*` and in `docs/work/2026-11-06-alpine/`. Only the host changed; `redirectURL` stays `ryft://auth/callback`, and Associated Domains stays off.

- **Verified on the simulator:** build with 0 warnings; unit tests: every host, deep-link and fixture test passes.
- **Pre-existing failures, also on `main`:** `FocusedRowInViewTests`, `FocusedPolishHostedTests`, `RestPillHostedTests` and one `ImportTimeResolverTests` case fail on this Mac's only simulator, "iPhone Duo".
- **Not verified on a device:** no build has talked to `api.ryftlab.de` yet.
- **Release:** a merge ships with that night's nightly to Internal. No version bump: the marketing version stays 1.0.0, and the build number is the archive time.
- **Your steps:**
  - Supabase → Authentication → URL Configuration:
    - move the Site URL to ryftlab.de;
    - **delete every Redirect URL on the old domain**;
    - keep `ryft://auth/callback`.
    A leftover old-domain redirect would let whoever holds that domain later capture a reset session.
  - Keep the old domain registered at least until the builds already out expire (about 2027-01-30): they still call its `api.` host with tokens and health data.
    - Give it no `api.` record, a null MX and DMARC `p=reject`.
    - Expire those builds in App Store Connect once the new one ships.
  - App Store Connect: the TestFlight Test Information and App Information URLs.
  - The demo account: the docs name `review@ryftlab.de`, which `seed_demo.sh` doesn't seed yet. Fill App Store Connect only after it does. Delete or move every Supabase account on an old-domain address.
- **Platform:**
  - Push `ryft.url`, `/v1/config` `privacy_policy_url` and the `trackers.json` help links on ryftlab.de: the app now ignores other hosts.
  - The move to GCP changes the processors named in the privacy policy (`docs/APP_STORE.md` still says AWS eu-central-1).

English only (`chore/english-only`): the app has no German, the catalogs carry no `de`, and tracker copy and the German UI test follow suit; open for the platform: `de` tracker text and the `Accept-Language` header.

2026-11-14: Alpine redesign dropped (user, 2026-11-14); the current look stays.

2026-11-16: Nocturne approved (NOCTURNE_STYLE v0.2, `docs/work/2026-11-16-nocturne/`), five PRs. PR 1 (tokens, type,
icon, dark-only; ADR 0016) is merged (#112). PR 2 (dot numeral, ruler, glow tile, dot and tick rows, circle and pill
buttons; in the debug catalog only, no screen uses them yet) is merged (#113). PR 3 (orbit gauge v3, launch sequence;
ADR 0017) is merged (#114) and shipped alone in TestFlight build `20261117.085425`. PR 4 (Today and Sleep, the launch's
matched move; #117) and the AX3 fix for Welcome and the live workout (#115) are merged and reach TestFlight in one
nightly with P1 (below, #116), as the user asked. PR 5 (Strain, Insights, Profile, the dot tab bar) and PR 6 (every
remaining screen, `docs/work/2026-11-16-nocturne/audit.md`) follow. Simulator-verified only: the icon on a device Home
Screen and the widget in system-light mode are not checked yet.

2026-11-20: PR 5 (`feat/nocturne-tabs`: Strain, Insights, Profile, Sleep's Week/Month/Bedtime, the tab bar, and PR 6's
shared parts) is reviewed and integrated (`docs/work/2026-11-16-nocturne/review.md`, PR 5). It opens now and merges
on the same day as PR 6 (onboarding, Train, settings; three branches combined into one PR), then the gate PR (T5.9).
New for every screen: sheets and covers end with `.presentedRoot()`, because on iOS 27.2 the window's toggle style
doesn't reach presented content; `PresentedRootTests` fails a presentation without it. Simulator-verified only (iPhone
17 Pro, iOS 27.2, default and AX3). On a device still to check: the tab bar's Large Content Viewer, VoiceOver speech
and rotor order on Strain, Insights and Sleep, Insights in airplane mode, and Profile's Log out, Set new password and
Delete account with a real session. PR 5 merged as #127 on 2026-11-20.

2026-11-20: PR 6 (`feat/nocturne-pr6`: onboarding and sign-in, Train, My Day, Activities, the journal, Profile's
pages, the import, widgets and the Lock Screen rest card) is reviewed and integrated
(`docs/work/2026-11-16-nocturne/review.md`, PR 6): three branches combined, a colour lint in `make lint`
(`scripts/check-accent-use.py`), Train's pages through `ReadScheduler` (offline at once with what's cached, reload on
reconnect, Details on failure), every Train read and action bound to its account and side, `PartsLine` and the
stacked `PushedHeader` at AX sizes, and Reduce Motion through `Theme.Motion.respecting` with a source scan.
Simulator-verified only (iPhone 17 Pro, iOS 27.2, Demo data, default, AX3 and AX5). On a device still to check: Train
in airplane mode and back; Demo data on and off with an exercise's page open; "Logged session" from Today's card; the
widgets and the Lock Screen rest card (locked redaction); Add sleep; the Apple Health step in onboarding; Log in's busy
button with a real account; the journal with no habits and its side guard; Reduce Motion as a real run. Open: a demo
Train store (ADR 0019 follow-up; `APP_STORE.md`'s Demo line is marked open until then) and the T5.9 gate PR.

2026-11-17: read-model writes off the main actor (P1, ADR 0018, `docs/work/2026-11-17-persistence-off-main/`): two
review rounds and an iOS 17.0 run (which found and fixed a SwiftData rollback crash). Simulator-verified on iOS 17.0,
18.0, 26.0 and 27.2; the consent and background checks on a device are on the user's list. Open: the Today
first-data render (AC3) and a quiet cold-launch rerun (AC5). P1b followed on 2026-11-18 (below).

2026-11-18: P1b, ending the demo (ADR 0019 as amended, `docs/work/2026-11-18-ios17-demo-exit/`). Turning Demo data
off discards the workouts started in it, finished or in progress, after a confirmation when there are any; nothing of
them is sent, and an account's workout stays. The iOS 17 reopen of the account's store that ADR 0019 decided isn't
built: the user made iOS 18.6 the minimum (its own PR). Its T0 gate had run: T0.7 (a reopened store takes inserts)
passed on 17.0, 18.0, 26.0 and 27.2, and T0.8 found demo data itself broken on 17.0 (the Repository's demo store
refused inserts once `ActivityStore` had made its own). The confirmation has a UI test in UISmoke
(`DemoExitUITests`), which also relaunches in the demo and finds no workout to resume. Its five strings and the
message's plural are in `Localizable.xcstrings` (ticket 4). The PR #121 review round (`review.md`, R1–R10): a one-time
seed of the list for workouts logged before this build, the id listed before the row, a discard that fails closed and
leaves no copy in Train's cached history or on the demo's platform, the widget published at the exit, and the VoiceOver
hint following the list. The re-review (R11–R16): a refused exit says so under the switch and a read failure never
skips the dialog; the seed waits for protected data and runs with nobody signed in whatever Demo data is; the discard
also filters exercise histories; a listed workout's ops are only ever the demo's; the widget drops the demo's sync
status and bedtime. Simulator-verified on 27.2 (and on 18.0 before the review round); the Live Activity's end on
Discard is on the user's list.

2026-11-18: the minimum is iOS 18.6 (ADR 0021, `chore/min-ios-18`) for the app, the widget and both test targets. CI
stays on the newest runtime (`scripts/ci-simulator.sh`, 27.2 today). Every gate that asks for a run on iOS 17, 18 or
"an older iOS" is one run on 18.6 (`platform=iOS Simulator,OS=18.6,name=iPhone 16 Pro`); runs on 17.0 and 18.0 stop.
Gone with iOS 17: `SessionView`'s drag fallback, the availability checks around the start-workout control, and the
tests' `#unavailable(iOS 18)` branches with the `withKnownIssue` wrappers they switched on. First run on 18.6 (the
iPhone 16 Pro simulator, Xcode 27.2): 243 of 244 tests pass (the read-model, wipe, symbol, session, quick-start,
`DateParsingTests` and consent suites); the same suites without the last two pass on 27.2 (155 tests). T0.6 doesn't
reproduce: an insert lands in the older and the newer container, and the account's writes after the demo save. T0.1
isn't settled: the invariant the app relies on holds (made and awaited off main, a model actor's jobs run off main),
but which thread decides is unmeasured, since the observations assert only on 27. The 18.0 trap shows in another form:
`TrainStoreWipeTests/aRowStillHeldStaysUsableAndNothingComesBack` traps with "Never access a full future backing data"
(`BackingData.swift:739`), as on `main` then. Since #107 that probe reads relationships only on 27, and the wipe and the
demo's exit release what holds their rows (2026-11-19, below). Until T0.1 is measured, code and tests treat 18.6 as
18.0.

2026-11-19: the sign-out wipe's W2 and W3 (#107, ADR 0020; it includes #106), with `main` merged in: an owed wipe
finishes at the next start before the store opens, and no other account is signed in over it. The wipe suites pass
on 18.6 and 27.2. On 18.6 the wipe's release of the open workout is a precaution: reading a deleted row's relationship
traps there, but the hosted screen never did (only on 18.0). W4a and W7 come before the External build, and C2 goes
into force with it (Sign-out wipe, below).

2026-11-19: the App Attest client (D245, ADR 0023, `feat/app-attest`, `docs/work/2026-11-19-app-attest/`). Every api
and ingest request carries `X-RYFT-App-Token` once the app holds one, and a `403 app_attest_required` gets one renewal
and one resend. A refused Train write, activity or import stays queued, and a refused sync page commits no HealthKit anchor.
The key ID is in the Keychain (this device only), the token in memory, and the wipe drops both. While the server
doesn't serve the routes (today: `404`), the app sends no header and probes again at most every 6 h.
- **Verified on the simulator** (iPhone 18 Pro, 27.2, with `main` and #126 merged in):
  - `make build` with 0 warnings in our code; `make lint`.
  - The App Attest suites three times.
  - The full Unit plan: 5,634 test cases passed, 3 failed. The failures also fail on `origin/main` (cf31743) on this
    simulator: `FocusedPolishHostedTests/theRPELineTakesItsRoom` (known), and one case each of
    `TodayTwoUpTileTests/noCaptionIsSqueezedBelow80Percent` and `thePairsCaptionsSitAlike` (not on the known list
    before; checked on main).
  - The simulator has no App Attest (`isSupported` false), so UI smoke is unaffected; it wasn't run here.
- **Not verified on a device:** any attestation. The entitlement isn't in `Ryft.entitlements` yet (a hook allows it
  only through Xcode's + Capability: the user's step).
- **Not pushed:** `gitleaks` was refused in the run, and the brief says no push without it. PR title and body:
  `docs/work/2026-11-19-app-attest/pr.md`.
- **Open:**
  - S2 (`review.md`): a redirect off the two hosts would carry the bearer and the app token. A separate PR.
  - `docs/API_REQUESTS.md` → App Attest, AA1–AA4.

2026-11-19: Train never loses a workout (O1 + O2 logic, ADR 0022, `fix/train-refusals-kept`). A custom exercise made
offline is an outbox op, sent ahead of the workouts that use it, so on reconnect it's exercise, `PUT`, `complete`. A
refusal (`400`, `409` after the merge rounds, `413`, `422`, any other `4xx` but the holds, `404` on `complete`, or a
body the app can't encode) keeps the op with its status, code and request ID on the session; that session waits for
Retry or an edit, other sessions go. Every `403`, a `404` on `PUT` or `POST`, `408`, `426`, `429` and `5xx` hold the
queue; a `2xx` the app can't read was delivered, in Train and for activities alike (ADR 0022 §1 has the list and the
API.md lines); a `complete` answered `409` means the platform discarded the session. A refused `PUT` of a session the
platform already has doesn't hold its `complete`, and that completion's answer (the platform's older copy) changes
nothing logged here, nor does one that arrives while an edit's `PUT` is queued (ADR 0022 §5). A plan save waits up to
10 s for the custom exercises it names and is dropped if the account changes meanwhile; a custom exercise the platform
answers without taking it no longer holds unrelated workouts; a NUL in an exercise name is dropped; Finish keeps the
body weight on the session for Retry. No schema change (`bodyweightKg` was already an optional attribute). Simulator-verified only: the Unit plan
(3,542 tests in 356 suites) and `TrainSessionUITests` on 27.2, and the schema, downgrade and wipe suites on 18.6 (32
tests). **Device steps (the user):**
1. Airplane mode: make a custom exercise, log two sets of it, Finish ("Will sync"), kill the app, network on, open it.
   The workout syncs; Console (`dev.timkrebs.ryft`, category `uploads`, signpost `train-op`) shows exercise, put,
   complete in that order.
2. Upgrade: on the current TestFlight build, finish a workout offline; install this build over it; open it online.
   Nothing is lost and the workout syncs.
3. A workout with 51 exercises: Finish. It stays in history and Console shows `Train put refused: 422 <request ID>`;
   remove one exercise and it uploads.
4. 50 sets of one exercise at 60 kg, uploaded (wait for "Synced"); then change set 1 to 65 kg and add set 51: Finish
   completes the workout (its strain shows), Console shows that `PUT` refused (`422`), and set 1 still reads 65 kg
   with set 51 still there. Remove set 51: the `PUT` goes, and the platform's copy (another device, or after a
   reinstall) has set 1 at 65 kg.
5. Downgrade: install the previous TestFlight build over this one. The workouts are still listed.

2026-11-19: the widget's Dynamic Type (Nocturne W, `Shared/WidgetLook.swift`). Above the default size the lock screen
rectangle folds to three lines and the rest timer's lock screen card drops the session title and keeps the next set to
one line; the caps that remain are where even that no longer fits: the small tile at AX1 (past it the caption takes the
readiness number's place), the rectangle at xxLarge (72 pt high), the rest timer and snooze at AX4 (iOS's 160 pt for
a Live Activity on the lock screen), and the island's compact and minimal glyphs at the default size (fixed regions).

## Focused session screen (`CLAUDE_FOLLOWUP_FOCUSED_SESSION.md`, merged, flag off)

Plan, design, architecture and review log: `docs/work/2026-11-04-focused-session/`. Five stacked PRs. All of it ships dark behind the remote flag `train.focused_session`: flag off or absent stays the List layout.

- **T1 layout:** merged (#90). The strip, one exercise per page, chips, warm-up group, last-time card. The old rest card still sits above the strip until T3.
- **T2 active set:** merged (#92). One active row, upcoming sets prefilled from the one before, a check on the active row logs it and moves on, the page follows after 0.6 s unless the user moved in the last 3 s. Tapping an open row makes it active; ✓ on a done row marks it not done.
- **T3 rest pill:** merged (#95). The pill replaces the rest card: ready, running, finished, with a sheet for the length. The strip hides at 320 with a rest and a keypad up, and the keypad row stays in view.
- **T4 RM column:** merged (#96). The table's fourth column is estimated 1RM, estimated 10RM or RPE; its header cycles them and last time follows. The choice is kept per user.
- **T5 polish:** merged (#98). Sizes up to AX3 (the fourth column gives way to an RPE line), Finish filled only when every set is done, Profile → Training → Session layout, light contrast from tokens, "Next" after a remove, smoke selection and the VoiceOver checklist. The flag stays off. With it off the only change is the toggle's label, "Advance to the next exercise".
- **Follow-ups:** merged (#99). A bodyweight row's ✓ logs the added load it shows in Focused, a quiet RPE line sits with its row and leaves the field 44 pt, a clean edge beside the keypad at 320, the disabled chip no longer dims twice. With the flag off, removing an exercise with the keypad open closes the keypad.
- **Verified on the simulator:** iOS 27.0, UI tests at 390 pt, renders at 320 and 390 pt in dark and light, default, AX1 and AX3, English and German. The keypad's fade also at xl, 320 pt.
- **Not verified on a device:** nothing in T1 to T5 or the follow-ups has run on one. A real tap on a field under the RPE line hasn't been tried: it can't be done in process.
- **Facts suite after ADR 0021:** `ReadModelContextFactsTests` still has the 17.0 arm and its `.onlyTheNewestTakesInserts`
  cases (unreachable at 18.6), no `(18, 6)` arm for T0.6 (measured: every container takes inserts), and T0.1 asserts only
  on iOS 27 and reports nothing, so an 18.6 run can't measure it. Add a T0.1 report line, record 18.6, retire 17.0.
- **Before the flag goes on:** a run on iOS 18.6 (the oldest supported runtime, installed), a device run with a real plan, VoiceOver by hand with `docs/work/2026-11-04-focused-session/voiceover-checklist.md`.
- **Open:** List shows a bodyweight row's added-load ghost but ✓ doesn't log it, unlike Focused (product decision). `topFade` leaves a small fragment of a cut line at 390 AX3 (predates #99, in `review.md`). The performance follow-ups are in `review.md`.

## Sign-out wipe (ADR 0020)

Design, re-baseline, reviews and the C2 note: `docs/work/2026-11-05-wipe-recovery/`. The user's answers (U1–U3) are in
the design's §8.

**Built:** W1 (#103) writes a wipe down before it starts (`WipeLedger`). W2 and W3 are #107 (it includes #106; one
squash commit, so no build has W2 without W3):
- an owed wipe finishes before the store opens: at launch `AuthService` resolves the ledger, and `TrainStore.shared`
  replaces the store's files (`StoreReset`) before its first container, unless an expiry's parked rows are within 30
  days; the first frame and the nightly compaction retry;
- no session is published over it: another account's sign-in is held after one failed attempt ("Close RYFT and open
  it again to continue", on Welcome and Log in), and once a pass was refused nothing in that process ends the debt;
- `auth.lastUserID` only says whose data the store holds, and `AccountScope` follows the published session;
- the wipe's own turn lets go of the open workout (`TrainCoordinator.releaseRows`), and the demo's discard does the
  same: on iOS 18 and 26 reading a deleted row's relationship can trap (known issues, below); a workout still opening
  from the start sheet is dropped by the wipe, the discard and an account change, never presented afterwards.

`TrainStore.wipe` deletes session rows object by object and reports every step. 44,500 rows take 3.4 s in Debug, on the
main thread.

- **Verified:** simulator only, 2026-11-19, `-parallel-testing-enabled NO`, on the final head of #107.
  - iOS 18.6 (iPhone 16 Pro): the wipe, ledger, hold, account-scope, read-model wipe and demo-exit suites, 268 tests
    in 14 suites. iOS 27.2: the same and the auth, Train sync, session and store suites, 708 tests in 41 suites. UI:
    `DemoExitUITests` on 27.2. The reviewer walkthrough, the only UI test that signs out, skips without its
    credentials.
  - On 18.6 the hosted screens draw without trapping with or without the release (mutants that only stop the workout
    fail at `isReleased` and at the released screen, never with a trap), so there it's a precaution.
  - The real app on 18.6, a planted `.user` entry with an orphan copy, Demo data off and a stale id on the demo list:
    4 files replaced in 2 ms before the first container; the orphan, the entry, the owner and the stale id gone; the
    app still running.
- **Before the External build:** W4a and W7, each its own PR from `main`.
  - W4a: nothing written to the widget while a wipe is owed, gated at `Repository.publishWidget` /
    `ReadinessSnapshot.publish`. Its scope is every caller: `onWipe` (`AppState.wiped`), the demo's exit
    (`ProfileViewModel.endDemo`, which during a debt publishes from the account's store), the repository's committed
    batches, `todayStatus` and `tonightBedtime`, the scoring ledger (`SyncCoordinator`) and the widget setup watch
    (`ScreenModels`).
  - W7: a scrub after a no-parking wipe; `Train.store` and the ledger out of device backups.
  - C2's wipe sentences depend on W2, W3, W4a and W7 (`c2-brief.md`), so C2 goes into force with the External build
    that carries all four.
- **Needs you (U5, on a device):** kill RYFT during a sign-out with a workout live, reopen: nothing of it on the lock
  screen; a sign-out on a really full disk; a held sign-in, then close and reopen: the account is in; a backup restore
  after a sign-out holds no `Train.store` (after W7); deleting the app removes the App Group container. Once by hand: a
  held recovery link shows "Set new password" at the launch that lets its account in.
- **Later:** W4b (the Live Activity, delivered notifications and the push registration during a hold), W5 (the notice
  says what's left), W6 (rows never saved, before A3b), W9 (a deletion written down before the `DELETE`), W10 (a held
  Sign in with Apple keeps its authorization code), W11 (no demo over an owed wipe), W12 only if needed.
- **Known:** files that never go keep a sign-in held at every launch, and the copy's "close and open" doesn't help
  there (deleting the app should, unverified); a full disk can lose the debt; with Demo data on over an owed wipe, the
  demo's Train shows the leaving account's sessions (W11); after a wipe the demo's list keeps the ids of sessions the
  wipe took until the demo's next exit or launch sweep prunes them (only Profile's VoiceOver hint reads it).

## Data quality (`CLAUDE_FOLLOWUP_DATA_QUALITY.md`, in progress)

Plan and notes: `docs/work/2026-10-31-data-quality/`.

**Release gate (Needs you, before the next External beta or App Store build):** on a device, check that
`garminconnect://` and `oura://` open Garmin Connect and Oura, with the app installed and without it (without: the hint
must show the App Store page). A scheme that fails is removed from `CatalogValidator.appSchemes` and `Info.plist` in one
change (ADR 0012 rule 7).

## OrbitGauge: the logo becomes the readiness gauge (`CLAUDE_FOLLOWUP_ORBIT_GAUGE.md`)

Plan, design note, architecture, review log and shots: `docs/work/2026-10-29-orbit-gauge/`.

**Done**

| PR | What |
| --- | --- |
| #76 | `OrbitGauge` replaces `MetricGauge` on Today and in the readiness widget. Readiness is in the centre, Recovery and Sleep on the inner orbit, Strain on the outer (0–21). The drawing is shared with the widget (`Shared/`, ADR 0010). The locked widget is a plain ring with "00" until unlocked. |
| #78 | Calibrating: 7 segments fill night by night ("3 / 7"). Pending: the previous scored day dimmed, breathing, with "Last scored: …". `BaselineGauge` and `PendingGauge` are removed. |
| #79 | The gauge assembles on a cold start in 0.85 s, once per launch, on a `TimelineView` clock; Reduce Motion and Low Power Mode get a 250 ms fade. No launch regression: main-thread busy is 854 → 842 ms (`perf-baseline.md`, `perf-branch.md`). |
| #81 | The strain band: a rail for today's recommended range, and the arc turns alert past its upper end; VoiceOver says "above today's recommended range". **Hidden:** the platform has no per-day range yet, so production passes none and the gauge renders byte-identical to before. |

**Simulator and tests only**
- Everything was checked in the simulator: previews, `ImageRenderer` pixel tests, contrast tests, VoiceOver strings in en and de, and cold-launch recordings in en/de × dark/light × standard/AX3 × Reduce Motion.
- The 44 pt render reads as the app icon.

**On device** (the user's iPhone 16 Pro, iOS 27.0.1, a Debug build of `main` 5bafd50, 2026-10-30)
- **Cold launch:** an Animation Hitches trace of 3 cold launches found one 16.7 ms hitch, 1.45 s after the first frame and outside the 0.85 s entrance; there were no hitches in the entrance. Main-thread busy was 495 ms in the first 2 s, with 12 ms of it in `OrbitGauge`. The user saw it as smooth.
- **Reduce Motion and Low Power Mode:** both fade (the user).
- **The widget:** hidden on the locked Lock Screen. It looks right in StandBy and on the tinted home screen (the user).
- **Today:** a screenshot with real data (a missing Sleep score shows as a hollow dot) matches the design. It wasn't committed.

**Open (Needs you)**
- **On a device:**
  - the clear home screen, and the calibrating and pending widgets;
  - Reduce Motion turned off in Settings while the app is open: the gauge must look complete;
  - VoiceOver on the gauge.
- **Platform:** "Readiness → recommended strain range per day" (`DailyScore.strain_target_lo/hi`, `API_REQUESTS.md` → Charts and gauges #2). Once it exists, api-contract-keeper mirrors it, and one mapping line turns the band on. The Strain tab's `MetricGauge` target uses the same value.

**Follow-ups (not blocking)**
- **Demo mode, first launch:** an app-wide main-thread stall of about 400 ms after seeding. Pre-existing; for the performance-profiler.
- **Light mode:** the first frame after launch is dark grey, because the launch screen is dark-first.
- **Pending:** "Scoring your night" appears twice, in the status pill and under the gauge.
- **Demo:** the Strain tile shows a raw value next to "calibrating".
- **The widget's "Baselines n of 7"** doesn't name the signal it counts. That needs a snapshot field.
- **The dark-mode strain rail** is at 2.3:1 on purpose. If it's too faint on a device, the next step is 0.6 (2.85:1).

## Beta feedback 2 (`CLAUDE_FOLLOWUP_BETA_FEEDBACK_2.md`)

Plan, design, investigation and review: `docs/work/2026-10-29-beta-feedback-2/`.

**Done**

| PR | What |
| --- | --- |
| #72 | "Last time" per exercise occurrence (§4): two of the same exercise in one workout no longer show identical lists. |
| #73 | The baseline counter counts whichever signal is filling (F3): it no longer sticks at 0 / 7 for a Garmin user without HRV. |
| #75 | Replace an exercise during a workout, and edit its sets, reps, weight, rest and notes (F1). Done sets stay with the old exercise; Undo; "also change the plan" for your own plans. Swipe a set row to delete it. |
| #77 | Jump to the next exercise after its last set, with the rest timer as a compact bar pinned under the clock (F2). Profile → Training → Jump to next exercise, on by default. |

All in en and de.

**Open (Needs you)**
- Reply to the three App Store Connect feedback entries once the build is out.
- Check the history for incline against flat bench (§4).
- N1 on Today with the Garmin account.
- **On a device:**
  - VoiceOver: the rest-time swipe, and the focus after a jump;
  - Voice Control "Tap Skip";
  - the 10 s Undo toast under VoiceOver and Switch Control;
  - the Live Activity after Finish.

**Follow-ups**
- `pruneCollapsed()` at the top of `toggleCheck` (T2 review).
- `ImportPlanAssembly.latestWeight` gives two source rows mapped to one exercise the same kg target (import ticket).
- Catalog: the German for "Learning your baseline — %lld nights to go." is still `machine_translated`; for the localization-editor to review. German says baseline three ways ("Ausgangswerte", "Basis" in the gauge's VoiceOver, "Grundbedarf" for sleep).

## CI: a fresh simulator per job (#80)

The UI-test job hung before any test ran ("The test runner hung before establishing connection") on the one reused "RYFT CI" simulator. It happened on #76 five times, and also on #77, #79, #81 and `main` after #78. #80 creates a new simulator for every job and deletes it and its parallel-testing clones afterwards. Local runs reuse one "RYFT CI local". *Open: waiting for the merge.* Until it's in, the fix for a hang is to delete the "RYFT CI" device while no job runs, then rerun.

**Runner housekeeping (Needs you, once):** `~/Library/Developer/XCTestDevices` held 277 leaked clones and the disk was at 90 %. These are only Xcode's throwaway test clones. While no CI job and no local test run is going: `xcrun simctl --set ~/Library/Developer/XCTestDevices delete all`.

## Public beta readiness: minimum age 16 and the External notes (feat/beta-age-16)

Plan: `../docs/work/2026-10-29-public-beta/plan.md`.

**Done**
- Minimum age 16 (was 13): `OnboardingCoordinator.minimumAge` / `birthYears(now:)` feed onboarding's About you
  and Profile → birth year (1920 … this year − 16); the mock platform answers `422` outside that range. Valid under
  the platform's old (− 13) and new (− 16) check. Tests: `birthYearsStopAtTheMinimumAgeOf16`,
  `aBirthYearUnder16IsRefusedWithTheRange`.
- Consent screen: "You must be at least 16 to use RYFT." (en, de).
- `docs/TESTFLIGHT_NOTES.md`: the External entry for friends (en 1,480 / de 1,727 characters).
- Profile keeps a birth year saved under the old rule (e.g. 2012) visible in its picker instead of a blank one.
- `docs/TESTFLIGHT.md`: §3 the age and the new-account flow; §4 the demo account's consent after a new policy
  version, the review notes' data list (as on the consent screen), the age, and "What do you wear?".

**Simulator / preview only**
- Consent and About you previews (dark, light); unit tests on the iPhone 18 Pro simulator.

**Open (Needs you)**
- `today.myday` on for the External testers (the notes ask them to try My Day).
- App Store Connect: the age rating fits 16+; Test Information and Review Notes from `docs/TESTFLIGHT.md` §4.
- `seed_demo.sh` again once the new privacy version (#61) is in force.
- The platform: which time zone "this year" uses in the − 16 check. The app uses the phone's; in the first hour of
  1 January (Berlin) a UTC check would refuse the newest year the app offers.
- `make test` names an "iPhone 17 Pro" simulator that isn't installed on this Mac (iPhone 18 Pro was used).

## New orbit mark and app icon (design/new-orbit-mark)

Plan: `docs/work/2026-10-28-new-orbit-mark/plan.md`. Reference: `../docs/briefs/assets/2026-10-28-new-app-icon-reference.jpg`.

**Done**
- `RyftMark` draws the new mark (three rings, three dots) from `RyftMarkGeometry` (100-box), with an optical-size rule
  below 39.6 pt (stroke ≥ 1.25 pt; dots and air grow by √k; inner ring dropped below 22 pt); every caller
  unchanged. `RyftMarkGeometryTests` pin the nominal numbers and keep every arc ≥ 15° from 18 pt up.
- App icons (Light and Dark in the readiness gauge's colours on Mist / Graphite, Tinted = white on black and
  monochrome; 1024², no alpha) from `make icon`. Strain = outer ring and dot (`MetricStrain`); the inner orbit splits at
  the vertical: Sleep (`MetricSleep`) clockwise of the top with the dot at -76°, Recovery (`Accent`) counter-clockwise
  with the dot at 180°; the centre ring is Readiness in the High band (`Accent`). Colours are read from
  `Assets.xcassets` (light values on Light, dark values on Dark), each ≥ 4.5:1 on its tile (≥ 3:1 is checked by
  `make icon`). The outer ring spans 0.869 of the tile: 95 % of the previous 0.915 (0.86925 rounded), which was 95 % of
  the reference's 0.963. Mark frame 976.3 px. `make icon` also writes the mono 0.915 and the coloured 0.915, 0.963 and
  0.80 and a dots-only variant into `build/icon-compare/`. `RyftMarkShape(part:)` draws one part; the in-app mark stays
  monochrome.
- `design/ryft-mark.svg` and `design/ryft-app-icon-{light,dark}.svg` generated from the same numbers
  (`make mark-svg`); `make lint` checks they're current (`check-mark-svg`). Tile, colours and scale live in
  `scripts/icon-spec.swift`, shared by both tools.
- The widget's AppIcon set has no images and the widget target sets no app icon name: left alone.

**Simulator / preview only**
- The mark in RyftHeader (`Header`, dark and light), Today (`Today · dark`, `Today · light`) and the import card.
  The icons were checked as rendered PNGs, not on a home screen.

**Open**
- The user checks the coloured 0.869 icon on his home screen (light, dark, tinted).
- `design/brand-board.png` still shows the old mark; the 2026-10-28 brief supersedes it until it's redrawn.

## 2026-10-28: version releases through a PR

`release.yml`'s first run (run 40672342483) pushed tag `v1.1.0` and then failed: its `VERSION` commit went straight to
`main`, which the ruleset rejects (PR, linear history, required checks, no bypass). The tag has since been deleted on
origin. Now:
- `make release BUMP=patch|minor|major` (or `VERSION=X.Y.Z`) on a clean `main` opens the PR `release: X.Y.Z` with
  `VERSION` raised and CHANGELOG's Unreleased moved under the version (`scripts/release.sh`, `DRY_RUN=1` to try);
- after the merge, `release.yml` (on a push to `main` that changes `VERSION`) tags `vX.Y.Z` on the merge commit and
  calls `_testflight.yml` for it (Internal), as before.

Verified: `make lint`, a dry run from `main` (1.0.0 → 1.1.0), CI on the PR. **Not run yet:** the tagging workflow itself
(it runs on the first merged release PR). The tag push uses `GITHUB_TOKEN`, as the `build/*` tags and the failed run's
`v1.1.0` did; the rulesets weren't read through the API in this session.

## Session 2026-10-23 → 26: activities, calibration, training import, consent gates, CI and TestFlight

### Landed on `main`

| PR | What | Verified |
| --- | --- | --- |
| #39 | `Ryft/` and `RyftTests/` as synchronized folders (the user's Xcode conversion) | Same sources, same 67-file bundle, identical `Info.plist` |
| #40 | `local-samples/` git-ignored (real training exports, local only) | — |
| #41 | Design: training import (plan, design, ui, ADR 0007, API requests T1–T12) | Brief copy redacted; scanned against the real export |
| #42 | Activities A3a: the pure GPS track pipeline (ADR 0003 Amendment 1, R20) | Fixtures: road +0.31 %, trail −0.34 %, still phone 0 m; 20-seed sweep |
| #43 | T4, honest calibration: `calibrating_reason`; Today names the missing signal, never a counter that can't move | **Device:** the user's Garmin account shows the N1 note (flag off: generic; flag on: "Garmin Connect doesn't share HRV …") |
| #46 | A1, My Day and the activities core (behind `today.my_day`) | **Device:** schema upgrade opens on disk; My Day shows the user's night and week |
| #48 | Test isolation: each test environment owns its `Settings` (`lastSync` was shared across parallel tests) | Fixed the CI failures on unrelated PRs |
| #44 | Training import I2: the on-device Alpha Progression parser | Real export parsed locally; counts only |
| #45 | P1: fast date parsing for cached reads (about 40× cheaper) | Equivalence over every format, on iOS 27 only |
| #49 | I3: exercise mapping and aliases, with remembered matches | 1,065 golden fold keys |
| #47 | O1: the pre-App-Group `Train.store` is removed after the group store opens; export files are bound to their account | **Device:** the orphan is gone after one launch (listings only) |
| #50 | Design A3a.2: the speed-gate guard (ADR 0003 Amendment 2) | Probe numbers in design §11.1 |
| #51 | CI: Swift Testing parallelism capped at 4 in the Unit and Full plans; the main-actor backlog was the cause of the timing flakes | Reproduced locally (≈10 failures → 0); green on the runner |
| #52 | A3a.2: the speed-gate guard: GPS ghosts within ±4 m, a visible "too fast" state instead of silent 0 m, per-sport limits, a Doppler veto against sliding multipath (ADR 0003 Amendment 2 and its revisions) | 81 guard cases, seeded noise; reviewer re-measured the acceptance |
| #53 | CI: the iOS checks run on the self-hosted Mac (`mbpro-m4pro-app`); fork PRs on `xcode-27`, behind the approval setting; Xcode via `DEVELOPER_DIR` | First run green: tests about 9 min |
| #54 | A2: Add activity and Add sleep, the detail, the upload queue, parked rows on Welcome, Send first (behind `activities.manual`; nothing uploads before C1) | **Device:** schema upgrade, My Day with the flags, German 24 h, UI tests 12/12 on the phone |
| #55 | Privacy manifest: file metadata reads in the app containers (C617.1) for #47's cleanup | Privacy reviewer: nothing else undeclared |
| #56, #58, #59 | TestFlight: Admin API key and group names in the docs; an internal group that gets every build is skipped; notes on a manual dispatch | Builds `20261026.163249` and `20261026.173827` uploaded and tagged |
| #57 | P2: consent gates know the policy in force (ADR 0008): HealthKit sync, activities, Train and the import fail closed while the policy is unknown, stale or refused; training logs count as health data | Unit and mutants; device checks open (below) |
| #61 | I5: training import ids, duplicates, saved job and uploader (dark; the live request waits for C2) | 1,200-workout export in about 0.8 s against the mock |
| #62 | I4: training import screens behind `train.import` (dark) | Merging when green; UI validation partial (usage limit) |

### Device-verified (the user's iPhone 16 Pro, iOS 27.0.1)
- **T4:** after a refresh, the platform sends `no_hrv` for the user's Garmin account, and Today shows the honest note.
- **A1:** schema upgrade without fallback (no "Train store unavailable" line). The live store is in the App Group container.
- **O1:** before the install, an orphaned `Train.store` (560 KB + 1.6 MB WAL) sat in the app container. After one launch of the
  fix it's gone, and the group store is intact. Checked with `devicectl` listings only; nothing was copied off the phone.
- **My Day with real data:** today and the week strip are fine. Tue 2026-10-20 lists one Garmin run 6×, because the platform holds
  6 distinct workout ids. Likely Garmin Connect wrote it 6× to Apple Health (see Open).

- **A2 (#54) on the device (2026-10-26, Debug build of 2e0a070 over the A1 store):**
  - the `sentAt` schema upgrade opens on disk: Today loads, no store fallback;
  - My Day works on the real account with `today.my_day` and `activities.manual` on;
  - German shows 24-hour times;
  - the parked-rows notice renders;
  - the Add activity and My Day UI tests pass on the phone (12/12, demo mode).
- **Health permission:** iOS asked again for read access to Workouts on that launch. The app's requested types haven't changed
  since the scaffold, so the phone's own permission had been reset; the user answered it.
- **Tue 20 Oct now lists the Garmin run 7 times** (6 last week). The day reads "7 activities · 63.3 km". Apple Health
  holds it once: Garmin rewrites the workout under new UUIDs and the platform keeps the deleted copies (API_REQUESTS →
  Sync performance §2).

### Simulator-only
- My Day's layouts (dark, light, en, de, AX3, AX5).
- The track pipeline: all of it until the A3b device run (D1).
- The training import: parser and matcher (real export parsed locally; counts only), builder, uploader and screens (demo).
- O1's SwiftData copy-on-open behaviour, verified on iOS 27 only.

### Open (next tickets)
- **P2 follow-ups:**
  - journal saves (`PUT /v1/journal/{day}`) and `PATCH /v1/me` body settings (max HR, birth year, sleep need) have no
    consent gate yet. They're user-initiated, but still possible after a withdrawal: gate them, or extend R25;
  - ~~demo Train sessions survive a first sign-in~~: fixed by P1b (2026-11-18), turning Demo data off discards them;
  - a smaller first page in background sync runs.
- **P2 review follow-ups (none blocking):**
  - `runIfIdle` drops a gate release while a held run is still refreshing. Defer it until the run ends, then rerun if
    still held and open. It recovers on the next trigger;
  - `uploadedTo` is overwritten by each PUT's binding, so a session uploaded to A and then to demo deletes only the
    mock copy;
  - an account's session finished while demo was on stays bound to demo: moved up, see **Open → Before the External
    beta**;
  - a process cold-launched in the background before the first unlock keeps the in-memory fallback store and holds
    all uploads until it's relaunched, even in the foreground. Device check; consider reopening the durable store
    on unlock.
- **Training import (C2, U1–U3, I6 done; `train.import` still off, nothing merged):** the contract is mirrored (#66), the
  upload calls the real `POST /v1/train/import` (429 `import_in_progress` waits `Retry-After`; 403 `import_not_enabled`
  holds the job as "saved on this iPhone" and probes once per app activation; per-item rejections keep their code and the
  request ID, shown in Details; `newer_on_server` is "left as it is"). `.needsAttention` resumes only on Try again
  (tested, also after relaunch). A job older than 30 days is never sent. Verified: Unit plan (1860 tests) on the
  iPhone 17 simulator against a URLProtocol stub and the mock platform. **Not verified against a real platform.**
  - still to do before the flag goes on:
    - the Info.plist CSV document type and `LSSupportsOpeningDocumentsInPlace` (own flag-on change);
    - **ui-validator could not run** (no way to tap through the flow or read screenshots in that session): I4 at AX5 and in
      light, paused and saved states, the new result states, the German step-4 title at AX3, step 4's density at AX5, and
      the discard wording ("Nothing more is uploaded from it. Anything already imported stays in RYFT. The file itself is
      not changed.") are checked by string and code only;
    - device checks: "Open in" from Mail and Files, an iCloud file not yet downloaded, a batch finishing in the background,
      the live call against a platform with the flag on;
    - privacy text (ryftapp.de, platform PR #61): it says "only the workouts and plans you confirm are sent", but the
      upload also creates custom exercises from the file (`POST /v1/exercises`, names only). The platform text should say
      so ("…and the exercises they use"); the app text mirrors #61 and should follow;
    - the app doesn't send `assist_kg` yet (assisted sets import reps only); a follow-up now that T4 is answered;
    - ask the platform to confirm `ImportResult.message` never echoes file values (Details shows it, cut at 200 chars).
- **Release tooling before the App Store 1.0:**
  - ~~`release.yml` pushes to `main`~~: since 2026-10-28 a version goes through a PR (`make release`, then `release.yml`
    tags on the merge; see the top). There's still no path for a hotfix from `release/X.Y`;
  - `docs/RELEASING.md` is missing, and `docs/APP_STORE.md` is stale;
  - `weekly.yml`'s 07:00 Berlin gate skips delayed runs;
  - an iOS 18.6 check (the runtime is installed).
- **A3b** recorder, checkpoints and vault (plus the speed-gate nits N1–N3, Doppler mapping), **A4** (with the detail's map
  and charts, per-mile splits), **A5–A7**, **C1** once API.md publishes Activities.
- **O2** "sign-out removes everything":
  - the disk wipe when the store fell back to memory;
  - secure erase on account deletion;
  - delivered notifications;
  - the shared `URLCache` (Supabase auth responses);
  - `ring-*.png` leftovers;
  - `deviceId` rotation on deletion;
  - `ARCHITECTURE.md`'s sign-out line;
  - an export error shown after an account switch (cosmetic).
- **A lint for Apple's required-reason APIs:** a file-timestamp read nearly shipped undeclared in O1, and nothing caught it
  automatically.
- **iOS 18.6 (before the App Store 1.0):** the O1 upgrader check (including data only in the WAL), on the 18.6 simulator
  runtime; `DateParsingTests` passed there on 2026-11-18. TestFlight testers are on iOS 27.
- **Small, noted in the review logs:**
  - "Running" vs "Run" naming before `today.my_day` turns on;
  - German 24 h leading zeros in `Fmt.time`;
  - `AccountScopeTests/everyAccountChangeIsCountedSoABAIsNotTheSameAccount` failed once locally (6 changes, 5 expected);
  - runtime warnings seen on the device (Charts `UnitPoint` anchor; `onChange(of: SyncLine)` firing more than once per frame).

### Needs you
Updated 2026-10-27 with the user's answers.
1. **Relay to the platform session:** `docs/work/2026-10-27-website/platform-brief.md`. It covers:
   - `trackers.json` on ryftapp.de;
   - one new privacy-policy version with every pending line;
   - the duplicate-workout bug (`API_REQUESTS.md` → Sync performance §2, confirmed: Apple Health holds the Tue 20 Oct
     run once, My Day shows it 7 times);
   - Tracker setup §5, Activities R1–R26, Training import T1–T13 (`POST /v1/train/import` unblocks C2).

   The site lives in `plattform/web`, which the app session doesn't edit.
2. **Training import:** these questions are about the **Alpha Progression** app, not RYFT (RYFT's import is still behind
   `train.import`):
   - a CSV exported with Alpha Progression set to German, to confirm the German tokens;
   - after you change the phone's time zone, do the exported workout times stay as recorded, or shift?
   - 13 workout blocks in the sample vs the brief's 12.
3. **TestFlight External:** on hold until the training import is live in the app (user, 2026-10-27). Build
   `20261026.173827` stays with Internal.
4. **iOS 17/18:** decided 2026-11-18: the minimum is iOS 18.6 (ADR 0021).
5. **Usage:** agent work resumes after the limits reset (Oct 28, 23:00) or are raised. The full I4 UI validation is
   first.

Done on 2026-10-27: Apple Health has the run once (now filed as the bug above); #17 closed; Dependabot #60 reviewed
(the pinned SHA is the v4.39.1 tag), approved, auto-merge on; `fix/a2-review` deleted.

## Consent gates know the policy in force (P2, `fix/consent-gates`, ADR 0008)

Done (unit-tested on the simulator only): one rule for every upload (`OnboardingCoordinator.gate(_:path:write:)`) over a
persisted `ConsentState` per account; HealthKit sync, activities and nights, and Train's outbox ask it before their first
request and before every page, item or op. Demo holds HealthKit (and `fullResync` / `resendRecent` change nothing);
Train ops are bound to their account or demo. `DELETE`s go without a current consent. Warn-mode invite never holds.

Open, device only (HealthKit and background delivery don't run in the simulator):
- A background HealthKit wake with a stale record (more than 6 h since the last `/v1/config`): offline nothing is read
  and the delivery completes; online one `GET /v1/config`, then pages.
- A background wake before the first unlock after a reboot: held, then the unlock reloads the record and the next run
  sends.
- Withdraw consent in Profile → Privacy, then delete an activity: the `DELETE` goes, a new activity waits.

Blocked on the platform: R24 (optional), R25 (Train writes refused without consent, deletes accepted), R26.

## Incidents

### 2026-10-22 — "The Baseline counter is not moving after 1 day" (TestFlight 1.0.0 `20261021.141128`, Garmin tester)

The report: on iPhone17,1 with iOS 27.0.1, at 10:38, Today showed "Learning your baseline — 7 nights to go" and the gauge
"Baselines 0 / 7" a day after the previous report, with recovery 74 %, sleep 6 h 28 m, "Scoring your latest data", and
"Nothing new from Connect since Wed 11:24 PM. Open the Connect app to sync it to Apple Health." The tester wears a Garmin and
has about 90 days of history. Same device and build as 2026-10-21 (`main` at `1eb5192`), before #28.

Causes (debugger, code only; the account's data is still to be read, see the evidence request in `docs/work/2026-10-22-tracker-setup/t0.md`):
1. **The counter can't move without HRV.** The platform's `baseline_days` is `min(HRV nights, resting-HR nights)` among the
   30 scored days before (`scoring/compute.go:355`), and `calibrating` is true while either has fewer than 7
   (`algorithms.go:170`). An account whose sources write no `hrv_sdnn` has 0 HRV nights forever, however much
   history it has, while recovery and readiness are still computed from the rest. Documented in `API.md` (`baseline_days`).
   Platform behaviour, not an app bug. Whether Garmin Connect writes HRV to Apple Health is the vendor-facts ticket; the
   evidence request settles it for this account.
2. **The app showed that row as a stuck counter.** `1eb5192` shows `baseline_days` as "0 / 7" whenever the day is calibrating.
   Since #28, main shows the platform's readiness with "Baselines need heart-rate variability and resting heart rate
   from nights with your watch." for a long history without those nights (`TodayPresentation.decide`, row B), covered by
   `TodayPresentationTests` (row4B …). The note still says "your watch", which is wrong when the watch simply writes no
   HRV to Apple Health. → tracker-setup tickets.
3. **"Connect" is HealthKit's source name.** The stale-source hint prints `HKSource.name` unchanged; the app has the bundle ID
   (`com.garmin.connect.mobile`) and no display-name table. → tracker-setup tickets.
4. **"Scoring your latest data" wasn't stuck.** It is the local `awaitingScores` phase: it follows an upload that sent
   something (the iPhone's steps count), and ends when `/v1/me/sync` stops listing the day, or after 300 s. The hint looks
   at heart rate only, so both can be true at once. The wording reads as if it were the tracker's data.

Device evidence (2026-10-22 evening, the user's iPhone 16 Pro with iOS 27.0.1 and Garmin Connect, Check sync in a Debug build):
Apple Health holds heart rate, **daily resting heart rate (00:00)**, sleep with stages, steps and workouts from Garmin
Connect, and **no HRV**, breathing rate or SpO₂. So cause 1 is HRV alone, and the platform brief's change (baseline nights
from resting HR, HRV tracked on its own) is enough to unstick Garmin users. Garmin's FAQ omits resting HR; the device beats
the FAQ (`docs/work/2026-10-22-tracker-setup/review.md` → Device session).


### 2026-10-21 — "Couldn't refresh" and "Baselines 0 of 7" beside a scored day (TestFlight 1.0.0 `20261021.141128`)

The report: on iPhone17,1 with iOS 27.0.1, Wi-Fi, at 18:12, pull to refresh on Today showed "Couldn't refresh just now — showing your
last loaded data." The gauge said "Baselines · 0 of 7 nights" while the tiles showed recovery 75 %, sleep 7 h 10 m and strain 0.9,
and Trends showed readiness 80 with "— vs 7 d". The build is from `main` at `1eb5192` (14:11 UTC), so it already had the status
line, Sync details and Copy diagnostics (#14).

Root causes (debugger, tests on `debug/refresh-repro`, cherry-picked into the fixes):
1. **Refresh was all-or-nothing.** `AppState.refresh` awaited `(day, history, me)`, so the first failure skipped trends
   and insights and replaced everything with the generic card, even when the rest was current. `refreshDays` after
   every sync did the same. → T1, per-resource reads.
2. **The likeliest failure was a transport-class error, probably a cancellation.** The card had no Details, which only
   appear for HTTP errors, so it wasn't a `429`/`503`/`404`. `APIClient` reported `URLError.cancelled` as a transport
   failure, and a cancelled `Task.sleep` surfaced as an error. Transport failures weren't logged in Sync details.
   Device evidence is still pending (Copy diagnostics). → T1: cancellation is never a failure, transport failures are
   logged, and transient failures retry silently and only show past a threshold.
3. **"0 of 7": platform data plus app presentation.** The day was scored (recovery 75) but carried `calibrating: true,
   baseline_days: 0`. That's the platform's row. Our cache and decoding were ruled out by tests. The platform calibrates
   while either baseline (HRV or resting HR) has fewer than 7 nights among the 30 scored days before. So either today
   was scored before its earlier days, or the account has no HRV/RHR at night. The app showed that row's calibration
   ahead of its own score, and the widget disagreed. → T2, one decision for gauge, tiles and widget;
   `API_REQUESTS.md` → Refresh resilience §1–2.
4. **"— vs 7 d" wasn't missing data.** It was a flat delta (< 2 %) drawn as a dash. → T2: "Steady vs 7 d".
5. **The tester couldn't send diagnostics.** `POST /v1/feedback` had no caller. → T3, Profile → Report a problem.

## The store left behind by the App Group move (O1, `fix/orphaned-store`)

Builds before the App Group kept `Train.store` (+ wal/shm) in the app container; sign-out never reached that copy.
`OrphanedStoreCleanup` deletes it once at launch, after the live store opened, only when it provably isn't the live one.
Export files go when the share sheet is done, at an account change or sign-out, and at the next launch.

**Simulator-verified** (iPhone 18 Pro simulator, signed Debug build, 2026-10-23):
- SwiftData copies an app-container store into an empty group container as it opens (md5-identical), and leaves the
  source; that's why the cleanup runs after the store opened, never before.
- End to end: a fresh install (store in the group, nothing to remove); an upgrader with a store only in the app container
  (copied into the group with its data, then the app-container copy removed); an orphan with other data beside a live group
  store (removed, the live store untouched). An unsigned build (no App Group) deletes nothing (`noGroupContainer`).
- A store written by the build before `cloudKitDatabase: .none` opens with it, no read-only warning, writes go through.

**Device-verified** (your iPhone, iOS 27.0.1, 2026-10-23, `devicectl` file listings only: no screenshots, no data copied
off the phone):
- before: the orphan in the app container's `Library/Application Support`, `Train.store` 560 KB + WAL 1.6 MB from 22 Oct
  10:38, beside the live group store from today;
- after installing `e7246de` and one launch: the app container's Application Support is empty, the group store is intact
  and freshly written, and `tmp` has no export files.

**Still open on a device:** an export over AirDrop (the file stays until the share sheet closes, then `tmp` has no
`RYFT-export-*.json`).

**Before the TestFlight build that ships O1** (review N2): repeat the upgrader run on the iOS 18.6 simulator
runtime. On a signed build: move the group's `Train.store` (+ wal/shm) into the app
container, add a marker table with `sqlite3`, delete the cleanup's marker, launch once. The group store must then have the
marker table, also when it was only in the WAL, and the app container must be empty. If any runtime doesn't copy, the
cleanup needs a guard first (e.g. keep the old copy until the group store has the account's rows).

**Testers:** TestFlight `20261021.141128` predates the App Group, so its testers keep the store in the app container. The
next TestFlight build copies it into the group as it opens and leaves the old copy behind, as on your iPhone. Ship O1 in that
build (or before it): its first launch then removes the copy.

## Synchronized folders (2026-10-23, #39)

You converted `Ryft/` and `RyftTests/` in Xcode (Convert to Folder), so all four source folders are now synchronized and
new types can get their own files. That unblocks the activities work (U1 in `docs/work/2026-10-22-my-day-activities/design.md`).
- **Verified locally against `main` (02a3403).**
  - Both trees compile the same sources: 129 app and 26 unit-test Swift files.
  - `Ryft.app` holds the same 67 files, and its `Info.plist` is identical.
  - Zero warnings with `RYFT_STRICT_WARNINGS=YES`; `make lint` passes.
  - Xcode excluded `Info.plist` and `Resources/Fonts/.gitkeep`; `Ryft.entitlements` isn't copied.
- **Follow-ups it unblocks:**
  - The tracker catalog as a JSON resource instead of the generated literal (ADR 0002).
  - The Siri phrases' `AppShortcuts.xcstrings`.
  - Files shared by the app and the widget. This needs a target membership set in Xcode; after that,
    `scripts/check-shared-types.py` can shrink.

## Tracker setup (`CLAUDE_FOLLOWUP_TRACKER_SETUP.md`): honest names, the night hint, what you wear, Check sync

Plan, design, UI spec, vendor research, review log and the device session: `docs/work/2026-10-22-tracker-setup/`.
ADR 0002: the tracker catalog, bundled and remote, and untrusted.

| PR | What | Verified |
| --- | --- | --- |
| #33 `fix: source names and the night-not-synced state` | the tracker catalog (13 trackers, en + de guides, generated into Swift, a hostile-content validator); "Garmin Connect" instead of "Connect"; "Your night hasn't reached Apple Health yet" instead of "Scoring…"; "Taking longer than usual" only after a fresh status read | **merged** 750c504 · simulator: unit 774+, `TodayStatesUITests`; CI green |
| #34 `feat: tracker setup and devices & sync` | "What do you wear?" in onboarding, setup cards, Profile → Data → Devices & sync, the remote `trackers.json` (ETag, crash guard, flag off → bundled), the selection per account; Demo data no longer writes demo flags into the real account | **merged** 69e5235 · simulator: unit 835, `DevicesUITests`; device: Devices & sync with real sources |
| #36 `feat: sync check` | Check sync: newest sample per signal in 48 h from your tracker's sources; "not shared · that's normal" vs "should arrive"; honest permission wording; wired into Devices & sync and the setup step | **merged** 62c445b · simulator: unit 866, UISmoke 20; **device: Garmin "5 of 5", iPhone matched by `HKDevice.model`** |
| #37 `test: …slow status read is in flight…` | the flaky `PullToRefreshTests` race (a test fake), 6/6 after the fix | CI green |
| #32 `docs: tracker setup` | this section, Incidents, `API_REQUESTS.md` → Tracker setup, notes | — |
| #35 `ci: UI tests run on an iPhone 17 Pro…` | the runner's iOS 27.1 runtime only has "iPhone Duo"; the CI script now picks the newest runtime that has the wanted phone | **merged** 58b696c |

**Dark launch:** #34 and #36 sit behind the remote flag `devices.setup` (off). #33's changes are live: names, the night hint
and slow scoring.

**Device-verified** (the user's iPhone 16 Pro, iOS 27.0.1, Debug build, flag on for one launch only):
- friendly source names;
- Garmin Connect's real signals in Check sync;
- iPhone matching by device model.

**Still open on a device:** Apple Watch matching (no watch available), and the morning night hint (open RYFT before
Garmin Connect after 08:00).

**Follow-ups:**
- **T4 `fix: honest calibration and recovery inputs`:** waits for the platform's `hrv_baseline_days` / `recovery_inputs`.
  Until then the features line says "Readiness needs HRV" for Garmin (`RyftFeatures.baselinesWithoutHRV`, off).
- **The night window** uses fixed 04:00 / 08:00 / 15:00. It could use the Bedtime & wake time instead.
- **The SwiftData store is in the App Group container** (`TrainStore.init`, `.automatic`), so the widget can read it. Move it
  to `groupContainer: .none` with a one-time move (also needed by activities, privacy review S1). **Rule:** `.none` resolves to
  the app container's `Library/Application Support/Train.store`, the path of the copy builds before the App Group left
  behind (an earlier account's read models and pending uploads). Since `fix: remove the store left behind by the App Group
  move` (O1) `OrphanedStoreCleanup` deletes that copy once at launch, only when it provably isn't the live store. The move
  must still delete (or deliberately migrate) whatever is at that path before the container opens there.
- **Older onboarding keys** (`firstRunDone`, `aboutYouDone`, `hintSeen`) keep a deleted account's id in defaults.
- **RFC 3339 fast path** (`perf: fast date parsing for cached reads`): its equivalence with `ISO8601DateFormatter` was verified
  on iOS 27 only (millions of inputs, bit-identical); `DateParsingTests` passed on the iOS 18.6 runtime on
  2026-11-18.
- **The catalog crash-guard hashing and marker** run on main after the first frame (a few ms). Move them into one
  `@concurrent` helper.
- **RYFT on an iPhone Duo:** the tabs become a side strip. Check the layout and the UI-test queries.
- **`docs/RELEASING.md`** is referenced by CLAUDE.md and CHANGELOG but doesn't exist.
- **Two older mentions of the denylisted brand** in this file's earlier sections (the brand guard pattern finds them).
  The platform already cleaned its internal docs; do the same here.

**Needs the user:**
1. **The platform session:**
   - the brief `CLAUDE_FOLLOWUP_BASELINE_WITHOUT_HRV.md` plus `API_REQUESTS.md` → Tracker setup (§1 corrected: Garmin has
     resting HR);
   - `User.trackers`;
   - `trackers.json` on ryftlab.de.
2. **ryftlab.de/privacy:** problem reports include tracker ids and Check sync result codes; the daily catalog download (no
   account data); the tracker choice stays on the phone; vendor guides open vendor sites.
3. **Turn `devices.setup` on** only after the platform deploy, the morning device check, and the TestFlight notes below.

## Refresh resilience (`CLAUDE_FOLLOWUP_REFRESH_RESILIENCE.md`), stability, no new features

Plan, design note, UI spec and review log: `docs/work/2026-10-21-refresh-resilience/`. ADR 0001: one retry layer for reads.

| PR | What | Verified |
| --- | --- | --- |
| #26 `feat: report a problem with diagnostics` | Profile → About → Report a problem → `POST /v1/feedback`; allow-listed diagnostics (no health values, no query strings or IDs in paths, sample dates to the day); offline queue bound to the account; privacy manifest declares diagnostic data | **merged** c34bb9a · simulator: 596 unit + review suites; CI green; screenshots en/de/dark/light |
| #28 `fix: one consistent Today state` | `TodayPresentation.decide`: one decision for gauge, tiles, note, delta and widget; unknown ≠ calibrating; "Recalculating" and "needs heart-rate data" rows; dimmed, dated tiles while the night is scored; "Steady vs 7 d"; locale-aware times | **merged** 9745392 · simulator: 603 unit; CI green; screenshots rows A–E en/de/dark/light/AX3 |
| #27 `fix: refresh per resource with silent retries` | per-resource reads with their own state; one retry layer (2× foreground, full jitter, `Retry-After`); cancellation is never a failure; ordered pull (today + sync status, then the rest after the upload or 2 s; ≤ 3 in flight, ≤ 5 starts a second; a global 429 hold); error only past a threshold, or when the user can act; stale line and calm card with Details; Loaded data in Sync details; path redaction; Train queue keeps cancelled ops and stops at sign-out | **merged** d7996f5 · simulator: 652 unit + UISmoke (incl. `RefreshResilienceUITests`); CI green with #30's allowance (earlier UI smoke timeouts were the runner; see review log) |
| #31 `feat: send a refresh problem to RYFT` | Today's error card → Details → **Send to RYFT** opens Report a problem pre-filled; per-area load state and request durations in the report; one path redaction; a retry never outlives its account (epoch-guarded `exchange`); the "catching up" notice can't stick | **merged** 2b21cf6 · simulator: 719 unit + `RefreshResilienceUITests`; CI green |
| #29 `docs: refresh resilience` | this section, Incidents, `API_REQUESTS.md` → Refresh resilience §1–4, TestFlight notes en/de | — |
| #30 `ci: UI tests get 180 s before they count as hung` | UISmoke and nightly Full test plans: 60 s → 180 s per test (a timed-out test isn't retried) | **merged** 1864e28 · CI green |

**Simulator only. On your iPhone, please, and tell me what you saw:**
1. Pull to refresh on Today **5× while a sync runs** (Profile → Data → "Sync last 3 days again", then pull at once). Expected: no error card; the line goes "Syncing · …" → "Scoring your night" or "Updating…" → "Up to date · just now"; the spinner ends within about 3 s.
2. **Airplane mode on**, pull to refresh: "Offline — will sync when back", no card. Airplane mode off: it catches up by itself.
3. In the **evening, force-quit and reopen**; next **morning before the score lands**: Today shows the pending gauge with yesterday's readiness dimmed and dated and last night's raw sleep. Never "Baselines · 0 of 7".
4. **Report a problem** with diagnostics: "Thanks, your report reached RYFT". On the platform the report has the six diagnostics keys and no health values. Then in airplane mode: "Saved… sent as soon as you're back online", and it goes out when you're back.
5. **Instruments** (Release build; Time Profiler + Points of Interest + Hangs; subsystem `dev.timkrebs.ryft`, categories `reads` and `sync`). Pull to refresh 5× during a sync, 10 s apart. Record `pull-total` p50/max, `pull-gate`, `budget` max, the longest main-thread slice (target < 33 ms, look for `persist`/`saveDocument`/`WireCoding.decode`), and hangs. Cold launch 3× (App Launch): `launch` < 400 ms warm. One silent push in the background: push → last `fetch` < 25 s.

**Follow-ups (not in this release):**
- The 600 ms line hold isn't unit-testable (`@State` + `Task.sleep`); move it into a model on `AppClock`.
- The widget has no kind for "scored, no readiness" (it says "Waiting for last night").
- Writes and uploads don't honour the global 429 hold (they have their own budgets).
- `lint-strings.py`: check `%#@token@` substitutions and English plurals.
- The disclosure chevron renders white on iOS 26 (app-wide; ui-designer).
- "App too old" card: ready, unshipped until the platform signals it (`API_REQUESTS.md` §3).
- CI UI tests: the 60 s allowance is too tight on GitHub's runners. The nightly Full run on `main` timed out
  (`TrainSessionUITests`), and passing walkthroughs range from 30 to 55 s with or without #27. A timed-out test isn't retried
  (xcodebuild moves on). #30 raises UISmoke and Full to 180 s. Branches with #27 still hit it more often (3 of 8 against 0 of
  19), always with runner symptoms. performance-profiler found no app cause: a build without #27 is just as slow when starved
  (up to 60.7 s); idle CPU and accessibility trees are equal. If timeouts continue on `main` after #30, shrink the Insights
  accessibility tree (468 elements; one element per chart) and raise the walkthrough's 5 s `waitForExistence` timeouts.
- `AuthService.token()` signs out on a session-ending refresh error without checking whose session it is (a slow refresh of
  account A across a switch to B); move `forgetRequests()` into `AuthService.apply` to close a one-render gap.
- Convert `Ryft/` and `RyftTests/` to folders in Xcode (new types still go into existing files).

## Beta feedback 1: Bedtime & wake (§4)

- **Sleep schedule** (`SleepSchedule`, per account on this phone until the platform keeps it):
  wake time per weekday (weekdays + weekend, or each day), goal Peak 100 % · Perform 85 % · Get
  by 70 % (`bedtime_100/85/70`), wind-down 15/30/45/60 min, reminder and alarm switches. Edited in
  Sleep → Bedtime → Bedtime & wake and Profile → Sleep → Bedtime & wake. Opening "Set up" and
  going back saves nothing; "Turn off Bedtime & wake" returns the row to Off.
- **Tonight** (`TonightCard`): on Today from 17:00 and in Sleep → Bedtime: "In bed by 22:41 for
  100 % · wake 06:30 · need 8h 33m", the three goals, "Why this need" from `basis`. Numbers only
  from `GET /v1/sleep/plan`. Without a schedule: an invitation. Offline: the last plan for that
  night, "As of 18:02"; without one, a line saying it needs a connection.
- **Which night**: the next wake, today's while it is still ahead, else tomorrow's, as the API
  resolves `wake=HH:MM`. Friday 07:30 with Saturday at 08:00: the API answers for Friday 08:00
  and the app moves the bedtimes by a day (`BedtimePlanner.align`); `day=` is requested in
  `docs/API_REQUESTS.md` → Bedtime & wake, with the sleep schedule, planned vs actual and a
  server `BEDTIME` push.
- **Adapts** (`BedtimePlanner`): asked again when the app becomes active, after today was fetched
  again (a sync that touched it) and in the background refresh; the reminders move only when the
  bedtime moved by ≥ 10 min. One refresh at a time; an answer for a schedule or account that
  changed meanwhile is dropped.
- **Teardown**: signed out, another account, the flag off or "Turn off": reminders, alarms and
  the widget's bedtime go at once (online or not); the sign-out wipe deletes every
  `sleep.schedule.*` / `sleep.planned.*`. A reminder turned off goes at once, offline too.
- **Reminder**: a local notification (`BEDTIME`) at bedtime − wind-down for the next 7 nights:
  tonight's from the plan, later nights from tonight's time in bed at each night's wake (refined
  as the app plans them). Notification permission is asked when you turn it on (provisional
  counts as not yet: it would arrive silently). With previews hidden the lock screen says
  "Bedtime reminder", not the need.
- **Alarm**: AlarmKit on iOS 26+ (one weekly alarm per wake time, rings in Silent mode and Focus,
  Stop and Snooze 9 min; the snooze countdown is a Live Activity in the widget). Below iOS 26 a
  notification at the wake time, labelled as not ringing like an alarm. Set again once per launch
  (a restore or an iOS update leaves the switch on without alarms); when iOS doesn't allow it
  (any more) the switch turns off and Tonight and Bedtime & wake say why.
  `NSAlarmKitUsageDescription` in Info.plist (en + de). No "smart wake".
- **Planned vs actual**: the next morning Sleep → Day shows "Planned 22:41–06:30 · actual
  23:12–06:28" (planned nights kept 14 days; a night keeps its plan once its bedtime passed).
- **Widget**: "Bed by 22:41" from 17:00 the evening before until then, 00:30 too (snapshot field
  `bedtime`), updated with every plan.
- Screenshots: `docs/screenshots/{tonight,bedtime}-dark.png`.
- **Simulator / tests only.** On your iPhone: the reminder arriving at bedtime − wind-down; the
  alarm ringing in Silent mode with a Focus on, Stop and Snooze; "Bed by" on the widget in the
  evening; the morning's planned vs actual line.
- Below iOS 26 the wake notification asks for `.timeSensitive`; that needs the Time Sensitive
  Notifications capability (not added; without it it's an ordinary notification).

## Beta feedback 1: editable sleep need (`CLAUDE_FOLLOWUP_BETA_FEEDBACK_1.md` §1)

Plan for the whole brief: `docs/work/2026-10-21-beta-feedback-1/plan.md`.

**The whole brief:** six PRs. #20 sleep need (this section), #21 notifications, #22 quick
start, #24 Apple Health (opt-in), #23 Bedtime & wake, and `docs: beta feedback 1`
(TestFlight notes en + de with replies to the two comments, review log). Every PR was
reviewed and the findings addressed (`review.md` next to the plan). Merge order, expected
conflicts and **Needs you** are in the plan. In short: `push.enabled` on, the privacy policy
line, the platform requests, Time Sensitive (optional), Convert to Folder, device checks.

- One vocabulary: **Sleep need** (tonight's, from the platform) and **Baseline sleep need**
  (the part you set). One editor (`BodySettingsEditor`) and two forms (baseline sleep need in
  15-minute steps, 4–12 h; maximum heart rate 100–230 bpm) from three places: onboarding →
  About you (both values tappable, "RYFT adjusts this from your nights unless you set it"),
  Sleep → the need card (the breakdown, then "Change baseline"), Profile → Sleep and Body.
- A change saves at once (`PATCH /v1/me`): the value shows while the request is out, a
  refusal (`422`) says the range in the form and the value goes back (details keep the
  request ID). "Use the learned value" / "Use the estimate" go back. Past days keep their
  scores until "Rescore the last 90 days" (offered after a save, and in Profile).
- Screenshots: `docs/screenshots/{aboutYouSaved,sleepNeed,baselineSleepNeed,profile}-dark.png`.
- **Simulator only.** On your iPhone: onboarding with a fresh account, change the baseline
  from Sleep, check Profile shows "Set by you · learned …".

## Beta feedback 1: notifications that explain themselves (§2)

- Profile → Notifications has one `mode`: **rolling out** (`push.enabled` off for the
  account: no switches at all, the four kinds as a list with when each is sent, "We'll let
  you know here…", the stored choices kept), **not asked** (switches + "Allow
  notifications"), **denied** (switches + "Notifications are off in iOS Settings" with Open
  Settings), **allowed**. Quiet hours: the pickers only while on, default 22:30–07:00.
- When the flag reaches the account (flags refresh on app-active), the screen switches to the
  live mode when it next appears (it applies the waiting answer, `FlagStore.applyPending`), and
  Today's pre-prompt shows once for an account that synced before (tested).
- The fix for the tester is the flag: `push.enabled` to 100 % (Needs you).
- Screenshots: `docs/screenshots/notifications-dark.png` (rolling out).

## Beta feedback 1: start a workout from anywhere (§3, entry points)

- One call for every entry point, `TrainCoordinator.quickStart`: a workout in progress is
  resumed (never a second one); otherwise today's plan day, an empty workout, or the last one
  again. Today's Train card: "Start strength workout" with a plan; without one "Quick start"
  (Empty workout · Repeat last).
- From outside the app's screens (`WorkoutLauncher`): the home-screen quick action (Start
  workout / Resume workout, kept current), App Intents with App Shortcuts ("Start a RYFT
  workout", "Resume my RYFT workout"; Siri, Spotlight, Shortcuts, the Action Button), the
  Control Center / Lock Screen control (`RyftWidgets/StartWorkoutControl.swift`). A
  start runs once the tabs are on screen for an account; before that (cold launch, onboarding,
  the Health explanation) it waits; signing out or another account drops it. No link starts a
  workout (any app could open one); `ryft://train/session` only resumes.
- The control's intent exists in both targets (`OpenWorkoutIntent`, "keep identical", like the
  Live Activity's attributes): with `openAppWhenRun` the system performs the app's copy.
  Apple's forums say an `OpenURLIntent` would need a universal link (no AASA yet).
- The Live Activity now runs for the whole workout: elapsed time and the next set with its
  reps × weight, the rest countdown in between; a rest's end or skip goes back to the workout.
- **Simulator / tests only.** On your iPhone: long-press the icon → Start workout (also from a
  cold start); "Hey Siri, start a RYFT workout"; Settings → Action Button → Shortcut → RYFT;
  Control Center → + → RYFT → Start workout (does it open the app into the session?); the Live
  Activity on the Lock Screen and in the Dynamic Island during a session.
- **Not localised yet:** the Siri phrases need `AppShortcuts.xcstrings`, a new file in `Ryft/`.
  A session can add it now that `Ryft/` is a synchronized folder (#39).

## Beta feedback 1: save strength workouts to Apple Health (§3, opt-in)

- `WorkoutHealthExport` (per account): off until chosen; asked once in the first workout's
  summary ("Save workouts to Apple Health?"), and a switch in Profile → Data. Turning it on asks
  iOS for **write access to workouts only** (`toShare: [workoutType]`); RYFT then writes one
  `HKWorkout` per completed session (`.traditionalStrengthTraining`, start–end,
  `HKMetadataKeyWorkoutBrandName` "RYFT", `HKMetadataKeyExternalUUID` = session id). No heart rate,
  no energy (RYFT measures neither).
- **No double count:** workouts RYFT wrote come back through the anchored workout query; the sync
  skips them (by source bundle) and still moves the anchor. The platform already attaches the
  session's load to an overlapping watch workout or makes its own (`API.md` → sessions complete).
  Confirmation requested in `docs/API_REQUESTS.md` → Train §3.
- **No duplicates in Fitness:** once per session (checked by the external UUID in Health, and a
  second tap or a second Finish does nothing); not written when a strength, functional
  strength or cross-training workout from the watch or another app covers at least half of the
  session; when the watch's arrives later (its workout ended after the session), RYFT deletes
  its own the next time the app comes back (3 days back). Never in demo mode.
- **Permission:** the switch shows on only while iOS still allows it, rechecked whenever the app
  comes back. Refused (iOS asks once) or taken away in Health: "Allow it in Health → Sharing →
  Apps → RYFT → Workouts" with Open Health. The choice is per account and the sign-out wipe
  deletes it.
- The summary says "Heart rate from Garmin Connect" when the platform matched a watch's workout,
  else "No heart rate yet": a watch workout may still be on its way. Onboarding's line now says
  RYFT writes nothing to Apple Health unless you turn on saving strength workouts (also the
  TestFlight review notes).
- `NSHealthUpdateUsageDescription` (en + de) now says what's true; `docs/APP_STORE_METADATA.md`
  (both descriptions and the App Review notes) too. `PrivacyInfo.xcprivacy` unchanged (Health data
  was already declared; writing is not collection).
- **Your step:** the privacy policy at ryftlab.de/privacy needs the same line (RYFT may write
  strength workouts to Apple Health, opt-in).
- **On your iPhone:** turn it on after a workout; the workout appears in Fitness / Health with
  RYFT as its source; the next sync doesn't list it twice on Strain. With a watch strength
  workout too: Fitness lists one (end the watch's after the session, then open RYFT again).
  Whether a workout without energy samples counts toward any ring is not claimed in the copy.

## Sync and performance brief: where it stands

`CLAUDE_FOLLOWUP_SYNC_PERFORMANCE.md`, eight PRs: #8 gates and honest errors, #10 engine
off main, #11 background finish, #12 server scoring state, #13 launch and read models,
#14 Today's in-between states, #15 readiness widget, and this one. The sections below this
one are per PR.

**Done when**, item by item (✅ built and tested here; 📱 needs your iPhone):

| | Item | Where | Verified |
| --- | --- | --- | --- |
| ✅ | The 403 message is gone; gates prompt instead of failing | #8 | status-matrix tests; simulator screenshots |
| ✅📱 | First scores within about a minute of granting Health | #10 (the last 3 days first, then the backfill) | engine tests; the minute only on a device |
| ✅📱 | The 90-day import finishes even if the app is left | #11 (background task, `BGProcessingTask` "backfill") | coordinator tests; BG tasks only on a device |
| ✅ | The night goes up before the heart-rate backlog | #10 (`HealthStore.streams` order) | `theNightGoesUpBeforeTheDayStreams` |
| ✅📱 | HealthKit wakes complete promptly | #11 (completion after the upload) | coordinator tests; deliveries only on a device |
| ✅📱 | Locked-phone wakes resume after the unlock | #11 (`waitingForUnlock`, protected-data notification) | engine tests with the locked error |
| ✅📱 | No sync work on the main thread | #10 (`SyncEngine` actor, Debug assertion) | `…StayOffTheMainThread` tests; Instruments on a device |
| ✅ | Cold start renders cached Today without the network | #13 (SwiftData first, the rest after the first frame) | simulator `launch` interval |
| ✅ | Every in-between state exists, is honest and localised | #14, #15 | `TodayStatesTests`, `TodayStatesUITests`, screenshots en/de |
| ✅ | `API_REQUESTS.md` has the platform requests | #13 (Sync and performance §1–4) | — |
| 📱 | `STATUS.md` has the device measurements | below, to fill in | — |

**Measured so far (simulator, Debug, indicative):** launch to Today's first committed
frame 543 / 542 / 535 ms (995 ms right after installing); a 5 000-sample page gzips more
than 8× (`SyncGzipTests`); unit tests 540 passed, UI smoke (incl. the import card and the
pending gauge) passed.

**On your iPhone (brief §6), please, and tell me what you saw:**
1. A fresh account (or Profile → Full re-sync) → Health access → Today shows "Setting up
   RYFT" → the first score within about a minute → leave the app mid-import → it goes on
   (Profile → Data → Sync details: the days count up) → a notice when it's done.
   Record: seconds to the first score, minutes to the end of the import, "Uploaded" in
   Sync details.
2. Lock the phone overnight → in the morning open RYFT → "Scoring your night…" with last
   night from Apple Health → the score lands within seconds (one haptic). Screenshot both.
3. A day without opening Garmin Connect → the hint names it. Screenshot.
4. Airplane mode during an upload → the line says "Offline — will sync when back" →
   airplane mode off → it resumes by itself.
5. Instruments (Release build, Time Profiler + Points of Interest): main-thread time during
   the first import and while scrolling Today during a sync, the `launch` interval with a
   warm cache (target < 400 ms), the `upload` / `encode` intervals.

**Still yours (Apple / Supabase / platform):**
- Xcode: App Groups on Ryft and RyftWidgetsExtension (`group.dev.timkrebs.ryft`, #15).
- Supabase: Manual Linking on (#8). Platform: both gates `on` after TestFlight (#8).
- Paste `docs/API_REQUESTS.md` → Sync and performance §1–3 into the platform session
  (gzip, HealthKit UUIDs with `deleted`, hourly buckets and the TRIMP question).
- Xcode: convert the `Ryft` and `RyftTests` groups to folders (see #8's section below).

## Readiness widget (sync brief §4.8)

- `ReadinessWidget` in `RyftWidgets`: home screen (small) and lock screen (circular,
  rectangular, inline). Today's readiness with its band word; "Scoring your night…" or
  "Waiting for last night" with the last readiness dimmed; the baseline nights while
  calibrating; "Open RYFT to see your readiness." without a snapshot. At midnight the
  timeline turns the day over by itself (yesterday's score is no score for today).
- The app writes `readiness.json` (`ReadinessSnapshot`, the same JSON shape in both
  targets) into the App Group container whenever the Repository stores days or
  `GET /v1/me/sync` changes today's state, and reloads the widget only when what it shows
  changed. Sign-out removes it. Previews and tests never write the shared file.
- **Your step in Xcode (blocked on it):** Ryft target → Signing & Capabilities → + Capability
  → App Groups → + → `group.dev.timkrebs.ryft`; then the RyftWidgetsExtension target →
  the same capability and the same group (tick it). Automatic signing registers the
  group. Then `make lint` (check-entitlements) and commit the entitlements Xcode wrote.
  Until then the app writes nothing and the widget says "Open RYFT…".
- Not captured as a screenshot: a widget on the simulator's home screen needs a manual
  add. Previews: `RyftWidgets/ReadinessWidget.swift` (each family, dark and light, de).
  **On your iPhone:** add the widget (home and lock screen), open RYFT once, check it
  shows today's readiness; the morning after, "Scoring your night…" until the score lands.

## Today while data is on its way (sync brief §4.1–§4.7)

- **First import** (`ImportCard`): "Setting up RYFT" instead of the gauge until a day is
  scored: Reading Apple Health → Uploading → Scoring (the step lit from the sync's phase),
  nights, heart-rate readings and workouts as sent (each record counted once, the first
  score's window included), "Imported through 22 Aug · 61 of 90 days" from the days the
  records fall on, "You can leave the app…", and the push question ("Tell me when my first
  scores are ready", before the first sync, once). After the first score: a slim row under
  the header until the backfill is done.
- **Calibrating** (`BaselineGauge`): a ring segment per baseline night, "Baselines · 3 of 7
  nights", with the existing "N nights to go" sentence. Never an empty ring.
- **Night not scored yet** (`PendingGauge` + `RawNightCard`): outline only, yesterday's
  readiness dimmed with its date, "Scoring your night…" and "Usually ready within 20 s"
  (`expected_within_sec`), or "Waiting for last night's sleep". Beside it last night from
  Apple Health (asleep time, bed–wake, the source), labelled "not scored yet"; the tiles
  show "–". When the score lands: a cross-fade and one success haptic.
- **Watch hasn't synced** (`WatchSyncHintCard`): the freshest heart-rate source (sleep if
  none) quiet for > 6 h in the morning, > 12 h otherwise, named from HealthKit; an app's
  wording ("Open the Garmin Connect app…") or an Apple device's.
- **One status line** (`SyncStatusLineView`) under the greeting replaces `UpdatedLabel` and
  the offline pill on Today: action needed (tappable) › offline › locked › syncing · stream
  › uploading N readings › scoring › updating › paused › up to date · 2 min ago.
  `SyncService.progress` is no longer English debug text (`SyncActivity`).
- **Day markers** (`DayMarker`): a dot (scored) or a hollow dot (pending) under Strain's
  week and beside Sleep's night. Today has no date strip to mark.
- **Sync details** (Profile → Data): engine state, queue, backlog, bytes; per stream the
  count, newest record and the last page's accepted / ignored; the last 20 requests with
  status, code and request ID (`APIStatus.requests`); "Sync last 3 days again", "Full
  resync", "Copy diagnostics" (counts, dates and IDs, no health values).
- **Fixed on the way:** `Repository.refreshHistory` skipped the 90 days when only today was
  cached (a screen's own load ran first, as the demo's instant answers always do): demo
  mode showed no earlier days.
- Screenshots: `docs/screenshots/{import,pending,calibrating,watch,strain,syncDetails}-dark.png`.
- Tests: `TodayStatesTests` (which state wins, in which order), `SyncDetailsTests`,
  `SyncEngineImportCountTests`, `RawHealthTests`; UI: `TodayStatesUITests` (import card and
  pending gauge in demo mode, in UISmoke).

**Simulator only.** On your iPhone: the import card on a fresh account, the pending gauge
and raw night the morning after, the watch hint after a day without opening Garmin Connect
(§6 of the brief).

## Performance: launch, read models, signposts, gzip (sync brief §3)

- **Signposts** for every sync stage (read, map, encode, gzip, upload, score-wait,
  refresh) and for the launch (`App.init` → the first display refresh after Today's
  first frame was committed, tagged with whether cached data was there). Instruments → Points of Interest, or
  `log show --signpost --predicate 'subsystem == "dev.timkrebs.ryft"'`.
- **Launch:** Today renders from SwiftData before any request; flags, push, Train and the
  onboarding re-check wait for the first frame of a screen that stays (tabs, welcome,
  onboarding; `LaunchSignpost.afterFirstFrame()`), then run at utility priority,
  concurrently, below the sync. The sync and bootstrap's gate check don't wait for it.
- **Upload bytes:** `SyncEngineState.bytesUploaded` counts the wire (gzipped when it
  was); the per-stream bytes count the JSON, for page sizing and the backlog estimate.
- **Read models:** a write used to drop every decoded value and re-render every reader.
  Now each kind (days, trends, insights, user, sleep ranges, workouts) has its own
  revision and memo: a trends or insights refresh during a sync no longer re-decodes the
  90 days or the day details (`Repository.decodes`, tested).
- **gzip** behind `sync.gzip` (off): the encoder and the fallback are in; the platform
  request is `docs/API_REQUESTS.md` → Sync and performance §1. A 5 000-sample page
  shrinks more than 8×.
- **Hourly buckets:** not built; waiting for the platform's answer (§3 of the requests).

**Measured in the simulator** (iPhone 18 Pro simulator on this Mac, Debug, demo mode, no
cached data; indicative only): `launch` interval 995 ms on the first launch after
installing, then 543, 542 and 535 ms. (Ended at `onAppear`, the same launches measured
684, 328 and 320 ms: about 210 ms of Today's rendering weren't counted.)
**Not measured yet: everything on your iPhone.** Please, on a Release-like build:
1. Instruments → Time Profiler + Points of Interest, during the first import and while
   scrolling Today during a sync: main-thread time and the `upload` / `encode` intervals.
2. Cold launch with a warm cache (the `launch` interval, "cached data"); target < 400 ms.
3. The first import's duration and bytes (`SyncEngineState.bytesUploaded`, in Sync details
   once that screen is in).

## Scoring state from the server (sync brief §2, finding 8)

- **No more guessing with the phone's clock.** `isScored(_:since:)` compared the
  server's `computed_at` with the phone's time and gave up silently after three polls.
  Now: the first wait is the platform's own estimate (`SyncResponse.scoring.
  expected_within_sec`), then `GET /v1/me/sync` until `pending_days` no longer holds the
  touched days (doubling waits, a minute at most, five minutes in all).
- **The silent push** for a scored day ends the wait at once and joins the running sync,
  so the day is refreshed once, not twice.
- **Gates and the operator:** a `gate` in the answer ends the wait and goes to
  onboarding; `resync_requested_at` newer than the account's last full re-sync makes the
  next upload a full one.
- `AppState.syncStatus` holds the latest answer (also from onboarding's check at launch)
  for Today's pending and "scoring your night" states (next PR).

Verified: 487 unit tests, three full runs clean (+ the platform's estimate as the first
wait, the doubling and the five-minute cap, the push ending the wait and joining the run,
a push for another day not ending it, days leaving the wait as they're scored, a gate
ending it, a cancelled wait, the status kept and a gate reported, the operator's re-sync,
the uploads' scoring merged).

## Background sync: leaving the app, BG processing, HealthKit delivery, locked phone (sync brief §2)

- **Leaving the app doesn't stop the import any more.** The page in flight finishes in a
  background task (anchor committed); the rest goes to the new `BGProcessingTask`
  "backfill" (identifier in Info.plist; the `processing` background mode was already
  there), which runs until the backlog is gone and reschedules itself when iOS ends it.
  Only sign-out cancels.
- **HealthKit delivery:** observers registered during launch (`RyftApp.init`), so a
  background launch for a delivery finds them; `.immediate` for sleep, workouts and HRV
  only; each delivery completes right after its upload, not after scoring and refreshes.
- **Locked phone:** waiting for the unlock, not a failure; it resumes on
  `protectedDataDidBecomeAvailable` and on the next app start.
- **Background runs** fail fast (no waiting for a network, 20 s per request, 25 s per
  resource) and skip the scoring wait; the platform's silent push refreshes the days.
- **Deletions in Apple Health** are collected per account (bounded) for the platform,
  which can't match them yet (request in `docs/API_REQUESTS.md`, later PR).

Verified: 471 unit tests (+ delivery completion timing incl. joined, failed and cancelled
runs, background session and skipped scoring wait, finishing in a background task and its
expiry, the backfill loop and its expiry, the engine stopping after the page in flight,
locked phone and resume, deletions kept and bounded, observers once).
**Not verified on a device:** background launches for HealthKit deliveries and the BG
processing task only happen on a real iPhone. To try the backfill task in the debugger:
`e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"dev.timkrebs.ryft.backfill"]`.

## Sync engine: order, first score first, pipelined (sync brief §2, first part)

- **`SyncEngine`** (actor) reads, maps, encodes and uploads; `SyncService` stays the
  observable face. Streams go night-first (sleep, HRV, resting HR, breathing rate, SpO₂,
  workouts, then heart rate, steps, energy, VO₂ max).
- **First score first:** an account's first sync sends the last 3 days of every stream
  and stops; the coordinator scores and refreshes Today, then continues with the anchored
  90-day backfill (`.backlog` run).
- **Pipelined, pages by bytes:** the next page is read while the current one uploads
  (one ahead, never more); pages hold what fits 2 MB at the measured bytes per record;
  `413` still halves.
- **State per account** (`SyncEngineState`): phase, stream, per-stream counts, bytes and
  date range, last error with request ID. The import card and Sync details build on it.

**Finding #11 of the brief (sync work on the main thread) did not hold.** The brief says
the target builds with `SWIFT_APPROACHABLE_CONCURRENCY = YES`; only the widget and UI-test
targets do. In the app target a nonisolated `async` function runs on the global executor,
so `HealthKitManager`'s mapping and `APIClient`'s encoding already ran off the main
thread. A probe against `main` (a `HealthStore` recording `Thread.isMainThread` in
`nextPage`, driven by the `@MainActor` `SyncService`) confirmed it: off the main thread.
The engine keeps it that way whatever the build setting becomes, and
`readingMappingEncodingAndUploadingStayOffTheMainThread` guards it. Instruments numbers on
your iPhone are still open (perf section, later).

Verified: 453 unit tests (+ order, nothing on the main thread, the two-phase backfill,
one page ahead and never more, page sizes from measured bytes, persisted state and
errors, a full re-sync, the backlog run and that a cancelled run doesn't continue).

## Account gates and honest errors (sync brief §1, `CLAUDE_FOLLOWUP_SYNC_403.md` §1–§3)

**Root cause of "RYFT didn't accept your sign-in · HTTP 403"** (from the platform's
`docs/STATUS.md`, incident 2026-10-20, so the `kubectl` steps of the 403 brief weren't
needed): every `POST /v1/sync` of the one account (Apple and email reach the API as the
same user) answered `403 consent_required`. Consent is enforced on sync, nobody had a
consent yet, and the app showed every `401` **and** `403` as a sign-in failure. The
invite gate was off; there was no second account. The platform has since put both
gates in `warn` until this app's screens are on TestFlight.

What changed:
- **Errors say what is wrong.** `APIError.http` carries the body's `code`. `401` →
  "Your session has ended" (only after the refresh failed); `403 invite_required` /
  `consent_required` → a gate, reported to `APIStatus`, never shown as a failure; a
  code-less `403` → "This is built into RYFT and can't be changed". Details show
  status, code and the request ID exactly as received.
- **Gates.** `X-RYFT-Gate` on a served request (warn mode) is reported like a refusal.
  After a hard `403 invite_required`, only onboarding's routes go out. A sync refused at
  a gate pauses (`SyncService.pausedFor`), keeps the page's anchor and doesn't count as a
  failure.
- **`OnboardingCoordinator`** decides from `GET /v1/me`, `GET /v1/config` and
  `GET /v1/me/sync` on every launch and sign-in: invite (only when the platform says its
  gate applies), consent (policy in force), about you (birth year → the platform's max-HR
  estimate). Full screen on an account's first run (per account), a sheet over the tabs
  afterwards; Today shows "Action needed" while one is put off. Nothing syncs before
  consent or while the account is unknown, the gate is re-checked before every page, and
  after agreeing the first sync starts at once. Train keeps writes refused at a gate.
- **`account_hint`** → "This is a new RYFT account" once per account, with "Use the other
  account" (signs out).
- **Profile:** Sign-in methods (identities, "Add Sign in with Apple" through Supabase
  identity linking), Privacy (consent date and version, withdraw), birth year and the
  max-HR source with "Use the estimate".
- **Every request** sends `X-RYFT-Device-ID`; every sync `app_version`, `os_version` and
  `source_bundle_id`. Mirror: the Beta and "Accounts and sync state" shapes, contract
  check extended to `SyncStatus` and `ModelInfo`.

Verified: 441 unit tests (56 new: the status matrix, the onboarding decision table, the
flow, no sync before consent or an unknown account, a gate between pages, account switch,
invite link, the review's edge cases), the contract check (24
examples), strict build, `make lint`, `make style`. Screens captured in the simulator
(dark/light, en/de): `docs/screenshots/onboarding-*.png`.

**Not verified on a device**, please run on your iPhone (Debug build, production):
1. Launch: the consent sheet appears over Today (your account has no consent). Agree →
   the sync runs; Profile → Privacy shows today's date and policy `2026-10-20`.
2. Log out → Continue with Apple → straight to Today (same account), no "log in again".
3. Profile → Sign-in methods lists both methods.
4. Profile → Privacy → Withdraw → Today says "Action needed"; Review → agree again.

**Your steps:**
- Supabase → Authentication → Settings → **Manual Linking** on, for "Add Sign in with
  Apple" (without it the app says linking isn't switched on yet).
- Once this is on TestFlight: both gates `on` on the platform (its `STATUS.md` →
  Accounts and sync, step 6).
- `ryftlab.de/support` is named in the account-hint sheet; it has to exist.
- ~~`Ryft/` and `RyftTests/` to synchronized folders~~ — done 2026-10-23 (#39).
- `Package.resolved` on `main` doesn't match the package requirements (dependabot's
  swift-crypto 5.0.1; the resolver picks 4.5.2 and adds swift-issue-reporting). CI
  resolves on its own; open the project in Xcode once and commit what it writes.

Tooling for sessions without Xcode: `make strings` (`scripts/sync-strings.py`) syncs the
string catalog from the last build, as Xcode does on build; `scripts/screenshots.sh`
also takes the Debug screens (`-RyftScreen consent`, …).

## Platform wiring — every API.md endpoint has a caller

The follow-up brief `CLAUDE_FOLLOWUP_PLATFORM_WIRING.md` was written against an older
snapshot. Its §0 (the `SyncCoordinator` step) had already landed as `8fc32bd`, and remote
config and push already existed in a first form. Each section below adjusts the existing
code and ends in its own commit:

| § | Commit | What changed |
| --- | --- | --- |
| 0 | `122c66a` | Associated Domains kept empty (your change) and `CLAUDE.md` committed; background identifiers and modes checked against the code |
| 1 | `d343762` | Mirror: the M4 sleep fields, `SleepPlan`, five trend metrics, open `InsightKind`, the journal types, eight `PlatformAPI` methods, fixtures from API.md, `MirrorDecodingTests` |
| 2 | `2bb6922` | Flags: TTL counts from `evaluated_at`, a cache per account, a flip waits for the next screen appearance; `physiology.card` / `coach.enabled` reserved (TODO). The physiology card from the previous pass was removed, as the brief asks. |
| 3 | `988270d` | Push: the capability (`aps-environment`); the environment read from the signed profile; the one-sentence pre-prompt that returns once after 14 days; the registration record in SwiftData; DELETE before sign-out and account deletion; a 25 s silent-push budget; categories without actions; the Notifications screen explains the rollout when the flag is off |
| 4 | `92108ad` | Sleep: need bar, quality / restorative / consistency tiles, nap chip, bedtime strip, Planner (`sleep.planner`), baseline source in Profile, insight kinds |
| 5 | `61f891b` | Journal: Today card and sheet, Profile → Journal, Insights → Behaviors; hidden while `/v1/behaviors` answers `404` |
| 6 | `f2fe438` | One `AppRoute` parser for links, pushes and insights; the AASA request |
| 7 | `318d769` | Strain: cardio / strength split, workout → session link, record wording from `PR_BODY_*` |
| 8 | `111063f` | Status: `422` inline, `409` id taken, `404` not live, `204` no plan |

**Tests:** 385, all green. They ran in Xcode through its test runner, which works from
this session; only command-line `xcodebuild test` doesn't. **Build:** zero warnings in
our targets. **Strings:** English and German complete (`make lint`).

### Endpoint → screen coverage (API.md → Screens → endpoints)

| Screen | Endpoint | Where in the app |
| --- | --- | --- |
| Today | `GET /v1/days/{today}` | `TodayView` / `TodayViewModel` (ring, tiles, HRV, RHR, need and debt) ✓ |
| Today — Trends | `GET /v1/trends?metric=readiness&range=7d` | Today trends card ✓ |
| Sleep — Day | `GET /v1/days/{day}` → `sleep` | `SleepDaySection`: total, stages, hypnogram, need bar, tiles, nap ✓ |
| Sleep — Week / Month | `GET /v1/sleep?range=` | `SleepRangeSection`: bars, averages, consistency, bedtime strip, nights ✓ |
| Sleep — Planner | `GET /v1/sleep/plan?wake=` | `SleepPlannerSection` (`sleep.planner`) ✓ |
| Strain | `GET /v1/days/{day}` → `score.strain`, `strain`, `workouts` | `StrainView`: gauge, cardio / strength split, zones, activities ✓ |
| Strain — workout | `GET /v1/workouts/{id}` | `WorkoutDetailView`, with the link to its session ✓ |
| Insights | `GET /v1/insights`, `GET /v1/trends` | `InsightsView`: kind icons, card → chart, all 14 metrics ✓ |
| Profile | `GET` / `PATCH /v1/me`, `POST /v1/recompute` | `ProfileView`: max HR, baseline source, Use the learned value, Apply & recompute ✓ |
| Profile — Delete account | `DELETE /v1/me` | `AuthService.deleteAccount` (push deleted first) ✓ |
| Profile — Notifications | `User.notifications`, `PATCH /v1/me/notifications` | `NotificationSettingsView` ✓ |
| (launch, every 6 h) | `GET /v1/config` | `FlagStore` + `FeatureFlags` ✓ |
| (after first sync, token change, sign-out) | `POST` / `DELETE /v1/devices/{id}/push` | `PushRegistrar` ✓ |
| Notifications | push payloads | `AppDelegate`, `PushCategories`, 17 loc-keys in en and de ✓ (API.md lists 17, the brief said 18) |
| (after Sign in with Apple) | `POST /v1/me/apple-authorization` | `AuthService` ✓ |
| Strain — Train | `GET /v1/plans/today`, `PUT /v1/sessions/{id}`, `…/complete` | `TrainSection`, `SessionController` ✓ |
| Strain — Train: plans | `/v1/plans…` | `PlansView`, `PlanDetailView`, `PlanBuilderView` ✓ |
| Journal | `GET` / `PUT /v1/journal/{day}` | `JournalCard`, `JournalSheet` ✓ (hidden until M5) |
| Insights — Behaviors | `GET /v1/behaviors/impact` | `BehaviorsSection` ✓ (hidden until M5) |
| Profile — Journal | `GET` / `PATCH` / `POST /v1/behaviors`, `DELETE /v1/behaviors/{id}` | `JournalSettingsView` ✓ (hidden until M5) |
| Strain — Train: library, history | `/v1/exercises…`, `GET /v1/sessions` | `ExerciseDetailView`, `TrainHistoryView` ✓ |
| (background) | `POST /v1/sync` | `SyncService` through `SyncCoordinator` ✓ |

`GET /v1/days?from&to` feeds the 90-day history. `GET /v1/workouts?from&to` is used by
the data export.

### Push setup

- **Capability:** Push Notifications (`aps-environment` `development`; the export
  re-signs it as production). `PushRegistration.env` comes from the embedded profile's
  `aps-environment`.
- **Before a push can arrive, someone has to act on the platform side:** turn
  `push.enabled` on and allow-list the account (`../plattform` `OPERATIONS.md` → Feature
  flags). Until then the pre-prompt stays hidden, and Notifications explains the rollout.
- **Later:** the Notification Service Extension, which adds the ring image
  (`RyftNotificationService/` sources and the tested `NotificationRing`). Add it as a
  target in Xcode when wanted.

### Waiting for M5 deployment

The journal endpoints are committed on the platform but not deployed. Production answers
`404`, so the Today card, Profile → Journal and Insights → Behaviors stay hidden with no
error. Against compose (or in demo mode) all three show up.

### Universal links

No `associated-domains` entitlement until `ryftlab.de` hosts an AASA with the app's paths (an empty array blocked launching; `make check-entitlements` now guards it). The
request is in `docs/API_REQUESTS.md`, with app ID `M77SKHKG63.dev.timkrebs.ryft` and the
paths. `ryft://` links and notification taps work now.

### Device verification (brief §9) — not done here; needs your iPhone

I have no device. Everything above is verified in unit tests and Xcode previews only. To
verify on a Debug build:

1. Sign in, sync, see the pre-prompt, Allow. Profile → Developer shows `POST 204`.
2. With `push.enabled` on for the account, the next `MORNING_SCORE` arrives in German.
   The silent refresh updates Today first, and a tap opens that day.
3. Planner with three bedtimes, and the need bar on a real night.
4. Journal saved for yesterday and read back. Create and delete one custom behavior.
   This needs M5 deployed, or compose.
5. Notification toggles round-trip. Sign-out deletes the token (`204`).

Screenshots go here once taken. `make check-swift` in `../plattform` (it decodes this
mirror against a running stack) is for you to run, since the platform repo is read-only
for me.

**Preview captures, compared with the board (dark and light):**
- Sleep Day with the need bar
- Week with the bedtime strip
- Planner
- Journal sheet
- Behaviors section
- Notifications settings


## Platform parity (WHOOP's iOS stack) — §1–§9 written; device and CI checks open

### Done-when checklist (brief §10)

| Criterion | State |
| --- | --- |
| Every view model and state machine tested | ✅ 318 unit tests, all green in Xcode |
| Offline history works | ✅ in tests (`RepositoryOfflineTests`, SwiftData read models); ⏳ device check: airplane mode, relaunch, scroll 90 days |
| Sandbox push arrives | ⏳ capability and registration done; device check open (Platform wiring → Device verification) |
| A universal link opens the right screen | ✅ router tested for every path; `ryft://` works now; ⛔ `https://` needs `applinks:ryftlab.de` and the platform's AASA paths |
| Flags toggle without a rebuild | ✅ observation test; ⏳ device check: flip a flag on the platform, return to the app |
| CI green, one nightly TestFlight build | ⏳ workflows written, not yet run: no GitHub remote push from here, and the ASC secrets and paid team are missing (`docs/CI.md`) |
| Docs: ARCHITECTURE.md, CI.md, STATUS.md | ✅ |

### §9 — CI/CD

- `.xcode-version` (27.1) and four workflows in `.github/workflows/`:
  - `ios.yml`: PRs and main
  - `nightly.yml`: Internal group
  - `weekly.yml`: External group, Mondays 07:00 Berlin
  - `release.yml`: manual, raises `VERSION`

  They share `_testflight.yml` and `.github/actions/setup`.
- Signing: `-allowProvisioningUpdates` with the ASC API key (not fastlane match). The
  secrets are `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8`.
- `scripts/testflight.py` handles What to Test, groups and beta review over the App
  Store Connect API, with the standard library only.
- `VERSION` is the marketing version. It's passed to xcodebuild, so the pbxproj isn't
  edited. The build number is the UTC build time, `yyyyMMdd.HHmmss`, from
  `scripts/build-number.sh`, which CI and `make archive` share.
- `.swiftformat` and `.swiftlint.yml`, plus `make style` and `make format`.
- **`.gitignore` no longer ignores `*.xcodeproj/`.** Until now the project wasn't in
  git, so a fresh clone (or CI) had nothing to build. It's committed with this section;
  `xcuserdata` stays ignored.
- **Not verified here:** SwiftFormat and SwiftLint weren't run locally (the agent's
  shell was unavailable at the time). Run `make style` once; if it reports anything,
  `make format` and commit. The workflows haven't run yet: the first PR is the test.
  The macOS runner image needs Xcode 27.1; otherwise change `runs-on` or
  `.xcode-version`.

### §1–§8

Design notes are in `docs/ARCHITECTURE.md` (one section per brief section). Each
section is its own commit, and every commit has green tests and zero warnings in our
code.

| § | What | Tests |
| --- | --- | --- |
| 1 | Protocol seams, `AppEnvironment` live / preview / test | `EnvironmentTests` |
| 2 | `@Observable` view model per screen | `ViewModelTests` |
| 3 | SwiftData read models behind `Repository`, TTLs, migration, wipe on sign-out | `RepositoryTests` |
| 4 | `SyncCoordinator` actor, `BGProcessingTask` compaction, calendar reminders | `SyncCoordinatorTests` |
| 5 | GameplayKit state machines: sync, auth, live session, Health onboarding | `StateMachine*Tests` |
| 6 | Component catalog (Debug), `Theme.Motion`, coach marks, Health illustration | previews |
| 7 | Push registration, silent refresh, categories, loc-keys, deep links, Profile → Notifications | `PushAndDeepLinkTests` (36) |
| 8 | `FlagStore` + `FeatureFlags` actor: `GET /v1/config` at launch and every 6 h, SwiftData cache, Debug overrides, gates | `FeatureFlagsTests` (15) |

- **Tests:** 318 pass, run in Xcode. `RepositoryOfflineTests` used the real time and failed after 23:00 (the advanced hour crossed midnight); it now uses a fixed morning time.
- **§5 flake fixed:** `LocalSessionExercise.sets` is an unordered SwiftData relationship, so
  the rest-timer test now picks two distinct sets.
- **In-memory stores:** each `TrainStore(inMemory:)` now gets its own name, so parallel
  tests no longer share one.

### §7 and §8 — open items

Superseded by **Platform wiring** above: push setup, the AASA, the Notification
Service Extension, and the flags that are only reserved.

## Chart language and instrument components — done

The brief's sections 1–2 are done; its Today layout section never arrived.

- **Chart language.** `ChartStyle` + `MetricSpec`, documented in `docs/CHART_STYLE.md`.
  - Applied to the trend charts (Today, Insights), sleep per night, both hypnograms,
    workout heart rate and e1RM.
  - catmullRom, area fills, gradients, the ring glow and count-ups are removed.
- **New components** (`Design/`), each with dark and light previews:
  - `MetricGauge`: now on Today (readiness) and Strain (day strain), replacing the 220 /
    200 pt rings.
  - `RangeBar`, `DeltaLabel`.
  - `ZoneBar`: replaces `ZoneMinutesView`.
  - `MiniHypnogram`.
- **Colours.** `MetricStrain` (blue) and `MetricSleep` (indigo) were added, ≥ 4.5:1 in
  both appearances.
- **Not placed yet**: `RangeBar` and `MiniHypnogram` wait for the Today layout.
- **API requests**: strain band, strain target, baseline σ, resp / SpO₂ trends (see
  `docs/API_REQUESTS.md`). Until then the gauge's target arc stays empty and the bands use
  the 30-day min / max.
- **Tests**: 10 new chart tests (scales, ticks, deltas, range stats).
  - A parameterized SleepMath test used dictionaries as arguments, so its case names
    changed per process and Xcode waited for results that never came. It now uses arrays.
  - Verified in Xcode: 174 passed, before that fix.
  - Command-line `xcodebuild test` can't run from the agent's environment: the simulator
    launch fails with "Pseudo Terminal Setup Error" (EPERM), and xcodebuild then doesn't
    exit. Please run the tests once in Xcode.
- **Strings**: German complete, stale keys removed (`make lint` passes).

## App Store readiness — done

Audited on **2026-10-19** with **Xcode 27.1 (27A9275), iOS 27.1 SDK**. The audit used
Apple's current documentation, not memory. The checklist is `docs/APP_STORE.md`, and it has
no open *fix* rows.

- **Privacy** (`7cd708e`):
  - `PrivacyInfo.xcprivacy`: no tracking, 7 linked data types, UserDefaults `CA92.1`.
  - Health purpose string in en and de; the unused write string is removed.
  - A "Connect Apple Health" explanation comes before the permission prompt.
  - "No Health data yet" hint when access is denied.
  - Privacy Policy and Terms in in-app Safari (Welcome, Create account, About).
  - Export my data (JSON via the share sheet).
  - Wellness disclaimer in About and on Insights.
- **Release hygiene** (`9213d79`):
  - `ITSAppUsesNonExemptEncryption = NO`; background modes `fetch` only.
  - Graphite launch screen; no Mac or Vision Pro.
  - Associated Domains `applinks:ryftlab.de`, with the universal-link auth callback.
  - Version 1.0.0 with a timestamp build number.
  - `make archive` with `scripts/ExportOptions.plist`, and a Licences screen.
- **Accessibility** (`89e3d9a`):
  - Audio Graph descriptors on the trend, e1RM and heart-rate charts.
  - A recovery band word on Today.
  - Light-mode contrast ≥ 4.5:1, with `OnAccent` for labels on teal.
  - 44 pt targets.
  - Today tiles stack at AX sizes.
  - German complete; `make lint` → 0 problems.
- **Smoke UI test**: `RyftUITests/StoreSmokeUITests.swift`.
  - The demo walkthrough passes.
  - The reviewer walkthrough (log in → tabs → Delete account → Cancel) skips without
    credentials.
  - The Train UI test still passes.
- **Tests**: 164 unit tests and 2 UI tests passing, 1 skipped (iPhone 18 Pro simulator).
  Zero warnings.

## App Store readiness — open / user only

Only the account holder can do these; the full list is in `docs/APP_STORE.md` §6.

- **Uploadable ipa: not produced.** `make archive` builds and verifies an unsigned Release
  archive. The export needs the paid Developer Program team (Personal Team can't sign
  HealthKit background delivery, Sign in with Apple or Associated Domains for distribution).
- **Privacy report**: Organizer → Generate Privacy Report on the signed archive. Compare it
  with §1.
- **Reviewer demo account** (30 days of synthetic data). Then run
  `testReviewerWalkthroughCancelsDeletion` with `TEST_RUNNER_RYFT_DEMO_EMAIL` /
  `TEST_RUNNER_RYFT_DEMO_PASSWORD`.
- **Simulator only so far**: HealthKit permission flow, Instruments memory peak on the first
  90-day sync, Network Link Conditioner, one iPad run (compatibility mode).
- **Website**: `/privacy`, `/terms` and `/support` on ryftlab.de, and the AASA file for
  `/auth/*`.
- **App Store Connect**: age rating, App Privacy, Accessibility Nutrition Labels, DSA trader
  status, review notes.

## Go-live pass (accounts, live host) — done

This pass checked `CLAUDE_FOLLOWUP_APP_GOLIVE.md` against what an earlier session had built.
It added the missing pieces and brought the models in line with the current `API.md`,
which now includes Train.

- **Config.** The real Supabase URL and publishable key are in
  `Config/Production.xcconfig`.
  - `PlatformConfig` validates all three values. Placeholders and unexpanded values count as
    missing, and Release also requires HTTPS.
  - A missing value stops Debug at launch; Release shows only a "misconfigured build" screen.
    There is no fallback host.
  - ATS is HTTPS-only in Release. `Info.plist` is preprocessed, and only `Debug.xcconfig`
    turns `NSAllowsLocalNetworking` on. Verified in the built Debug and Release plists.
  - The Info.plist strings are now manual catalog entries, with German for the Health prompt.
- **Auth gate.** `AuthService.state` is `.restoring` / `.signedOut` / `.signedIn`.
  - `.restoring` shows a splash with the mark, and is skipped when a session is stored.
  - The cause of the earlier flaky `authFailureOnTokenSignsOut` is fixed: a late
    `.initialSession` re-applied the stored session after a sign-out.
- **Sign-out reasons.** A second `401`, a revoked refresh token or a token failure show "You
  were signed out" on Welcome.
  - After a deletion Welcome says what was erased, and that the sign-in removal "will finish
    in the background" when `auth_user_deleted` is false.
  - A `503` on delete says nothing was deleted.
- **Apple.** After Sign in with Apple the app sends `POST /v1/me/apple-authorization`, once,
  with the authorization code.
  - `422` and `501` are ignored; a `503` is retried once. The code is never logged.
  - Also mirrored: `AccountDeleted.apple_token_revoked` and `AppleAuthorization`.
- **Check your inbox** gained "Use another email".
- **Requests** send `Accept-Language`, so exercise names follow the phone's language.
- **ConnectivityMonitor**:
  - Offline, nothing is requested and Today shows an "Offline" pill.
  - Reconnecting syncs, refreshes and replays Train's queue.
- **Sync**:
  - HealthKit anchors are keyed by the signed-in user id; old anchors migrate once.
  - After `days_touched`, the app waits ~3 s and reloads Today.
  - "Updated hh:mm" comes from `computed_at`.
- **Contract (`API.md` Swift mirror)**:
  - `DailyScore.strength_min` / `volume_kg`, `DayStrain.muscular_trimp` / `sessions`,
    `Trend.from` / `to`.
  - All of Train: `Muscle` enum, `name_en` / `name_de`, `ExerciseInput`, `SessionSet`,
    `SessionSummary`, `PlanSummary`, `PlansOverview`, `PlanTarget` fields, `PR.set_id` /
    `session_id`, `ExerciseHistorySession`, `E1RMPoint`, `SessionComplete { ended_at }`.
  - Naming difference: `Session` is `TrainSession`, because Supabase's `Session` is taken.
  - Fixtures were rebuilt from the API.md examples.
- **Bugs fixed by the contract.** A finished session was PUT as `completed`, which the
  platform refuses.
  - It is now PUT as `in_progress` until `…/complete` succeeds, and complete sends
    `ended_at`.
  - Pause is `DELETE /v1/plans/enrollment` and resume enrols again. The paused plan is
    remembered locally: see `docs/API_REQUESTS.md`.
  - The Today card's "load" is the session's `strain`.
- **Tests**: 163 Swift Testing tests plus the UI test, all passing on the iPhone 18 Pro
  simulator.
  - New: platform config, the auth state machine and notices, the Apple code, plain-text
    `429`, the `409` session body, `Accept-Language`, a single `503` retry, anchors per user.
  - Fixtures for every new shape.
- **German** for the new strings.
- **Preview captures** in `docs/screenshots/`: Welcome (dark, light, signed-out notice),
  Create account, Log in, Today (dark, light, offline), Profile, all in both schemes.
- **Build**: zero warnings.

## Go-live pass — open / blocked

- **§6 device run: not done.** It needs a real iPhone with the Release config. Every device
  build still fails at signing: `DEVELOPMENT_TEAM` is a free Personal Team, which can't
  provision Sign in with Apple. Not run yet:
  - fresh install → create account → confirm → HealthKit → first sync
  - relaunch
  - log out / Apple sign-in
  - airplane mode
  - delete account
  - recording the request IDs of the first `/v1/sync` and `/v1/days/{today}`
- **`make check-swift` in `../plattform`**: please run it against the new models. It compiles
  the Swift mirror and decodes a live stack.
- **Release configuration → `Config/Production.xcconfig`** must be set in Xcode (Project →
  Info → Configurations). Until then Release uses the git-ignored `Config/Release.xcconfig`,
  which includes Production, so a fresh clone needs `make config`.
- **Supabase project**: please confirm `ryft://auth/callback` is in Authentication → URL
  Configuration → Redirect URLs.

## M3b Train — done

Built against the M3b shapes and the platform's Train brief
(`plattform/CLAUDE_FOLLOWUP_TRAIN.md`), because `API.md` has no Train section yet. Open
contract points are in `docs/API_REQUESTS.md`.

- **Wire models** in `Networking/Models.swift`: Exercise, Plan / PlanDay / PlanExercise,
  Progression, Enrollment, PlanCatalog, PlanToday / PlanTarget, TrainSession / exercises /
  TrainSet, PersonalRecord, CompletedSession (Session + `prs`), ExerciseHistory.
  - Workout gains `session_id` and `muscular_load`; DayStrain gains `sessions`.
  - Unknown enum values fall back to a neutral case.
- **Endpoints** (`APIClient+Train.swift`):
  - exercises (+ custom, history)
  - plans (list, detail, PUT, DELETE, enrol, leave, pause)
  - `plans/today` (`204` → nil)
  - sessions (list, GET, PUT with `409` → `.conflict`, complete, DELETE)
  - `APIClient.exchange(accepting:)` returns accepted statuses with their body.
- **Local-first store** (SwiftData, `Train/Model/`):
  - `LocalSession`, `LocalSessionExercise`, `LocalSet`, `CachedExercise`, `CachedPlan`, plus
    a persisted outbox (`PendingTrainOp`).
  - Wiped on log out and account switch.
- **TrainSyncService**:
  - 2 s debounced whole-document PUT; one queued PUT per session.
  - Ordered replay on reconnect (`NWPathMonitor`, app active).
  - `409` → merge by set id (later `updated_at` wins, the local set on a tie; locally deleted
    sets stay deleted) → PUT again, at most 3 rounds.
  - Finish → PUT + complete. Offline it marks `pendingCompletion` and the UI says "will sync".
  - 4xx ops are set aside; 401/408/429/5xx and transport errors keep the queue.
- **TrainLibrary**: exercises, plans, enrolment, today's plan and recent sessions, cached for
  offline browsing and refreshed on app active.
- **Screens** (`Features/Train/`), each with dark and light `#Preview`s:
  - Strain → Train section: Start workout / resume, Today's plan, My plans, History.
  - Start sheet: today's plan, repeat last, a plan day, empty.
  - **Live session**:
    - elapsed time and the rest timer: auto-start after a check, per-exercise rest, ±15 s,
      skip; inside a superset the rest comes after the round
    - targets ("4 × 5 @ 80 kg") and ghosted last-time values
    - 56 pt set rows (kg / reps / RPE / warm-up / check) and the custom keypad (±2.5 kg,
      ±1 rep, Next, locale decimal separator)
    - plate calculator (20 kg bar, 2.5–25 kg plates)
    - add exercise (search, muscle/kind filters, custom form), reorder, superset bracket
    - summary (duration, volume, muscular load, strain, PRs with a small celebration,
      notes); discard only after confirmation
    - haptics on set check and rest end; the screen stays awake
    - VoiceOver: "Set 2 of 5, 8 reps at 80 kilograms, completed", with actions
  - **Rest timer Live Activity**: `RyftWidgetsExtension`, lock screen + Dynamic Island,
    countdown, next set, Done → `ryft://train/session`. Local only:
    `NSSupportsLiveActivities`, no push.
  - **Plans**: list (built-in, mine, active) with pause / resume / leave. Detail by week →
    day → exercises with Start. **Builder**: goal, days/week, weeks or repeating,
    progression (linear / percent / none), per-day exercises (sets, rep range, % 1RM / RPE /
    kg / bodyweight target, rest, superset), live validation. Enrol / switch with
    confirmation.
  - **History** by week (volume, load), session detail. **Exercise detail**: 90-day e1RM
    chart, PR badges, recent sets.
  - **Today card**: "Today: Upper A · 5 exercises · ~55 min" → Start; in progress → Resume;
    afterwards "Done · load 85.0 · 2 PRs".
  - **Strain activities**: sessions with a dumbbell and load chip; a Garmin workout whose
    `session_id` matches is merged into one row.
- **Demo mode**: `MockTrainSource` plays the platform:
  - 28 exercises, the 4 built-in templates from the brief plus 1 custom plan, an active
    Upper/Lower enrolment
  - 90 days of progressive history linked to MockData's strength workouts
  - completion returns a demo load (calibrated to ≈ 85 / strain ≈ 11) and PRs
- **Tests**: 137 Swift Testing tests in 14 suites (44 new) plus 1 UI test. All of them pass on
  the iPhone 18 Pro simulator (iOS 27).
  - fixtures for every new shape
  - e1RM display maths (Epley, capped at 12 reps, as the platform scores)
  - plate calculator
  - rest-timer state machine
  - plan-builder validation
  - offline queue replay order, debounce, 409 merge and re-PUT, and refused ops, against a
    stub `URLProtocol`
  - UI test (`RyftUITests` scheme): start → log 2 sets → kill → resume → finish
- **German** for all Train screens (269 strings, plural variants) and the widget's own
  catalog.
- **Preview captures** in `docs/screenshots/train-*.png`: live session (dark, light, keypad),
  plan builder (dark, light), exercise detail (dark, light), summary, Strain section, Live
  Activity (lock screen, Dynamic Island). Compared with the brand board: Graphite / Slate
  surfaces, Teal accents, Satoshi, tracked labels. Fixed during review:
  - the keypad covered the focused set
  - summary icons animated off-centre
  - the demo load was too high
- **Build**: zero warnings in app, widget and test code (simulator, Debug).

## M3b Train — open

- **Done in the go-live pass:** the app mirrors `API.md` → Train, and the fixtures are
  rebuilt. Two points are still open in `docs/API_REQUESTS.md`:
  - deleting a set mid-session
  - a paused enrolment in `GET /v1/plans`
- **Device test, not done.** Blocked by the signing issue below.
  - One real session in airplane mode; reconnect; verify it lands in `/v1/sessions` and the
    day's strain rises.
  - Live Activity on the lock screen and in the Dynamic Island, and its Done deep link. The
    simulator doesn't run Live Activities from previews.
  - Haptics.
  - Everything Train was verified with unit tests, previews and the UI test in the
    simulator's demo mode only.
- **`RestTimerAttributes` is declared twice** (app and extension, identical). Prefer one file
  with membership in both targets (Xcode File inspector).
- **UI test target** has no *Target Application* (the tool couldn't set `TEST_TARGET_NAME`),
  so it launches the app by bundle ID. It runs on its own `RyftUITests` scheme, not in the
  `Ryft` scheme's test action.
- **Log out drops unsynced sessions** with the rest of the per-user data. A warning in the
  log-out confirmation when `TrainSyncService.pendingCount > 0` would help.
- German for Train is machine translated like the rest of `de`; it needs a native review.
  Exercise names come from the server's `name` (the platform has `name_de`).
- Intermediate Train commits reference each other (session ↔ history ↔ plans); only the last
  one builds on its own.
- ~~`AuthServiceTests/authFailureOnTokenSignsOut` flake~~: fixed in the go-live pass.

## Blocked on Apple configuration (Train)

- The widget extension needs an App ID (`dev.timkrebs.ryft.RyftWidgets`) under a **paid**
  team, like the app. Live Activities themselves need no capability.

## Done (before M3b)

- **Brand**: `Theme` palette as asset-catalog colour sets with light variants; `Font.ryft`
  (Satoshi with SF Pro Rounded fallback, Dynamic Type); vector `RyftMark`; wordmark header.
- **App icon**: light, dark and tinted 1024 px PNGs rendered from `RyftMark` (`make icon`).
- **Components**: RyftMark, RyftHeader, ScoreRing, MetricTile, Card, SegmentedPicker,
  StageBar, Hypnogram, InsightCard, TrendChart, InlineMessage (with request-ID Details),
  UpdatedLabel, SetupCard. Each has a `#Preview` in dark and light.
- **Screens**: Today, Sleep (Day with stage bar and hypnogram, Week/Month), Strain (ring,
  steps and active-kcal tiles, zones, activities, WorkoutDetail), Insights (cards, charts for
  all nine trend metrics), Profile, all with previews.
- **Accounts (Supabase Auth)**, in the WHOOP style:
  - **Welcome**: mark, wordmark, tagline, three value lines in the board's style,
    *Continue with Apple*, *Create account*, *Log in*.
  - **Create account**: name, email, password ≥ 10 with show/hide, consent line. Then
    *Check your inbox* (Open Mail, Resend) when the project requires confirmation.
  - **Log in**, **Forgot password**, **Set new password**. Errors are calm and never reveal
    whether an email has an account.
  - **Continue with Apple**: native `ASAuthorization` with a SHA-256 nonce. The name from
    the first authorisation is saved as `full_name` (via `update(user:)`, then a session
    refresh, because `signInWithIdToken` takes no metadata).
  - **Deep links**: `ryft://auth/callback` (PKCE). Reset links open *Set new password*.
  - **Session**: SDK-managed in the Keychain (readable after first unlock, so background
    sync works) and restored synchronously at launch.
  - **First sign-in**: `GET /v1/me`, then `PATCH /v1/me {"tz": …}`.
  - **Profile → Account**: name → email → "Apple ID", provider badge, Change password (email
    accounts), Log out, and Delete account (`DELETE /v1/me`, then log out). The
    confirmation names what is deleted.
  - **Log out and deletion** clear the session, `ResponseCache`, HealthKit anchors and
    per-user defaults. A different account on the phone also starts from scratch.
- **Configuration**: `Config/Production.xcconfig` (committed) carries `RYFT_API_URL`
  (`https://api.ryftlab.de`), `RYFT_SUPABASE_URL` and `RYFT_SUPABASE_PUBLISHABLE_KEY`,
  exposed via Info.plist. Per-user server fields are gone. A missing value shows an in-app
  message.
  - Debug-only **Profile → Developer**: API/ingest URL overrides, API key mode for
    `AUTH_MODE=apikey` compose, Show request IDs, Test connection.
- **Status handling** per `API.md`:
  - `401` → refresh once, retry once, then log out.
  - `503` → never log out; wait `Retry-After` with "RYFT is catching up, retrying in N s".
  - `429` → wait, retry once.
  - `413` → halve the HealthKit page size for the rest of the sync.
  - Request IDs are kept: inline *Details*, and the Developer log.
- **Contract cleanup**: models mirror `API.md`.
  - Typed fields: `baseline_days`, the baselines, `steps`/`active_kcal`, `DayStrain`,
    `SleepDetail.segments`, `SleepRange` with absent nights, `User.email`/`provider`,
    `APIErrorBody.request_id`, `AccountDeleted`.
  - Removed: `details`/`JSONValue`, the "endpoint missing" shims (`Derived.swift`) and the
    0–1 → % branch in `SleepMath` (the 1 % → 100 % bug).
  - Trends gain `sleep_min`, `steps` and `active_kcal`. `sleep` is now read as performance
    (%), as the API defines it.
  - `calibrating` copy covers both D4 cases: building the baseline ("N nights to go", a
    plural variation), and baseline complete with no readiness yet.
- **Tests**: 93 Swift Testing tests in 7 suites, all passing on the iPhone 18 Pro
  simulator (iOS 27.1). They cover:
  - fixtures regenerated from the `API.md` examples
  - nonce and hash
  - `AuthService` transitions with `MockAuthClient`: sign-up with and without a session,
    log in, wrong password, the reset flow, deep links, revoked session, account switch,
    deletion
  - `APIClient` 200/401/503/429/413 handling against a stub `URLProtocol`
  - sleep maths and copy
- **Build**: zero warnings in app and test code (simulator, Debug).
- **Localisation**: German (`de`) added to the project. Welcome/Auth, Today and Sleep
  strings are being translated in `Localizable.xcstrings`; the rest follows in M5.

## Blocked on Apple / Supabase configuration (can't be done from here)

- **Paid Apple Developer team.** `DEVELOPMENT_TEAM = M77SKHKG63` is a free Personal Team,
  and those can't provision Sign in with Apple. Every **device** build fails at signing
  until the project uses a paid team. Simulator builds and tests are unaffected. Then:
  - an App ID with Sign in with Apple and HealthKit
  - a Services ID, the Team ID, a Key ID and the `.p8` for Supabase's Apple provider
- **Supabase project settings.**
  - Add `ryft://auth/callback` to Authentication → URL Configuration → Redirect URLs.
  - Email provider on, minimum password length ≤ 10, Confirm email as wanted.
  - Apple provider with the bundle ID `dev.timkrebs.ryft`.
- **Release configuration → `Config/Production.xcconfig`.** Set it in Xcode (Project → Info
  → Configurations); per `CLAUDE.md` the project file isn't edited by hand. Until then,
  Release uses the git-ignored `Config/Release.xcconfig`, which includes it.
- **Legal pages.** The consent line links `https://ryftlab.de/terms` and
  `https://ryftlab.de/privacy`. Both must exist before release.

## Open

- **The demo's journal and Train library leak into the account's cache** (P1b Q3, a follow-up;
  `docs/work/2026-11-18-ios17-demo-exit/design.md` §3.3 and §12). `JournalStore` and `TrainLibrary` write the demo
  platform's `journal.*` and `train.*` documents, exercises and plans into the account's store. After the demo the
  account sees them until its own read replaces them (offline, indefinitely); exercise and plan rows only the demo has
  stay until a wipe. Nothing is uploaded. The partial fix (remove those documents at the exit) wasn't safe as one small
  commit: a document doesn't record who wrote it, so it would also take the account's own offline copies; the demo's
  loads in flight at the exit aren't guarded and can write them back; the in-memory copies need resets in two more
  types; and the rows still can't be told apart. The fix is D3: the demo's Train and journal in the demo's store.
- **Not verified on a device.** None of the §5 run has been done:
  - fresh install → Welcome → create account → inbox → confirm → HealthKit prompt → first
    90-day sync → Today
  - log out, log in with Apple, delete account, confirm the `401` afterwards
  This is blocked by the signing issue above. Everything
  was verified with unit tests, previews and the simulator in demo mode only. No device
  screenshots yet.
- **`make check-swift` in `../plattform`** should be run against the new models. It
  compiles the API.md Swift mirror and decodes a live stack.
- **Apple token revocation on account deletion**: the app now sends the authorization code;
  revocation itself happens on the platform (`DELETE /v1/me`).
- **Package pin**: `swift-clocks` must stay at 1.1.0 (see README). `Ryft.xcodeproj` is
  git-ignored, so the pin and the project settings aren't versioned. Consider tracking the
  project now that it's the source of truth.
- German for the remaining screens (Strain, Insights, Profile) in M5.
- Insight dismissal is stored per device (UserDefaults), not synced to the platform.

## Known issues

- **A refused workout still reads "Will sync"** (ADR 0022): it's kept, with its request ID in Console, but Train
  shows "Couldn't sync" with Retry and Details only with O2's UI (wave 4 of `docs/work/2026-11-19-offline-first/`).
  A workout whose upload has failed after three holds also reads "Will sync" until O2's UI.
- **A custom exercise name over 80 characters** turns the add-exercise sheet's Save grey, with no hint why (nothing
  is saved or queued). The hint comes with O2's UI.
- iOS 17 only: after "try the demo, then sign in", the account's first new rows aren't saved until a relaunch (only
  the newest SwiftData container of a schema takes inserts on iOS 17.0; T0.6). Measured fine on 18.0, 26.0 and 27.2;
  17.1–17.6 unmeasured. A consent withdrawal still holds (kept outside SwiftData). On 17.0 an account's workout
  continued during the demo also ends the app at its next set (a new object can't join one from before the newer
  container; measured 2026-11-18). Not fixed by P1b: it goes with the minimum iOS 18.6 (its own PR).
- **Demo workouts logged before the P1b build aren't discarded when someone is signed in.** The list that names the
  demo's workouts starts with that build. Its first launch with protected data seeds it only with nobody signed in
  (every stored session is then the demo's, and with Demo data off that launch discards them); signed in, the account's
  sessions are there too and can't be told apart, so older demo workouts stay with the account (design §6.9).
- **iOS 18 and 26: reading a relationship of a deleted, saved Train row can trap.** The probe
  (`TrainStoreWipeTests/aRowStillHeldStaysUsableAndNothingComesBack`) traps on 18.0 ("Context is missing"), 18.6 and
  26.0 ("Never access a full future backing data"), so its relationship reads run only on 27. The workout's screen,
  hosted through the wipe with a rest running, trapped only on 18.0, which is no longer supported. Since #107 the wipe
  and the demo's exit release the open workout in their own turn and its screen draws none of the rows; on 18.6 that is
  a precaution, measured only as `isReleased` (`anOpenWorkoutDrawsNoDeletedRow`,
  `anOpenDemoWorkoutDrawsNoDeletedRowAtTheExit`, 2026-11-19). A new screen or sheet that holds Train rows releases them
  the same way (ADR 0020, decision 7).
- Satoshi isn't committed because of its licence (see README). Fresh clones render in SF
  Pro Rounded until `scripts/fetch-fonts.sh` runs.
- Welcome and the auth screens are always dark (Graphite, as on the board), also in light
  mode.
- The ring and strain numbers inside rings use fixed sizes so they fit the ring geometry.
- On iOS 26+ the tab bar uses the system Liquid Glass style; the opaque Graphite bar applies
  on iOS 18 only.
- "Open Health permissions" opens the Health app; iOS has no deep link to the per-app read
  permissions.
