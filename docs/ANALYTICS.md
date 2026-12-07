# Product analytics

How RYFT counts how the app is used, what it never counts, and how a feature adds an event. The original design is
`docs/work/2026-11-20-analytics/design.md` (phase 1: the seam, gate and opt-in). Phase 2, the SDK adapter, is #137 and
ADR 0026. The allow-list is in `docs/work/2026-11-27-analytics-allowlist/plan.md`.

## The rules

1. **Opt-in, per account on this install.** Only a yes from the signed-in account allows analytics to start. The
   answer lives in local defaults under that account's ID. It survives sign-out and session expiry and is removed
   after RYFT confirms account deletion. On upgrade, auth moves a valid older install-wide answer to the restored
   account when it matches the owner recorded before sign-in and no wipe is owed. An existing account answer takes
   precedence. Auth removes the older key after that one decision, including on a signed-out launch. Opting out
   stops sending at once and deletes the queue.
2. **An anonymous per-install ID, nothing else.** It's random, it's deleted on opt-out and on sign-out, and it isn't
   derived from the account. No `identify`, `alias`, `group` or `register`, no hashed user id as `distinct_id`, and no
   server-side events.
3. **Interactions only.** No property says anything about health. No sleep duration, quality, N2R, recovery or strain
   bucket, and nothing read from HealthKit or derived from it (App Review 5.1.3). No food names, query strings,
   nutrient or calorie values, weights, and no email or name. Counts and durations are bucketed.
4. **Only PostHog's EU cloud**, `https://eu.i.posthog.com` (`AnalyticsDestination.allowedHost`). Another host needs a
   new build and new copy.
5. **No sending from the simulator, previews, tests, demo mode, or Debug builds** without `-RyftAnalytics`.

## How it's enforced

| layer | what it does | pinned by |
|---|---|---|
| `AnalyticsEvent` | Every event is a case with typed parameters: closed `AnalyticsToken` enums, bucket enums with total initialisers, and `Bool`. No case takes a `String`, `Int`, `Double` or `Date`, so feature code can't pass free text. | `AnalyticsEventTests.payloadsAreTokensOnly` |
| `AnalyticsCatalog` | The allow-list: every event name, its keys and each key's allowed values, in one table. It also lists the SDK's lifecycle events and `$` keys that the sink's `beforeSend` keeps. | `AnalyticsAllowListTests`: catalogue == `everyCase`, in both directions |
| `Analytics.deliver` | Before the gate, `AnalyticsCatalog.check` refuses an unknown event, an unknown, missing or deny-listed key, a value not on its key's list, and any unsafe value (email-like, longer than 40, not `^[a-z0-9_+]{1,40}$`). A refusal never reaches the sink. In Debug it asserts; the message names the event and key, never the value. | `AnalyticsAllowListTests` (the deny-list) |
| the gate | Sends only while `analytics.enabled` is on, the config has a valid destination, the signed-in account opted in, demo mode is off and no consent withdrawal holds analytics. | `AnalyticsGateTests`, `AnalyticsAskTests` |
| `AnalyticsSDKSettings.required` | The SDK settings the design allows (below). The adapter's `configuration(for:)` asserts it produces exactly this, and `start` starts nothing if it doesn't (Release fails closed). | `AnalyticsSDKSettingsTests`, `PostHogConfigurationTests` |
| `PostHogSink` `beforeSend` (#137) | Drops any event or key the catalogue doesn't list, including whatever a later SDK adds. It runs `AnalyticsCatalog.check` again on our events' own keys (key, value and event together), keeps `sdkPropertyKeys` besides them, keeps only `sdkPropertyKeys` on `sdkEventNames`, and drops the whole event on any `isDeniedKey` key. | `PostHogConfigurationTests` |
| `PostHogFence` (#137) | The SDK's network gets only `POST https://eu.i.posthog.com/batch`, and only while started. | #137's `PostHogSinkTests` |

### SDK settings (posthog-ios 3.98.2, #137)

| setting | value | why |
|---|---|---|
| `sessionReplay` | off | no screen recording |
| `captureScreenViews` | off | screens are our own `screen_viewed` tokens |
| `captureElementInteractions`, `captureSwiftUIElementInteractions` (autocapture) | off | autocapture would read view labels and text |
| `rageClickConfig.enabled` | off | another autocapture |
| `surveys`, `preloadFeatureFlags`, `sendFeatureFlagEvent` | off | flags come from `GET /v1/config`; `/flags` carries `$device_id` |
| `setDefaultPersonProperties` | off | no person properties |
| `capturePushNotificationSubscriptions`, `capturePushNotificationOpened` | off | would send the APNs token |
| `errorTrackingConfig.autoCapture` | off | crash reports aren't in the policy |
| `enableSwizzling`, `debug` | off | |
| `personProfiles` | `.never` (and we never identify) | no person profile is ever created, even after a stray `identify`. `PostHogSink.configuration(for:)` sets it and asserts `AnalyticsSDKSettings(config) == .required` |
| `disableGeoIp` | on | no location from the IP |
| `captureApplicationLifecycleEvents` | on | `Application Installed / Opened / Backgrounded`: the only SDK events kept |

## The events

Every value is one of the listed tokens. Bools are sent as `true` / `false`.

| event | properties | fires when |
|---|---|---|
| `onboarding_step` | `step`: invite, consent, about_you, wear, health, notifications, tracker_setup, done | An onboarding step shows (after the yes). Repeat presentations during the first run count only for `invite` and `consent`. |
| `onboarding_step_result` | `step`: invite, consent, about_you, wear, health, notifications, tracker_setup · `result`: continued, skipped, allowed, not_allowed | a first-run step is answered or deferred. Only notifications use allowed and not_allowed, from iOS status. Apple Health records continued or skipped. The event stays out of the sink until a policy version names it. |
| `health_access_requested` | none | the Apple Health permission sheet is asked for (not what was granted) |
| `first_sync_completed` | none | the first sync of the install finishes (no counts) |
| `screen_viewed` | `screen`: the tabs (including `nutrition`), `quick_log`, `profile_sheet`, and 14 other screens (`AnalyticsScreen`) | a screen or sheet appears |
| `quick_log_action` | `action`: log_meal, scan_barcode, start_workout, add_activity, journal, add_sleep | a row is chosen in the header's Quick log sheet (`add_sleep` also when it opens the morning check-in) |
| `feature_used` | `feature`: train_session_started, activity_added, sleep_added, journal_saved, session_rpe_saved, sleep_schedule_saved, train_import_finished, data_exported, problem_reported, notifications_allowed, full_resync | the action succeeded (only a session's start: start plus finish would give a workout's duration) |
| `recovery_checkin` | `action`: opened, saved, skipped | tracked when the morning check-in opens, a save succeeds or is queued, or you tap Skip, but **never sent**: no privacy version names it (see the gate below) |
| `plus` | `action`: offer_viewed, purchase_started, pending, cancelled, activated, activation_failed, restore_started, restore_finished · `failure`: none (every other action), and on activation_failed could_not_activate, not_confirmed, other_account, unlinked, unavailable, unverified, store_unavailable | Plus offer, purchase, activation and restore transitions. No price, product ID, transaction ID or request ID. The event stays on-device until a privacy version names it. |
| `error_shown` | `status`: a status bucket · `code`: the platform's error code token, including plus_required, plus_other_account, plus_unlinked, plus_purchase_not_found, consent_changed, ai_consent_required, recognition_quota, image_unsupported and recognition_not_open | an error card or inline failure shows (never its message or request id) |
| `nutrition_search_completed` | `lookup`: name, barcode · `query_length`: 1_2, 3_5, 6_10, 11_20, 21+ · `results_count`: 0, 1, 2_5, 6_10, 11_20, 21+ · `has_results` · `latency_ms`: lt_250, 250_499, 500_999, 1000_1999, 2000_4999, 5000+ | a food search or barcode lookup returns its first page: once per search, not again when the page reappears, not for a failure or "Load more". Pages and barcode results hold at most 20, so `11_20` includes a full page |
| `nutrition_food_opened` | `rank_position`: 1 … 10, 10+ · `is_canonical_staple` (the catalogue's generic food, not branded or private) · `has_default_portion` · `has_last_used_portion` | a search result opens the food's detail |
| `nutrition_food_logged` | `entry_point`: quick_add_button, detail_sheet, barcode, suggestion, private_food · `unit_mode`: curated_portion, last_used_portion, grams, ml · `is_fractional` (e.g. ½ or 1½ portions) | the meal is saved: one event per **distinct** combination among the foods added in that editor, so three quick-added gram foods send one event. The number of foods in a meal is never sent (a per-food event with timestamps would add up to a meal log) |
| `nutrition_diary_reopened` | `has_preserved_portion_label` | a saved meal is opened again |
| `sync_triggered` | `trigger_source`: homescreen_top_right, homescreen_pull_to_refresh, profile_button, auto_foreground (the quiet sync at a foreground more than 5 minutes after the last, and the sync a released gate resumes). `homescreen_pull_to_refresh` is a pull on any tab, and Today's Try again · `previous_state`: up_to_date, stale, error (the sync button's state at the trigger) | a sync starts through `HomeSyncModel`: Today's sync button, pull to refresh, Profile → Sync now, a foreground. A trigger that joins a running sync sends nothing |
| `sync_completed` | `trigger_source`: as above · `status`: success, failed, skipped (nothing started: offline or no data source), deferred (Apple Health locked), partial (uploaded, but the scores were still pending when the 3-minute wait ended) · `duration_ms`: lt_1000, 1000_4999, 5000_14999, 15000_59999, 60000+ · `connected_providers_count`: 0, 1, 2+ (direct connections listed by `GET /v1/me/sync` → `sources`, never which) | the sync run, its wait for scores included, ends. `duration_ms` is privacy 2026-11-28 §7's "how long the app showed the sync as running": from the trigger to the end of the run, while the sync button spins (its scoring wait included, since #151). This replaces the 2026-11-27 review's C3 reading (the pull spinner's phase only) |
| `Application Installed`, `Application Opened`, `Application Backgrounded` | the SDK's app version and build, OS name and version, device type, library version, session id | the SDK, only while started |

`onboarding_step_result` has an empty list in `namingPolicyVersions`. Published §7 (2026-11-28 and 2026-12-01)
covers which step shows. The answers and the notification permission result require a policy version that names them.
It is tracked during the first run only (not for a gate shown again later as a sheet). A notification grant during the
first run is tracked as `onboarding_step_result` (held back by the gate) **and** as `feature_used.notifications_allowed`
(sent, as for grants from Today or Profile; the published §7 names it). Note for the next §7 revision: with
`onboarding_step` = `notifications` sent, a missing `notifications_allowed` afterwards hints at a first-run decline.

**The privacy-version gate (platform D322).** `quick_log_action`, `sync_triggered` and `sync_completed` are new in
privacy 2026-11-28 §7. They go only while the account's current consent (`GET /v1/me` → `consent.policy_version`)
and the policy in force (`GET /v1/config` → `privacy_policy_version`) are both in
`AnalyticsCatalog.namingPolicyVersions`, an exact list like the server's. This is in addition to the flag, the config
and the opt-in. An older consent, an older text in force (a server rollback) or either version unknown drops them before
the sink, and the rest keeps flowing. A withdrawal of consent on this phone closes the gate for every event. An
unanswered withdrawal holds analytics for that account across sign-out, expiry and relaunch. A stored
`GET /v1/me` asked for at or after the hold can settle it after the withdrawal request ends. If the clock moved back
past the hold, any stored answer can settle it. A response without consent to the latest policy records a
withdrawal before ending the unresolved hold. A confirmed withdrawal also records it. A definite refusal in the
same session restores any earlier hold. A new agreement clears the hold, and confirmed account deletion removes it.
A later policy that still names the events adds its version to the list in its app PR. A new event that a policy
has not named yet goes into `policyNamedEvents`.
`recovery_checkin` (#153) is gated the same way, with an empty list: the published §7 of 2026-11-28 and of 2026-12-01
lists onboarding, screens, the first sync, features, errors, food search, Quick log, the per-sync events and the
lifecycle events, not the check-in (the proposed text below, which does, wasn't published that way). It stays listed,
since an event missing from the list passes; the version that names it adds itself in its app PR.

**Nothing queued outlives its rules.** posthog-ios 3.98.2 runs `beforeSend` only at capture and uploads a stored batch
as it is, so the app drops the SDK's queue instead: at the first start of every build (`PostHogSink.queueBuildKey`,
before the fence opens; a queue that can't be deleted starts nothing), when the gate closes (opt-out, sign-out from its
start, demo data, the flag, a withdrawal of consent answered or not), and when the standing stops naming an event that
was covered since the queue was last dropped (`Analytics.queueCovers`, kept across launches). A batch already on the
wire can't be recalled.

Checked against rule 3 on 2026-11-27: no existing event carries a health value, a name or free text. `sleep_added` and
`health_access_requested` record that something was done, not what. Recovery events record interactions without answers, sleep times, scores or ratings.

## Adding an event

1. **Is it an interaction?** If any property could tell a reader something about the person's body, sleep, food or
   identity, it doesn't go in. Ask in the PR.
2. Add a case to `AnalyticsEvent` with typed parameters: a new `AnalyticsToken` enum, a bucket enum with a total `init`
   (pin every boundary in `AnalyticsBucketTests`), or a `Bool`. Never a `String` or a number.
3. Add `name`, `properties` and the new combinations to `everyCase`.
4. Add the event and its keys and values to `AnalyticsCatalog.events`. The tests fail until the catalogue and
   `everyCase` agree, and until no key is on the deny-list.
5. Track it with `env.analytics.track(.yourEvent(…))` where the action succeeds.
6. Add a row to the table above, and the same line in plain words to the privacy policy's event list (below).
7. Run `AnalyticsEventTests`, `AnalyticsAllowListTests` and `AnalyticsBucketTests`. The privacy reviewer looks at
   every new event.

## For the privacy policy (legal PR #252)

Proposed addition to the event list for a future §7 revision:

> - whether you continued or skipped each onboarding step, and whether iOS allowed notifications when asked.

Proposed text for the policy's "Usage analytics" section, matching what the app does. It's English, as is the rest of
the policy.

> **Usage analytics (only if you say yes).** If you agree, RYFT sends pseudonymous usage events to PostHog, a product
> analytics service run by PostHog Inc., which processes them on our behalf under a data processing agreement. The
> controller is the one named in [section "Who is responsible"]. We use these events to see which parts of the app
> people use and where they get stuck, so we can improve RYFT. We don't use them for advertising, and we don't link
> them to your account.
>
> **Your consent.** Nothing is sent or stored for analytics until you agree. The legal basis is your consent
> (Art. 6(1)(a) GDPR; for storing and reading the ID on your phone, § 25(1) TDDDG). You can withdraw it at any time in
> Profile → Privacy and data → Share usage analytics. Sending stops at once, and events not yet sent are deleted from your
> phone. Withdrawing doesn't affect the lawfulness of what was sent before.
>
> **What is sent.** A random ID that RYFT creates for this installation. It isn't your account, email, name or Apple
> ID. It's deleted when you turn analytics off or sign out, and you get a new one if you turn analytics on again.
> With it, these events:
> - which onboarding step you're on, which screen you opened, and that you asked to connect Apple Health (not what you
>   allowed);
> - that the first sync finished;
> - which features you used, for example that you saved a journal entry or started a training session;
> - which action you chose in Quick log, such as opening the meal editor or the manual sleep form;
> - for the morning check-in: that you opened, saved or skipped it, never your answers; and that you rated how hard a workout was, never the rating;
> - that an error was shown, by its type and error code (for example "offline", "500" or "consent_required");
> - for food logging: whether a search found anything, a range for how many characters it had, how many results it had
>   and how long the results took; how high up the list the food you opened was, whether it's a generic or a branded
>   food, and whether it had a default or last-used portion; when you save a meal, how you added its foods (quick add,
>   the food's page, a barcode, a suggestion or a private food), whether in portions (catalogue or last-used), grams or
>   millilitres, and whether a portion count was fractional, but not how many foods; and that you reopened a saved meal;
> - for each sync, started with Today's sync button, a pull to refresh, Profile → Devices and sync → Sync now, or
>   when you open the app: which of these started it, whether the app showed up to date, out of date or an error just
>   before, whether it worked, a range for how long it took, and how many services you connected directly (none, one,
>   or two or more; never which);
> - when the app was installed, opened or closed, with the app version and build, iOS version, device type, the
>   analytics library's version and a session ID.
>
> **What is never sent.** Your health data, or anything read from Apple Health or calculated from it (sleep, heart
> rate, HRV, recovery, strain, weight, scores). What you type or search for, food names, amounts, calories or
> nutrients. Your name, email or account ID. No screen recordings, and nothing about your taps beyond the events listed
> here. We don't share the events with anyone besides PostHog and its sub-processors.
>
> **Where.** The events are stored on PostHog's servers in the EU (eu.i.posthog.com). PostHog Inc. is a US company.
> Where it accesses the data from the US, this is covered by [**the EU-US Data Privacy Framework / Standard Contractual
> Clauses in the DPA — whichever applies**]. When the app connects, PostHog receives your IP address. We have set
> PostHog to discard it and not to derive a location from it.
>
> **Retention.** Until they are sent, up to 200 events wait on your phone. PostHog keeps the events for [**retention
> period, from the PostHog project settings**] and then deletes them.
>
> **Your rights.** You have the rights to access, erasure, restriction and objection, as set out in [section "Your
> rights"]. Because the ID is random, isn't linked to your account and isn't shown in the app, we cannot tell which events are yours (Art. 11 GDPR).

Facts the policy states that the code doesn't settle (for the user, with #252):
- The retention period set in the PostHog project.
- That the data processing agreement with PostHog is signed, and whether the transfer basis is the DPF or SCCs.
- That "Discard client IP data" is on in the PostHog project. The app disables GeoIP, but the server still sees the
  connection's IP. If that setting is off, drop the sentence "We have set PostHog to discard it…" and say PostHog
  stores the IP address.
- Whether legal wants the consent to cite Art. 9(2)(a) GDPR as well: the food events say how and when a meal was
  logged, never what was in it.
