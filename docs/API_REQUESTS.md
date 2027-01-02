# API requests from the app

What the iOS app needs that `../plattform/docs/API.md` does not (yet) provide.
The platform agent owns the contract; the app never invents fields silently.

## Shared activities with friends · G0 through G4 (open, 2027-01-01)

See the [platform work order](work/2027-01-01-activity-friends/Plattformauftrag.md) for the approved behaviour and acceptance cases.
[Platform main](https://github.com/timkrebs/ryft-platform/blob/bfbb209c/docs/API.md)
and [P1](https://github.com/timkrebs/ryft-platform/pull/526) lack the group contract.
Keep personal activity writes closed. Define a separate gated contract with Swift mirrors and fixtures for
friendship, addressed invitations, host-approved link requests, confirmed membership, private live status,
host closure, offline reconciliation, participant-only cards, friendship credits, erasure and export.
Specify the invitation domain and path before any router or entitlement change. A successful account-bound
response is required to join. The Debug demo does not perform requests or grant access.

## Companion rituals and album · all six (open, 2027-01-01)

The opt-in Debug pilot keeps local memories, favorites and preferences. It does
not upload visits or backfill existing account history. Before a public rollout,
please extend the journey request below with examples and acceptance cases for

- One album across the six companions. Each entry keeps its original companion,
  moment, local date, choice and earned level. Favorites survive a companion switch.
- One named discovery and one constellation per companion. A deleted photo stays
  deleted even when that scene is revisited. A preference reset affects just the
  chosen companion and leaves album entries and earned progress intact.
- A closed day across time zones, replay after lost acknowledgements and concurrent
  edits from two devices. A ritual alone cannot create a workout or water intake.
- The opt-in gate, export and erasure for this history. Do not silently adopt
  internal test entries as account history.

## Companion journey · first week and Pli at the lake (open, 2026-12-30)

These decisions replace conflicting W1–W3, C1–C3 and focus-v1 examples below.
Checked [platform main](https://github.com/timkrebs/ryft-platform/blob/2d7e786c9eb7822e72e421b5e521e7f372aa7c68/docs/API.md).
[Preference draft #480](https://github.com/timkrebs/ryft-platform/pull/480)
alone cannot enable this flow. Please provide examples in API.md before iOS
adds transport models. The app simulation never supplies live account data.

1. Distinguish anonymous discovery permission from the authenticated pilot.
   Prove new-account creation and consent before consuming a transient choice
   once. Existing selection wins. Specify conflict, deletion, withdrawal, export,
   configuration outage and independent permissions for goals, companion,
   progression and private visits. Weeks work without a watch or a character.
2. Return activation date, fixed IANA zone, Monday boundaries, allowed local
   dates, current and previous weeks, pending next plan and revision. First
   activation starts immediately, later edits start next Monday. Confirm a
   shortened first target, late edits through the following Sunday, pause and
   resume semantics. A review does not change a pending plan or grant XP.
3. Accept idempotent confirmations and corrections with original week and day,
   stable operation identity and explicit replay/conflict/closed outcomes.
   A manual confirmation is independent of workout upload. Reconcile imports
   by logical activity after source resolution. Match at most one task per day
   maximizing fulfilled tasks, with deterministic ties. Flexible rest counts
   once alongside activity, specific rest only as requested. Never infer rest
   or a named walk from a gap or steps. Preserve other evidence after undo.
4. Keep current credit and the highest paid share separate per account/week.
   Pay only positive differences up to 75 XP per week and 3,000 overall,
   retaining exact fractions. Corrections never revoke awards. Text earns,
   explicit off suspends without backpay, switching preserves account progress.
   Confirm event-time eligibility, the 30 thresholds, exact bounds, earned
   backgrounds and once-only coalesced ascent delivery across devices.
5. For Pli at the lake, bind the character, place, version and choice to
   the visit. Replay once, keep the last acknowledged choice per character,
   support individual deletion and habit reset without sync resurrection.
   No XP, no health payload, no automated notifications.

Acceptance vectors in [Abnahme.csv](work/2026-12-27-weekly-focus/Abnahme.csv).
Return an example for a Sunday action acknowledged on Monday after a lost
response, followed by a duplicate import and correction on another device.

## Diary and water write availability (open, 2026-12-29)

Please document how the app can distinguish read access, a missing grant and a
policy that omits a purpose, separately for the food diary and hydration. Include
account switch, withdrawal, cached config, and an example where only one purpose
is supported. Reads, erasure and export retain their own rules. A rollout flag
alone cannot authorize a write. See the [pilot handoff](work/2026-12-29-platform-pilot-handoff/README.md).

The app vetoes both writes for the known 2026-12-17 policy or grant. Other
versions retain existing checks and server enforcement. Replace this temporary
veto with the documented account-specific decision and fixture tests once
published. Recheck before enabling either purpose independently.

## Activity summaries (open, 2026-12-28)

For the [recording review](work/2026-12-28-activity-recording/README.md), please
prioritize a summary-only first release of [Activities and My Day](#activities-and-my-day-open-2026-10-22).
The live client still reports `publishesActivities == false`. No new route,
sport token or scoring rule is assumed here.

- Document availability and consent, supported sports and variants, validation,
  retry, edit and delete semantics, day reads and scoring for a manual entry,
  a timer and a GPS summary. Include a timer with a paused interval and a
  distance transcribed from a treadmill after finishing. Keep measured,
  user-entered and absent values distinguishable. Can earlier local-only rows
  be uploaded, and under what consent and user action?
- Give examples of a later HealthKit match in both arrival orders, an ambiguous
  overlap, and deletion of one source. Which identity survives in history and
  how do notes and effort follow it? How is double counting prevented for
  duration, calories and load? The workout and strength-session matching rules
  differ today. Neither specifies the treatment of a new activity.
- Confirm what a user sees before scoring, after scoring without heart rate,
  and when only perceived effort is available. Include an example with no
  score. Route storage, raw sensor uploads and splits can be decided separately.

## Today choices and the evening ritual (2026-12-30)

Today displays existing, matching recovery and strain values with an optional personal range.
The user's intention, the last ritual choice and the opt-in to expand the card stay on this iPhone.
The existing Sleep Planner supplies the bedtime. No new endpoint is needed for those interactions.

Before adding automatic daily coaching, please confirm the eligible population and document
how to distinguish an approved suggestion from a paused or unavailable one, including
scoring changes and source dates. See the proposal in app PR #278. The app does not infer a
coaching decision from the target, send the intention as coach feedback or treat it as a workout.
Cross-device preferences would separately need an approved purpose, deletion and conflict handling.
The [companion profile request](#optional-direction-companions-open-2026-12-23) remains separate.

## Today timeline (open, 2026-12-26)

Today reuses recorded activities, workouts and sessions. To distinguish an
unplanned day from a rest day and show planned vs. completed workouts, we
need dated plan occurrences, their completion links and the weekly target.
Please confirm the authoritative read and timezone. Also confirm the account
source for companion choice, progression and opt-out before enabling live XP.
The decorative Pli illustration exposes no sample level or simulated rewards.

## First review and weekly focus (open, 2026-12-25)

Reviewed through D464. Existing dated trends and visible workouts cover the
first review. The guided questions run locally without a chat request.

Please confirm a separate, account-bound weekly task contract for winding down,
reserving workout times and taking a lunch walk. We need to read the current
selection, create or replace it idempotently, resolve concurrent edits and
identify a confirmed save. Define the seven local calendar days, time zone,
expiry, change and rollover rules, explicit completion and undo, offline retries,
withdrawal, deletion and access requirements. Confirm whether completed events
carry across a change. Steps cannot prove the user took a particular walk.
The app sends no task writes, calendar events, health goals or chat transcripts.
The full commit, failure and edit flow uses isolated previews until approved.

The first review cache is local to the signed-in store. If the original review
must survive a local wipe or move to another device, the platform needs to
identify that import, its end date, time zone and coverage for the same owner.
See also the optional companion profile request for a verified current form.

### Weekly task and collection follow-up (open, 2026-12-26)

Checked [platform main at 5dd4388d](https://github.com/timkrebs/ryft-platform/blob/5dd4388d511b490569acd19feff0844af12194c4/docs/API.md#L10906)
through D468 step 3b and D469. The first review can reuse
[90-day trends](https://github.com/timkrebs/ryft-platform/blob/5dd4388d511b490569acd19feff0844af12194c4/docs/API.md#L4928)
and [visible workouts](https://github.com/timkrebs/ryft-platform/blob/5dd4388d511b490569acd19feff0844af12194c4/docs/API.md#L4832).
Profile `focus_metrics` is read-only. The task requires neither dated plan
occurrences nor a companion. [PR #480](https://github.com/timkrebs/ryft-platform/pull/480)
at `7ca3a092` remains open. Its disabled C1 pilot covers preference, mode,
motion and revision only. Please confirm independent access decisions for manual
tasks without a tracker, preferences, progression and collection. Missing approval
keeps the respective live feature off.

- **W1–W2.** Confirm a fixed IANA zone for each Monday–Sunday week, earliest
  editable date, partial weeks and permitted actions per day. Distinguish day
  pause from week pause. Keep entries on resizing or resuming, archive them
  on task replacement. Count confirmed days even above target. Require atomic
  revision checks and replay of the original result across retries, including
  a way to reconcile a lost response without retargeting another week.
- **W3.** Return the current week, previous review if eligible and any confirmed
  future week separately. Freeze a voluntary close even at zero entries. Persist
  an unfinished follow-up choice across interruption. Protect any existing next
  plan and never fabricate missed weeks. Confirm Sunday and delayed close rules.
- **C2.** The proposed focus-v1 rules supersede the generic goal-slot key below.
  Deduplicate by account and local focus date or account and reviewed week,
  independent of task, character, rule version, device and retry. Confirm accepted
  order, limits and actual credited delta, including partial credit at the cap.
  A pending award must not invalidate a successful task. Supply both level bounds,
  a maximum state and weekly credit breakdown. Clarify text participation,
  opt-out intervals and corrections. No client awards or retrospective grants.
- **C3.** Supply account rights for the 25 logical card IDs, selected ID or
  default and revision. Confirm idempotent selection and reset, preserving
  selection across character changes and unlocks. Reject locked, unknown and
  form IDs. Revert to default if correction removes an active right.

Please publish fixture JSON, grant and conflict errors, withdrawal, export and
deletion semantics, including lost replies, concurrent devices and delayed
awards. The design fixtures are proposals pending approval.

## First Apple Health import (open, 2026-12-25)

The app uses local confirmed stream days and existing sent counters. If product
needs exact server totals for this window, clarify whether the platform can return
deduplicated workout and heart-rate counts for the same 90 local dates, including
the time zone, sleep wake-date attribution and handling of deletions. A longer
aggregate cannot identify individual days. Unconfirmed dates remain open during
import. Resuming the illustration after relaunch depends on the optional companion
profile request below. The app does not infer a level from health records.

## Garmin coverage and scoring provenance (remaining gaps, 2026-12-27)

On 2026-12-28, platform main (96dd43b3, #498) added disabled optional
sleep series. A processed sleep delivery cannot verify oxygen or breathing.
Please confirm a per-wake-day read for presence, origin and actual use of
each signal, including after correction or recompute. UserSource.kinds is
source-level only. API.md describes samples_7d but the current UserSource
implementation omits it. Please reconcile this before promising counts.
Confirm the completion signal for a requested recompute range. A queued
request and timestamps for today cannot prove all older days are finished.

D468 step 3b exposes receipt and processing in GET /v1/me/connections.
Please reconcile API.md's scoring wording with store/deliveries.go. The retained
processed inbox rows behind applied and last_applied_at do not establish which
measurements contributed to a score. Clarify the contract separately for
stored Garmin RMSSD and evidence of its use in a specific score.
The app reads the latest state per advertised kind and the last use across
the connection. Neither timestamp identifies a particular night or proves
which source won that night's score. The sync header still follows /me/sync.

- The head architect confirmed the earlier parse failures were replayed on
  26 Dec. No second replay is requested. Recomputing stored data cannot
  reconstruct a previously discarded sleep series. Keep the one-account
  pilot and wait for independent activation under D471 and D472.
- For a matching wake day, confirm which direct sleep source and revision won,
  the HRV method and window used for recovery, and how to identify a stored
  but unused RMSSD. Keep SDNN and RMSSD independent. Publish examples before
  exposing any additional scoring fields.
- Confirm partner permissions, grant renewal, deduplication against HealthKit,
  time zones, export and deletion before advertising direct resting heart
  rate, steps, heart rate, workouts, respiratory rate or oxygen saturation.
  Specify resting heart rate separately from generic heart rate. Provide
  per-kind examples for any expanded offer and its delivery states.
- History remains none. Confirm whether retrospective access is supported,
  its interval and consent, correction and retry rules before offering it.
  The existing Apple Health import is independent of Garmin direct.

## Training delivery (open, 2026-12-28)

**Review on 2026-12-31.** [P1 #526 at a5ba0b78](https://github.com/timkrebs/ryft-platform/blob/a5ba0b78ccae7fb51f120792317226e35a5ea324/docs/API.md#the-access-matrix)
defines summaries, variants and revisions. See the [app review](work/2026-12-28-training-delivery/A2.md).
Please resolve these remaining rollout details before activating any new path.

- Specify the transition for the existing local TestFlight pilot. The matrix requires
  `activities.recording` off until the P2 build floor, yet the pilot needs this flag.
  Distinguish the requirements for starting locally from those for writing to the server.
  Document how to handle the interval before the privacy version covers summaries.
  The first internal build with #363 was [20261230.141748](https://github.com/timkrebs/ryft-app/actions/runs/52760556358).
  Use 20261230.083434 as a pre-floor test case. The owner still decides on the floor.
- Confirm whether the recording grant must itself be allow-listed for GPS. The client
  only sees evaluated booleans. It cannot infer whether a true value came from a rollout.
- Define opt-in and rollback by variant before C2. In particular, clarify how a walking
  grant avoids implicitly enabling `nordic_walking` or `rucking`. Define the paged activity
  export in P2 and keep imported-only notes separate from the activity note.

### Original request

The [delivery plan](work/2026-12-28-training-delivery/README.md) sequences the
[existing activity requests](#activities-and-my-day-open-2026-10-22). Please
resolve these cross-cutting questions in the platform contract with examples.

1. Can manual activity, timer, GPS start and manual sleep be enabled independently?
   The app now has independent publication checks and a shared queue with manual sleep.
   Define the handling of existing local-only entries, in-progress recordings,
   retries and deletes when availability or consent changes.
   For B4/C1, document a separate GPS grant per sport, its expiry and
   revocation. Include a timer-only configuration and a walking/running
   pilot. The internal app pilot uses the existing config dictionary with
   `activities.recording` and either `activities.gps.walking` or
   `activities.gps.running`. Confirm these names, migration for older
   clients and an allow-list-only policy before expanding access.
   Include a measurement gap in the example responses. Keep partial
   distance distinguishable after a read and exclude whole-session average
   rates for such rows. Do not silently upload earlier device-only rows.
2. Which of the [58 prototype choices](work/2026-12-28-training-delivery/Sportarten.csv)
   are sports, variants or search aliases? Separate sport from interval format
   and input method. Specify unknown-value round trips and matching with less
   specific HealthKit types. A timer may receive a transcribed distance after
   completion, while a partial GPS measurement must stay distinguishable.
   For [C2](work/2026-12-28-training-delivery/C2.md), clarify road cycling
   versus the existing cycling search alias, assisted rides, Nordic walking
   and rucking. Define stable identity and import matching before these
   appear as separate records. Confirm per-sport grants and rollback
   independently of timer access. No new keys are active in the pilot.
3. Please reconcile the draft's integer effort with workout RPE in half steps
   and define notes on imported workouts. Cover a late watch record in both
   orders, an explicit separate decision, a new primary, conflicting notes and
   removal of one source. Preserve existing source ownership and describe who
   can edit or remove which values.
4. Provide expected daily and history results for 45 minutes of Padel overlapping
   the same 45-minute workout, and a paused activity crossing local midnight.
   Define active time, rating, load, calories and affected days after an edit or
   deletion. Clarify whether summary-only moving time suffices for day clipping
   and which pause information is needed. No invented measurements.
5. For later releases, confirm the semantics of laps and actual versus planned
   work/rest intervals, including a partial round. These should not block an
   initial manual entry without laps or heart-rate samples.

## Direction training (open, 2026-12-24)

Reviewed the D464 contract against the native training tab. These questions are for
the platform and product owners. No new fields, grants or routes are assumed.

1. **Manual pause during a strength session (T-30).** The session document in
   `PUT /v1/sessions/{id}` and the completion request in
   `POST /v1/sessions/{id}/complete` retain the actual start and end. A set's
   `duration_sec` measures a timed exercise. How should the client persist and
   reconcile explicit pause intervals, including an open pause after relaunch,
   offline retries and concurrent edits? Please define which duration feeds load,
   workout matching and the completed summary, and provide examples with and
   without a pause. This determines how we can export matching times to Apple
   Health. Until agreed, strength shows elapsed time. Set rest, minimizing the app
   and backgrounding leave the session clock running.
2. **Personal training goals.** The app reads steps and active minutes from daily
   scores and uses fixed targets of 10,000 steps today and 150 minutes over seven
   local days including today. If these become personal, define an authoritative
   read and update contract, units, effective local day, treatment of historical
   target changes and the difference between unset and disabled. A missing day
   leaves the remaining minutes unknown. The strain chart stays on the 0–21 scale.
3. **Concurrent rating changes during HealthKit matching (T-38).** Session RPE
   already documents that a saved rating follows the session to its new workout.
   It also treats a 404 for deleting a vanished workout's rating as success.
   If a user edits or removes that rating while the ID changes, the old ID can
   disappear before the request arrives. Please clarify how a client should
   reconcile that intent with the moved rating when it reloads the same session.
   An example covering a concurrent update on the replacement workout would help
   avoid overwriting a newer choice.

Device permissions, live heart-rate availability and background GPS require
separate native verification. The existing exercise response already supplies
equipment, so the app can filter a complete local catalog without assuming that
the server's name search covers equipment.

## Food picker shortcuts (open, 2026-12-28)

The Direction picker can reuse the selected day's loaded meal rows and surface
favorites and private foods it has already seen in the open diary. To support
an account-wide list on a fresh install, please document bounded, paginated
reads for recent foods, favorites and private foods. Include the same portion,
language, brand, variant, market, visibility and retirement guarantees as
catalog search. Explain ordering, un-favoriting and deletion, and give JSON
examples. The app does not load the privacy export as a picker data source.

## Direction nutrition diary and scanner (open, 2026-12-24)

- **Optional image regions.** A recognition draft's `NutritionRecognitionItem` has no
  image coordinates. Before placing item labels over a photo, document how each item
  maps to an optional region, the coordinate origin, axes, units, reference dimensions
  and how EXIF orientation, preprocessing, mirroring, scaling and cropping affect that
  reference. Include an example for a rotated upload and a draft with missing regions.
  Please confirm whether a corrected match still refers to the same region. The app
  uses the editable list and never guesses positions or retains an extra image.
- **Hydration rollout and day boundary.** Confirm availability for the beta cohort
  under D390–D395 and the authoritative day when the account and device time zones
  differ. Existing writes have timestamps. The diary uses the current-day store only
  when dates agree. Before offering historical water, confirm which source provides
  a complete dated total including imports, deduplication and the applicable guide.
  Read access never implies write or erasure access.
- **Meal totals.** The RFT-173 F-46 question below still applies. An unavailable
  day must remain distinct from an explicitly empty, complete day.

## Direction profile and My week (open, 2026-12-24)

- **Active days.** D304 and D311 document `DailyScore.active_min` on both day routes,
  including overlap, missing measurements and consent. The app can show these
  minutes, with a coverage count for partial totals. Please confirm the definition
  of an active day or provide one classification per local day. Specify how today's
  unfinished day, late syncs, rescoring, withdrawn consent, time zone changes and
  missing rows affect the seven-day count. A workout count, an arbitrary minute
  cutoff and a missing value are not reliable classifications. The five-day example
  remains confined to DEBUG previews.
- **Name and body information.** `GET /v1/me` returns the sign-in name as a full
  string. Please confirm whether a preferred greeting name can be served and how
  an account owner may edit the display name. Clarify the source, units, consent,
  validation and erasure rules for a general profile height independent of a
  coaching goal. Existing account settings remain the only supported edits.
- **Companion preferences.** In addition to the request below, confirm that switching
  characters or disabling display preserves earned progress. Specify confirmed
  lower and upper thresholds per level, maximum-level behavior, and a stable event
  identity for deduplicating level changes after reconnects. Define whether
  reminders use the same local quiet hours as account notifications and how
  device and server senders avoid duplicates. No existing notification category
  is repurposed for these reminders.
- **Settings and access.** Confirm which additional training, journal and display
  preferences should sync across devices and which Plus entitlements apply.
  Search indexes only available destinations and never performs a settings write.

## Direction onboarding after sign-in (open, 2026-12-24)

- **Goal mapping.** Sleep and recovery share the existing sleep_recovery choice. Both examples
  disclose the shared profile goal. Specify separate supported values and fallback semantics if
  these choices should ever generate different recommendations.
- **New account handoff.** The signed-out character belongs to a single registration attempt.
  Define the proof that a session belongs to a new setup and a conditional first-choice write that
  cannot replace an existing choice or opt-out. The local exercise uses 400–500 XP for its illustrated
  interval. No illustration, selection, authorization or signup grants account XP.
- **Optional body details.** GET /v1/me and PATCH /v1/me do not define a profile height or a distinct
  gender-diverse answer. Specify the data source, units, validity range, read and clear semantics, exact supported
  values and policy coverage. Keep the existing age check until the minimum-age rule can be enforced without a
  birth year. A gender-diverse choice cannot be mapped to an unspecified answer. Confirm the first policy
  version covering sex and weight before enabling additional writes.
- **Notification timing.** PATCH /v1/me/notifications supports listed categories and quiet hours.
  Please clarify whether morning delivery can be scheduled in local time and whether hydration and wind-down
  reminders have independent delivery contracts. Define time-zone changes, daylight saving, quiet hours,
  offline retries and deduplication with existing local schedulers. System authorization alone cannot establish
  that an alert will be delivered. Companion permissions and confirmed progress are tracked separately below.

## Optional Direction companions (open, 2026-12-23)

The 23 December platform contract evaluates `GET /v1/config` for the caller. It provides
no public companion rollout decision, companion profile, synchronized XP, unlock ledger
or companion notification budget. Only the learning example is available before login. Account progress remains DEBUG-only. Nothing here
defines a route, wire key, grant or approved reward schedule.

- **Level changes (25 December).** Platform PR #480 proposes a preference only.
  It cannot authorize XP, levels or a celebration. Confirm the previous and current
  level, version, account, selected companion and stable event identity together.
  Distinguish an initial restore from a fresh award and from a correction. A retry or
  local replay must not write progress. Define how to coalesce pending changes across
  devices and how a revoked grant invalidates them. Until then only the explicitly
  labeled onboarding exercise, local demo and preview may demonstrate a transition.
- **Motion (25 December).** Rechecked the platform main contract. No companion
  profile or unlock event is defined. The renderer needs no new endpoint for poses,
  local time or spontaneous gestures. Before showing a real evolution, confirm a
  stable account-scoped unlock identity, the previous and current confirmed form,
  and replay semantics after restore or offline sync. A locally replayed animation
  must not change progress or acknowledge an event on its own.
- **Today panorama (24 December).** Local light and motion need no location or server
  clock. Before enabling for real accounts, confirm the preference, progress and rollout
  contracts below. The movement and water scenes are informational. Do not expose a
  water write until D390 is available for this account, with a supported write path,
  confirmed results, retry semantics and duplicate protection. Viewing the card never
  initiates a permission prompt or grants XP.
- **Today details (24 December).** Confirm whether XP is cumulative or relative to
  the current level and supply matching numerator, threshold and maximum-level state.
  The preview uses cumulative XP. The step readout reuses Train's daily steps and its
  existing app goal. Confirm an account-specific target before describing it as personal.
  No movement write or reward is inferred from reading these values. The sleep plan
  continues to use the existing schedule. Water actions remain in previews and tests.
- **Eligibility and ownership.** Specify how an unauthenticated first run learns eligibility
  without consulting the previous account's flags. Default to unavailable on missing or
  stale configuration. Define an account rollout and a kill switch separately. Keep the
  pre-sign-up draft in memory per attempt. After invite and consent gates, allow an
  atomic create only for a verified new owner with no previous preference. Distinguish
  unknown, unchosen, explicitly off, text only and illustrated. Existing preferences win.
  A timeout leaves the choice unknown. Discard ambiguous drafts or ask again in Profile.
- **Profile and lifecycle.** Define a versioned account snapshot and compare-and-set
  updates for the selected character, mode, motion and equipped appearance. Return the
  current version on conflict. Changing character keeps progress, quiet hours and earned
  appearances. Specify offline retries, export, erasure and explicit reset. Logout, demo
  changes and account switches invalidate pending requests and presentation state.
- **Progress.** The server validates eligible completed events. Within one transaction,
  deduplicate by account, goal slot, qualifying local period and rule version, then update
  the ledger, total, level interval and earned looks. Keep source-event identity across
  device imports, corrections and retries. Specify daily limits, rest-day equivalence,
  timezone changes, daylight saving, late imports and undo without repeat awards.
  No credit for permissions, sign-up, purchases, intensity or excess volume.
  A pending local write cannot unlock anything. Return an authoritative revision,
  current level, next threshold or maximum, total and available appearances. Separate
  newly earned events from snapshots. Acknowledge presentation by stable award identity
  across devices. Restore silently and coalesce multiple advances into one presentation.
- **Delivery.** Start in-app only. The documented `PATCH /v1/me/notifications` categories
  do not authorize companion notifications. Define separate consent, service availability,
  one sender per occasion, account-wide daily budget, quiet hours across midnight, neutral
  lock-screen copy, localization, suppression, revocation and owner-checked tap routing.
  Specify APNs availability independently of the user's OS permission.
- **Integration.** Existing hydration gates, consent for journal and behavior writes and
  normal domain deduplication still apply. Request versioned examples for decoding tests
  and conflict, retry, deletion and multi-device cases before adding networking types.
  Test a race between two first writes, an old reply after account switch, and repeated
  completion after undo. Neither animations nor view appearance submit an event.

## Suunto direct connection rollout flag (open, 2026-12-15)

- **Current contract.** `GET /v1/me/connections` lists Suunto in the provider catalog (API.md:1387–1391).
  The `GET /v1/config` flag list names `connect.garmin` (API.md:1725, 1740).
- **Requested key.** Add `connect.suunto` to `GET /v1/config`, off by default, with the same account rollout and
  discovery, start and confirm semantics as `connect.garmin`. The app treats an omitted key as off and requires an
  accepting Suunto offer before enabling the connect button.

## Hydration: the expected consent grant on data writes (open, 2026-12-08)

Follow-up to platform #342.

- **Motivation.** The app revalidates the consent grant with `GET /v1/me` before draining hydration data writes. If
  another device withdraws and regrants consent between that read and the write, the server can admit a drink staged
  under the withdrawn grant.
- **Desired shape.** Add an optional header or field to `POST /v1/hydration/logs`, `PATCH /v1/hydration/logs/{id}`,
  `PUT /v1/hydration/tags/{id}` and `POST /v1/hydration/tags/{id}/restore`. It carries the grant the app staged the
  write under, using `policy_version` and `granted_at` as returned by `GET /v1/me`. Compare it with the current grant
  inside the write transaction and return `403 consent_required` on a mismatch. When the header or field is absent,
  keep today's behaviour.

## Personal barcode lookup (open, 2026-12-28)

Creating a private food currently sends its label nutrients and name. The app
cannot attach the missed barcode. Please specify an optional owner-only link to
a validated code, including market, GTIN normalization and idempotent retry.
Document the result when a public match later appears or another private
food has that code. Include conflict, truncation, unlink, deletion and
two-account examples. Never publish or silently prefer a private match.

## Meal recognition from a photo (D3, 2026-12-07)

From building the app side of platform #334 (D370–D374) against the contract and its fixtures (nothing served yet).

1. **MR1: the server's `market` list (P3).**
   - **Motivation.** `NutritionRecognitionImagePost.market` must be "an ISO 3166-1 alpha-2 code from the server's
     list" (else `422`), but the list is neither in API.md nor in `GET /v1/config`. A region the server doesn't list
     would cost the user a refused photo, so the app sends no `market` (allowed: absent is fine) and loses the
     `match_basis` `market` hint.
   - **Desired shape.** `GET /v1/config` → `nutrition.markets: [string]` (or the list written into API.md next to the
     field). The app sends `Locale.current.region` only when it is listed.
   - **Screens.** Food picker → Photo (the request only; nothing visible).
2. **MR2: the AI recipient in the contract's consent text (P2, question).**
   - **Motivation.** The owner decided on 2026-12-07 that the server calls Anthropic's API directly for now, not Vertex
     AI. API.md → The AI consent → "What the app does" (purpose `meal_photo`) and D371 still say "Anthropic's Claude
     through Google Cloud's Vertex AI, EU endpoint". The app's consent sheet names the recipient as "Anthropic (USA)"
     (one string per language, so it switches back easily).
   - **Desired.** API.md and the privacy version that `model.NamesMealPhotoAI` will list name the same recipient and
     the transfer to the USA, so the sheet, the privacy text and the server agree before any `granted` is accepted.
3. **MR3: the four new codes in the app's `APIErrorCode` (question).** The platform's mirror adds
   `ai_consent_required`, `recognition_quota`, `image_unsupported` and `recognition_not_open` with D2; the app adds them
   now (with `consent_changed`), because `APIError` carries the typed code only. Please keep the four strings exactly
   as in Errors → Meal recognition in D2.

## Coach brief (RFT-171, 2026-12-03)

From mirroring `GET /v1/coach/brief` (API.md 2026-12-03, D358-D361) for the brief card and the Why sheet. The contract
carries yesterday's effect (`yesterday.effect`, `fuel.delta.reason`), the calibration progress (`calibration`) and the
two levers; those are not gaps. Strain so far is not a gap either (it comes from today's score read).

1. **CB1: the recovery reason's `usual` (P2).**
   - **Motivation.** The Why sheet shows, per reason, the value, the account's usual and a small ruler between them
     (the coach plan's reason rows). In every recovery example (`recovery_high`, `recovery_medium`, `recovery_low`) and
     in `fuel_low`, `availability_*` and `underfueled_yesterday`, `usual` is `null`; only `load_above_usual` and
     `load_below_usual` carry one. The recovery row, the first one on the sheet, would have a value and no ruler.
   - **Desired shape.** `reasons[].usual` for `recovery_*` = the account's recovery baseline in the same `unit`
     (`score`, 0-100), `null` while the baseline calibrates (`calibration.nights < nights_needed`). The ruler stays
     out of the contract: the app draws it from `value` and `usual` and never computes a figure.
   - **Screens.** Today -> the brief's Why sheet, Recovery section. Until it is served, the row shows the value alone.
2. **CB2: is `usual` for `fuel_low` meant to stay `null`? (question)** API.md says "the mean daily energy balance
   against the rule-independent plan, negative below it", so zero is the usual. The app will show no ruler for it and
   needs no change; a line in API.md that `null` is intended would settle it.
3. **CB3: why a recovery is `estimated` (P3).** `quality` `estimated` has two causes, a morning check-in and a short
   baseline (`short_history`). The card's "estimated" sentence ("from your check-in" vs "while your baseline builds")
   needs to know which; the app now guesses from `calibration.nights`, which is wrong on a day that has both.
   Desired: `reasons[].source` (open: `checkin`, `short_history`, `wearable`), or `null`.
4. **CB4: the usual as a band (P3).** `usual` is one number, so the reason row's ruler draws the usual as a single
   tick, not the "usual range" band the design shows. Desired: `usual_low` / `usual_high` next to `usual` (additive).
5. **CB5: why the fuel pillar is `missing` (P3).** `confidence.fuel` `missing` means either nothing was logged or
   fewer than 2 credible, complete days of the last 3. The design says "No food logged yesterday" only when that is
   true. Desired: `fuel_days` / `fuel_days_needed` (like `calibration`), or a reason code per cause.
6. **CB6: the sleep window's time zone (question).** `recover.bedtime_from/to` and `wake` are local `HH:MM` with no
   offset. The app formats them as given; confirm they are in the account's time zone and that the app needs no
   conversion when the phone is in another zone (travel).
7. **CB7: a grant ID on `GET /v1/me` → `consent` (P2).**
   - **Motivation.** The brief on disk is bound to the consent grant it was read under, and is dropped when the account's
     grant changes. A withdrawal and a new agreement to the same policy version can follow within a second. Without an
     ID, the app tells grants apart by `granted_at` exactly as served (microseconds included, kept as text in the store:
     `Consent.grant`, Codex r2 on #184). That holds only while the platform writes `granted_at` the same way in every
     answer.
   - **Desired shape.** `consent.grant_id` (opaque string, a new value per grant row), additive. The app would compare it
     in place of `granted_at`.
   - **Screens.** None directly: Today's brief card and Why sheet, after a withdrawal and a new agreement.
8. **CB10: which privacy versions name the status (P2).** A non-normal `PUT /v1/me/status` answers `403
   consent_required` until the account consents to a version that names the status (D332). The app sends the user to
   the consent screen only when agreeing can help, so it needs the list (like `NamesProfileBody`), or a field in
   `GET /v1/config` → the policy in force names the status. Until then the sheet shows one inline line and never the
   consent screen (`ConsentState.statusVersions` is empty). Screens: the status sheet (`coach/status-sheet`).
9. **CB11: `Trend` `avg`, `min`, `max` without status days (P3).** Plan 13.8 leaves status days out of averages. The
   served `avg`/`min`/`max` include them, so the app recomputes from the points when a status day is in the window
   (served values verbatim otherwise). Desired: additive `avg_excl_status`, `min_excl_status`, `max_excl_status` (or the
   served values already excluding them), so the app and the web agree. Screens: Insights (`coach/trend-with-status`).
10. **CB8 / G10: which stored field clears each `setup.missing` code (P2).** PR #196 confirmed that `birth_year` comes
    from `PATCH /v1/me`. The `weight` requirement uses `body_mass_kg` on `PUT /v1/nutrition/n2r/profile`. Account `weight_kg`
    is independent. The goal profile supplies goal and height. The goal-profile `PUT` requires account-calendar year −
    birth year ≥ 19. The app checks this before saving the birth year (`AccountClock.establishesAdulthood`).
    Desired: one line per code in API.md, and the age rule. Screens:
    `coach/setup-2-body`, Recovery profile in coach setup, `coach/setup-3-done`.
11. **CB9: a partial goal-profile write (P3).** Answered by D381 (platform PR #333, 2026-12-07). CB12 supersedes
    the proposed `PATCH`. The supported read-modify-write flow uses full replacement with conditional `PUT`.
    Screen: `coach/setup-1-goal`.
12. **G11: `nutrition_access` is undefined (question).** API.md lists it in `setup.missing` but not what grants it. The app
    offers no setup while it is missing (nothing in the app can fix it) and only names it in the Fuel line. Desired: its
    meaning, and what the user can do.
13. **CB12: a conditional goal-profile write (P2).** Answered by D381 (platform PR #333, 2026-12-07). Use the
    profile's `version` in `If-Match` for replacement `PUT` or `DELETE`, and `If-None-Match: *` to create with
    `PUT`. A failed condition returns `412 precondition_failed` and includes `current` when read access allows.
    Screens: `coach/setup-1-goal`, `coach/setup-2-body`, Nutrition settings → Training goal.

Not requested now (phase 2, behind `coach.enabled`, nothing on screen): the weekly review, proposals, `generated_by`.

## Direction Plus coach (open, 2026-12-24)

Rechecked the D464 contract. The daily brief and decision history do not provide a conversation.
D362–D368 still mark subscription delivery and generated notes as unserved. Keep the Direction
offer closed. The separate local example has no access to a signed-in account.

- **Conversation.** Confirm purpose-specific consent, revocation, approved context for a confirmed
  meal or session, ordering, cancellation, retry deduplication, rate limits, deletion and export.
  A photo grant cannot authorize a chat. Model output must never perform a write.
- **Weekly report.** Supply the local calendar interval and zone, coverage per metric, unique
  planned-to-completed session links and a shared revision for narrative and chart. Specify refresh
  after late sync and behavior for gaps, unplanned sessions and a change of goal.
- **Race plans.** Specify supported goals, date, availability, plan identity and version. Proposals
  need a bounded lifetime, affected sessions, a conflict response with the current plan and one
  idempotent atomic confirmation or undo. Preserve completed sessions, unrelated weeks and history.
  Existing enrollment and single-plan updates cannot safely implement a two-day swap.
- **Access.** Confirm independent availability and paid/free classification for nutrition guidance
  and adaptive plans, including grants, cancellation and retention. A feature name alone is not
  entitlement evidence. Keep photo recognition on D370–D374 with its existing consent and draft
  lifecycle. Do not infer price comparisons from formatted StoreKit strings.

### Meal planning, conversation and shopping (24 December 2026)

Rechecked the platform contract through D464 against the Nutrition and Plus clients. This build
ships photo meals only in the Plus resolver. No approved capability covers the meal planner. The
local example has no access to a signed-in account. Please confirm the following before rollout.

- **Training context.** Provide an authorized competition reference with distance, target, local
  dates, time zone and stable scheduled session IDs including changes or cancellations. A daily
  briefing can have a null plan. Training positions cannot identify a dated run. The available
  NutritionTrainingGoal values do not encode 5 km, 10 km or half marathon. Never map these to
  MARATHON. A menu timing proposal must not update /v1/coaching/feedback/{date}.
- **Preferences.** Specify draft scope, exclusions, allergen evidence, unsatisfiable constraints
  and persistence. No goal-profile write on entry or menu edits. Keep D381 conditional writes,
  and distinguish an absent current key from explicit null on 412 if the profile editor is used.
- **Conversation.** Confirm purpose-specific consent, the minimal approved meal and workout
  context, typed proposals, scope, revision validity, cancellation, retry, retention, export and
  deletion. Neither daily brief nor decision history authorizes chat. No transfer of photo consent.
- **Menu.** Define versioned drafts, immutable consumed or locked slots, recipes, portions, safe
  alternatives, changed counts and explicit conflict-aware confirmation. Require duplicate
  protection and status reconciliation after timeout. Preserve the active plan until success.
  Logging food requires its own confirmed diary action with actual products and portions.
- **Shopping.** Specify stable ingredient IDs and units, compatible conversions, checked state
  per account and week, cross-device resolution, removal and reconfirmation on increased need.
  Recipe occurrences do not express weight or packaging.
- **Access.** Specify feature availability, purchases, grants, expiry and access to saved content
  separately for planning, chat and shopping. Include the approved source of the optional profile
  companion and its confirmed stage. Keep all existing opt-in and withdrawal rules.

### Race planning and activation (24 December 2026)

The D464 plan contract uses zero-based training positions within a week, not calendar weekdays.
An own-plan PUT replaces the entire document and drops omitted IDs. Enrollment pauses another active plan.
Neither action is used by this preview.

1. Define supported race goals, start and local event dates, preparation windows, experience, capacity,
   long-run constraints and eligibility. Distinguish invalid inputs from an infeasible goal.
2. Specify dated session IDs, time zone, phases, interval segments, duration versus race distance,
   rest versus missing or cancelled days, completed workout attribution and reminder reconciliation.
3. Return a read-only draft and a versioned difference for one date versus the whole weekly pattern.
   Define the impact on the existing enrollment, conflict resolution, atomic approval, duplicate protection,
   read-after-timeout and undo. Preserve completed activities and immutable reports.
4. Clarify access after expiry, approved coach context, retention, withdrawal, deletion and how Today,
   Plus, training and the weekly report read the same approved version. A subscription alone is insufficient.

## RYFT Plus (open, 2026-12-04)

From RFT-144 (B3, the app's StoreKit side). The app follows API.md as it is; two questions:

- **P1. Which environment did a `409 plus_unlinked` come from?** The app marks a sandbox purchase "Test purchase" from
  `plus.environment`, but a `409` carries no `plus`. Support's "not linked yet" copy then can't tell a TestFlight or
  sandbox purchase (which never links) from a production one. An `environment` in that error's body, or a documented
  rule, would let the app say which.
- **P2. A subscription that outlives a deleted account.** After account deletion (B2's full-erasure rule) the App Store
  subscription keeps renewing until the user cancels it. On a new RYFT account, the same Apple Account's transactions
  get `409 plus_unlinked`, and the app can only point to support. Should the platform relink a renewal whose original
  account was erased, or document that support does? The app warns before deletion either way (step 3).

## Muscle map (open, 2026-12-03)

From the Figma hand-over (`docs/work/2026-12-03-figma-handover/muscle-map/ui.md`). The owner decided on the contract's
three states and on `sets_7d` for the colour strength, so the map needs no new field. One question:

- **MM1. Is `muscles` served?** API.md says both "served in D309" (under `DayDetail.muscles`) and "Muscle freshness is
  not served yet" (under Fitness fields). Which is true on production, and from which date.

Not requested here, because each needs a platform design first: the photo food log (frames `n3` to `n11`), "Coach
fragen" (`c1`), the weekly review (`i5`), an expected VO₂ max band (`f6`), a split of the muscular load by body region
(`f10`).

## RYFT Age presentation (open, 2026-12-01)

- Return `weeks_for_full` and `weeks_for_preliminary` with a preliminary answer, or document the thresholds as stable. The app uses 5 and 2 from the current contract.
- Consider a `confidence_reasons` list of input names and `preliminary` so the explanations can follow future model changes. The app uses the current rules and the returned input states.
- **Which policy version names RYFT Age.** API.md asks the app to send `POST /v1/recompute` for 180 days after a grant to a version that names RYFT Age, but nothing tells the app whether a version does. A flag on `GET /v1/config` (e.g. `privacy_policy_names_age`) or a list of the data a version names would let it. Until then the app sends no recompute for RYFT Age; the operator's one-off rescore after the January version covers it.

## Journal day replacement after reconnect (open, 2026-12-29)

The app compares a confirmed offline edit with `GET /v1/journal/{day}` before replay.
If the answers already match, no write is needed. A different revision goes to
review. Another device can still save between that read and the full-day PUT.

Please document an atomic check on `PUT /v1/journal/{day}` for both an originally
unanswered day and a specific saved revision. Include how to distinguish a stale
edit from a lost reply, how to retrieve the current day for review, and examples
for older clients. Keep the existing consent check at commit. The app sends only
the current documented request.

## Recovery check-in: a conditional PUT (open, 2026-11-29)

From #153 (morning check-in), Codex's second review. The app queues a check-in offline and replays it later, after a
relaunch too. If another device (or the web) answered the same night meanwhile, a plain
`PUT /v1/recovery/checkins/{date}` overwrites the newer answer.

1. **RC1: a precondition on `PUT /v1/recovery/checkins/{date}` (P2).**
   - **What the app does now (client-only, shipped in #153).** Each queued answer keeps the `updated_at` of the server
     answer it was edited from (none for a new one). Before a replay, the app reads `GET /v1/recovery/checkins/{date}`.
     It sends only while the server still has that answer (or none). If the server has a newer one, the app keeps the
     server's answer, drops the queued one and shows "couldn't be saved". If the server already has exactly the queued
     answer (the PUT landed before the app quit), the app sends nothing. **What stays open:** a write that lands between
     that read and the PUT (one request's length) can still be overwritten.
   - **Proposal.** Accept an optional `If-Unmodified-Since: <updated_at>` header (or a `base_updated_at` body field;
     absent means "no answer yet") and answer `412 precondition_failed` with the current `RecoveryCheckin` when the
     stored `updated_at` differs, or when an answer exists and the precondition says none. With that, the app drops
     its GET-before-replay and keeps the conservative rule: it never replays over a newer server answer.

## Sync: an invalid record is ignored, not the whole request (open, 2026-11-22)

From the hotfix `fix/sync-invalid-workout`. In production, one account's `POST /v1/sync` was answered `422` 20 times
since its first sync, with the same 101-byte body: `workouts[0]: end must be after start`. Apple Health holds a workout
with `end == start` (another app's, or a manual entry). Written against API.md as of the 2026-11-20 changelog entry.

1. **SV1: screen invalid records one by one into `ignored`, instead of a `422` for the whole request (P1).**
   - **Why.** `validate()` (`backend/cmd/ingest/main.go`) refuses the whole request for one record and stores none of
     it. The app commits a page's anchor only after the platform accepted the page, so it can't move past a refused
     one. Every run sends the same page again, and that stream and every stream drained after it stop for good. API.md
     says "the app never retries a `422`"; in effect it retries it on every run. The fix drops these records in the app
     before sending. Builds already in the field can't do that and stall the same way until they update. So would any
     new rule the app doesn't mirror yet.
   - **Proposal.** Move `validate()`'s per-record checks into `screen()`, record by record, the way unknown types and
     records outside the window are handled today:
     - A sample without `start` or with `end` before `start`, a sleep segment or workout whose `end` isn't after its
       `start`, and a workout without `id` are dropped. They are counted in a new `ignored.<kind>.invalid`; `IgnoredCounts`
       gains the field (additive).
     - A `source_bundle_id` over 255 bytes is stored as null and the record kept (the app does the same). Please say if
       the platform prefers to count it.
     - An `app_version` or `os_version` over 64 bytes stays off the device row instead of refusing the request (the app
       sends it as null).
     - Keep `422` for what only a broken client sends: no `device_id`, over 5 000 workouts, over 2 000 deletions.
   - **Contract.** API.md → `POST /v1/sync`: list `invalid` under `ignored` with these rules, say that one record no
     longer refuses a request, and add the reason `invalid` to `ryft_sync_ignored_total`.
   - **What the app does with it.** It already drops these records itself; Sync details' diagnostics count them per
     stream (`invalid N`). Once API.md has the field, the app decodes `ignored.*.invalid` (absent: 0) next to the other
     reasons, so what older builds still send shows too.
   - **Question.** Can anything else answer a sync page with `422` or `400` because of one record's content? For
     example a time Go can't parse (a year before 0001 or after 9999). The app would mirror it too.

## Consent and the sync status cache (open, 2026-11-22)

1. **`GET /v1/me/sync` → `gate` is always current.**
   - **The problem:** the answer is cached for 10 s per user (API.md; `syncstatus.go:84-143`). Nothing drops it on `POST` or `DELETE /v1/me/consent`, or on `POST /v1/me/invite`. So a status read right after a consent still says `consent_required`.
   - **Proposal:**
     - Cache the rest of the status, but set `gate` from the request's user on every answer (`gateFor(userOf(r))`). The auth middleware has already loaded that row.
     - Unlike deleting the cache entry on consent, this also holds when several API instances run, each with its own cache.
     - API.md would read: "Cheap to call (cached 10 s per user); `gate` is always current."
   - **Until then:** the app ignores `consent_required` and `null` in a status asked within 10 s of its own consent `204`. It relies on `GET /v1/me` and on the uploads' own `403` / `X-RYFT-Gate` instead. See `docs/work/2026-11-22-consent-agree-lag/design.md` §4.4 R2 and ADR 0025.

## Notifications (open, 2026-11-22)

From the notifications plan (`docs/work/2026-11-22-notifications/plan.md`, decision 3; ticket N2). Today only a Train
session sends a workout alert (`SESSION_SCORED`); a workout the watch recorded, or detected by itself, syncs, is scored
and tells the user nothing. The app builds its side behind the category and ships its local kinds first, so nothing
here blocks a release. Written against API.md as of the 2026-11-20 changelog entry.

1. **NT1: a new push category `ACTIVITY_SCORED` (P2).**
   - **Why.** The brief: RYFT tells the user when a workout was detected and processed, so they can review it, name it or
     correct its type, never during the workout. The platform is the one that knows when the workout has been synced,
     de-duplicated and scored (`Workout.strain` filled); the phone can't know the last two, and it computes no scores.
   - **Screens affected.** Profile → Notifications (one switch under "Training"), the notification's tap (opens the
     activity page), and the lock screen. Nothing else.
   - **Where it fits.** One more row in the push-notifications category table, one more `NotificationPrefs` key.
     Everything below is the platform's to adjust; where a rule is a guess, it says so.

   **When it is sent.** A workout row (`source` not `ryft-session`, no `session_id`) that has just been scored:
   - **After scoring.** Once scoring has run for its day and the workout has a `strain` (also `0.x`), so the body can name
     it. A workout that scoring leaves unscored sends nothing, never "strain n/a".
   - **Hiding and folding are decided first.** Hiding a cross-source duplicate happens when the day is scored (API.md →
     Duplicate workouts), so the alert waits for it and goes for the **primary** only. A hidden duplicate sends nothing.
   - **Never while it is going.** Only when `end` is not after the server's now (`outside_window` allows a start up to
     24 h ahead; a workout with a future `end` waits for it and is dropped if the window below passed). HealthKit writes
     a workout when it is saved, so in practice the alert follows the end by the sync and scoring delay.
   - **Not Train's own sessions.** A workout with a `session_id` (a Train session attached to it) or `source`
     `ryft-session` is covered by `SESSION_SCORED` / `PR`, so it sends no `ACTIVITY_SCORED`. The attach is decided at
     scoring, which is why this check comes after it.
   - **Not an import, not a manual or recorded activity.** The user already knows these, and `POST /v1/train/import`
     already sends no alert. Only a workout that arrived through `POST /v1/sync` (HealthKit, any source: a watch, a
     Garmin workout written to Apple Health) is eligible. (Once API.md publishes `PUT /v1/activities/{id}`: an
     activity with `origin` `manual` or `ryft` is never eligible.)
   - **How many.** Every eligible workout, at most **3 per local day** and account; the fourth and later are dropped,
     not held. At most one alert per workout ever: a re-score, a changed `strain` or a new `model_version` never sends a
     second. A same-source copy that replaces an older one (the 120 s fold, a Garmin rewrite under a new UUID) inherits
     the older copy's "alerted" mark, so the rewrite doesn't alert again. Likewise the primary of a duplicate group that
     has been alerted for one of its members.
   - **Minimum.** Duration of at least 10 minutes (a guess; a watch's detection also catches short walks).
   - **Quiet hours.** `NotificationPrefs.quiet_hours` is respected as for `SESSION_SCORED`: **dropped**, not held.
     A workout alert is stale after a night (the expiry below), and the workout is in the app when the user looks.
   - **Within 12 h of its end**, as `SESSION_SCORED`: scoring later than that sends nothing.
   - **Silent for backfilled history.** The 12 h window already keeps old workouts quiet. In addition, nothing for the
     workouts of a device's first sync: the pages uploaded while that `device_id` is new, until scoring has finished
     the days they touched (the cut is the platform's; "the device row is under 1 h old" is the app's guess). A phone
     that was offline for days uploads workouts older than the window and they stay quiet; one that was offline for
     hours uploads a workout still within the window, and it **does** alert once scored: it is recent news.
   - **Push preference.** `categories.ACTIVITY_SCORED`, **default on** (like `SESSION_SCORED`). The same silent
     `refresh` push after every sync is unchanged and also covers the new workout.

   **Category table row, in the form of the existing one:**

   | Category | Sent when | Title · body keys (arguments) | Opens (`ryft.url`) |
   | --- | --- | --- | --- |
   | `ACTIVITY_SCORED` | A workout synced from Apple Health (a watch, or a Health-connected tracker) has its strain (scoring has run, duplicates decided), within 12 h of its end and at least 10 min long. Not a Train session, import or manual activity; not backfilled history; at most 3 a day, one per workout; not during quiet hours (dropped). | `ACTIVITY_SCORED_TITLE` (sport name) or `ACTIVITY_SCORED_TITLE_UNTITLED` (`activity` is `other` or unknown) · `ACTIVITY_SCORED_BODY` (strain, duration) | `https://ryftlab.de/activity/<workout id>` |

   **Keys** (same form as API.md's key table; the app ships `en` only, RYFT has no German localisation, so the `de` column
   stays the platform's for its own `locale` handling and the app's catalog takes `en`):

   | Key | en | de |
   | --- | --- | --- |
   | `ACTIVITY_SCORED_TITLE` | %@ scored | %@ ausgewertet |
   | `ACTIVITY_SCORED_TITLE_UNTITLED` | Activity scored | Aktivität ausgewertet |
   | `ACTIVITY_SCORED_BODY` | Strain %1$@ · %2$@ | Belastung %1$@ · %2$@ |

   - **Arguments** (formatted for the registered `locale`, like the other categories): title `%@` the sport's name
     from `Workout.activity` (`running` → "Run" / "Lauf"); `ACTIVITY_SCORED_TITLE_UNTITLED` when it is `other` or a
     value the platform has no name for. The user's own title can't be there: it is set after the alert. Body `%1$@`
     the workout's `strain` to one decimal (`12.8` / `12,8`), `%2$@` its duration (`56 min`, `1 h 12 min` /
     `56 Min.`, `1 Std. 12 Min.`), with a no-break space (U+00A0) between each number and its unit, as the app's catalog does. "Activity scored", not "Workout scored", when there is no sport name: the latter is `SESSION_SCORED`'s, and the two would look the same on the lock screen.
   - **Lock screen.** The title carries no health value (a sport name only); the strain is in the body, which iOS
     hides with previews off. The same rule as `SESSION_SCORED`.
   - **The "detected by your watch" variant** is NT2, optional.

   **Payload**, as the existing example:

   ```json
   { "aps": { "alert": { "title-loc-key": "ACTIVITY_SCORED_TITLE", "title-loc-args": ["Run"],
                         "loc-key": "ACTIVITY_SCORED_BODY", "loc-args": ["12.8", "56 min"] },
              "sound": "default", "category": "ACTIVITY_SCORED", "thread-id": "ACTIVITY_SCORED",
              "mutable-content": 1 },
     "ryft": { "category": "ACTIVITY_SCORED", "day": "2026-10-20",
               "url": "https://ryftlab.de/activity/7d1b6c3e-2c1a-4b8e-9d3a-5a0e4f6b8c12",
               "account": "<User.id>" } }
   ```

   - **`ryft.url` path.** `/activity/<id>`, `<id>` the `Workout.id` of the primary (the HealthKit workout UUID,
     lower case), the id `GET /v1/workouts/{id}` takes. The app's `AppRoute` has no such path yet (it knows
     `/day/`, `/sleep/`, `/train/…`); it adds `/activity/<uuid>` in its own PR, so the platform needs nothing from the
     app first. An id the platform later hid or folded still opens (a hidden duplicate answers `200`; a folded same-source copy
     answers `404`, and the app then shows that workout's day).
   - **`ryft.day`** the local day the workout starts on, as `MORNING_SCORE`'s (the app refreshes that day when it opens).
   - **`ryft.account`** the `User.id`, as "Sync and performance" §5 asks for the `refresh` push. Here it matters more:
     the alert opens a page with health data, and a late alert for account A must not open on account B's phone (a
     shared iPhone). The app drops an alert whose `account` isn't the signed-in one and treats a missing one as
     today. Please add it to every alert, not only this category.
   - **Collapse and expiry.** `apns-collapse-id` `ACTIVITY_SCORED-<workout id>` (52 bytes, under APNs' 64) so a repeat
     for the same workout replaces an undelivered one; `apns-expiration` at the workout's end plus 12 h; priority 10.
   - **`NotificationPrefs.categories`** gains `ACTIVITY_SCORED` (`GET /v1/me`, `PATCH /v1/me/notifications` accept it,
     `422` for it today). The app shows the switch only when the key is in `GET /v1/me`'s `categories`, and
     never sends it before then, so the platform can ship it whenever it is ready. A phone that doesn't know the key
     keeps working: `NotificationPrefs.isOn` treats a missing category as on.
   - **What the app does.** Registers the `ACTIVITY_SCORED` `UNNotificationCategory`, routes the tap to the activity page
     (`AppRoute.activity(UUID)`), and adds the switch in Profile → Notifications → Training. The Activities draft
     (R1–R26 above, not in API.md yet) is where naming and changing the type of an Apple Health workout is written;
     the page is useful for review without it (the workout, strain, heart rate), and gains naming when those endpoints land.

2. **NT2 (optional): tell a watch-detected workout from a started one.**
   - **The question.** "Detected by your watch. Strain 12.8. Tap to review." is better copy for a workout the user did
     not start, but the platform can't tell it today. `Workout` carries `activity`, `start`, `end`, `avg_hr`,
     `max_hr`, `energy_kcal`, `distance_m`, `source`, `source_bundle_id`, nothing about how it began; the app's mapper
     reads no `HKWorkout.metadata` at all and has no field for it. The platform therefore can't, from what it has.
   - **What the app can send.** Apple documents `HKMetadataKeyWasUserEntered` (a workout typed in by hand) and
     `HKMetadataKeyIndoorWorkout`, nothing that marks a watch-detected session. The app will inspect
     real watch workouts on a device before promising a signal (the workout reminder starts the same workout type the
     user confirms, so there may be none). **Don't build this until the app reports a key that works.**
   - **Proposal if it does:** `Workout.detected` (bool?, optional, omitted when unknown) on `POST /v1/sync`, stored
     and returned on `Workout`; `ACTIVITY_SCORED_BODY_DETECTED` ("Detected by your watch. Strain %@. Tap to review." /
     "Von deiner Uhr erkannt. Belastung %@. Zum Prüfen öffnen.") used when `detected` is `true`. Ingest rejects unknown
     fields (`400`), so the field must be accepted before the app sends it; the app then sends it only
     behind a flag in `GET /v1/config` (like `sync.deletions`).
   - **Until then:** every alert uses `ACTIVITY_SCORED_BODY`; the page it opens is the review.

3. **NT3 (question): an activity the user recorded in RYFT.** NT1 sends nothing for one (the Activities draft, R1–R26
   above; `origin` is not HealthKit), because the user just ended it. Please confirm that, and that a workout the app
   writes to Apple Health for such a recording (if it ever does) doesn't alert a second time as an Apple Health
   workout: the same workout would arrive under the other `id` and `source`.
4. **NT4 (question): workout alerts during quiet hours.**
   - **What API.md says:** `SESSION_SCORED` and `PR` are sent "not during quiet hours". It doesn't say whether an alert is dropped or held until the window ends, while `MORNING_SCORE` explicitly holds.
   - **The app's reading:** dropped, the same as NT1. The Notifications page now says "Workout alerts are skipped".
   - **Request:** please confirm, or tell us they are held. The page's sentence would change.
5. **NT5 (flag): `notifications.reminders` (P1, operator).**
   - **What it gates:** the app's two new local reminders, the morning journal reminder and the "not syncing" fallback on the phone. Bedtime & wake's reminder is not gated.
   - **Default:** off. `GET /v1/config` → `flags` has open keys, and the app's compiled default is off, so nothing changes until the flag exists and is on for an account.
   - **Request:** create the flag at 0 % with an allow-list, like `train.import` and `analytics.enabled`. The operator raises it once the Notifications page with its switches (N4) has shipped.
   - **Turning it off later** removes the reminders already scheduled on each phone at its next config read.
6. **NT6 (later, optional): the journal reminder's setting on the account.**
   - **Today:** the switch and the time live on the phone, per account. They survive a session expiry, and a sign-out clears them.
   - **Later:** if users ask for the setting to follow them across devices, `NotificationPrefs` could gain `journal_reminder: {on: bool, minute: int}`.
   - **Status:** nothing is needed now. This is filed so the shape is agreed before anyone builds it.
7. **NT7 (P1, before `push.enabled` widens): a push token the account that left still holds.**
   - **Today:** sign-out and account deletion send `DELETE /v1/devices/{id}/push` while the session still authorises
     it. A session that expired can't, so the platform keeps that iPhone's token under the account. The app then
     removes what Notification Center holds and unregisters from APNs.
   - **Why that isn't enough:** unregistering only stops delivery until the app registers again. When the next account
     on this iPhone registers, iOS often hands back the **same** token, and the platform moves a token only on an
     accepted `POST /v1/devices/{id}/push`. Until then the token is live and still the old account's, so its
     `MORNING_SCORE`, `SESSION_SCORED`, `PR` and `SYNC_STALE` reach the new account's lock screen. That `POST` is
     refused behind the invite gate (`403 invite_required`), and it fails offline or on a `5xx`. Server alerts carry no
     `ryft.account` yet (NT1), so the app can't tell them apart or clear them.
   - **The same with a failed `DELETE`:** a sign-out whose `DELETE` failed (offline, a `5xx`) leaves the token under
     the account in the same way. The app logs the failure and carries on with the sign-out. A `POST` still in flight
     when the account leaves has the same effect if the platform accepts it: the app saves no record for it.
   - **What the platform does already:** it drops a token when APNs answers `410` or `Unregistered`. Once iOS hands
     the same token to the next registration, APNs has no reason to answer that, so this path doesn't end it.
   - **What the app does meanwhile:** it doesn't register with APNs while the account is invite-blocked, and after a
     refused `POST` with nothing accepted for the account it unregisters again until the next try.
   - **Request (one of these):**
     - when an account authenticates with `X-RYFT-Device-ID: D`, drop the tokens other accounts registered for `D`; or
     - exempt `POST /v1/devices/{id}/push` from the invite gate, so the registration moves the token at once.

     The first also covers the failed-`DELETE` case and an offline `POST`. Please also confirm that a `POST` for the
     same `{id}` replaces the token it held, and state the outcome in API.md → `POST /v1/devices/{id}/push`.
   - **Status:** the app's side is in N3 (round 3). Until the platform's side lands, a shared iPhone can show the
     previous account's server alerts after an expiry.

## App Attest (answered, 2026-11-20)

From the App Attest client (`docs/work/2026-11-19-app-attest/design.md`, "Contract gaps"; ADR 0023), against API.md's
App Attest section (D245). All four answered by D247 (platform PR #227, 2026-11-20); the app side is
`docs/work/2026-11-20-app-attest-mode/`.

1. **AA1: tell this build from old builds in the `warn` lines.** Answered: API.md → Conventions → App build. The app
   sends `X-RYFT-App-Build: <CFBundleVersion>` on every request to both hosts; the server takes
   `^[0-9]+(\.[0-9]+){0,3}$`, at most 24 characters, ignores anything else and writes it only into its warn line. The app
   never sends a value that fails the pattern.
2. **AA2: a mode or "served" signal.** Answered: `GET /v1/config` → `app_attest` (`"off"`, `"warn"`, `"on"`, always
   present; absent on a server before D247). Under `"off"` the app skips the probe; a `501` or a `404` without a `code`
   from `POST /v1/app-attest/challenge` stays authoritative in every mode; under `"on"` an app without a token learns it
   from `403 app_attest_required`.
3. **AA3: a floor for `ttl_sec`.** Answered: 3600 today, never below 600 (a server test pins it). The app's renewal at
   `min(300, ttl_sec / 2)` left stays.
4. **AA4: no echoed values in error bodies.** Answered: the three routes' `error` texts are fixed sentences; none holds
   the `challenge`, `key_id`, `assertion`, `attestation` or a token, and neither do the server's logs of these routes.

## Offline-first (open, 2026-11-19)

From the offline-first plan (`docs/work/2026-11-19-offline-first/plan.md`, §(d)). The owner's rule: everything shows
offline, and every write made offline is kept and sent once the API is reachable.

1. **P1: `sync.deletions` in `GET /v1/config`.** Already filed under "Sync and performance" §2. Please add the flag row
   and turn it on per environment after the ingest deploy (ADR 0011). The app's O11 sends deletions only behind it.
2. **P2: late writes keep their window.**
   - `PUT /v1/journal/{day}` answers `422` once the day is past `editable` (14 days). Manual activities may start at
     most 14 days back (R15).
   - An item saved offline in time can arrive after the window.
   - **Proposal:** accept an optional `saved_at` (RFC 3339, the phone's time of the edit) and check the window against
     it, bounded by `now` and a short grace (for example 3 days).
   - **Until then:** the app shows such an item as refused, with Retry and Discard. It never drops it silently.
3. **P3: consent on journal writes.** Please answer `PUT /v1/journal/{day}` and `PATCH /v1/behaviors` with
   `403 consent_required` without a current consent, as `POST /v1/sync` does (extends R25(1)). The app also gates them
   in its outbox.
4. **P4 (optional): one report per resend.** `POST /v1/feedback` takes an optional client `id` (uuid), and a repeat
   answers `204`, so a resend after a lost answer files one report.

## Nocturne restyle (open, 2026-11-17)

From Nocturne PR 4 (`docs/work/2026-11-16-nocturne/design.md` §P4-4, rows R-N1 and R-N2). The screens ship without
these; each has a fallback that invents nothing.

1. **R-N1: a personal strain target.** The board marks "target 10–14" on Today's compact strain ruler, on Strain's
   ruler and on the gauge's band rail. `DailyScore` has no target, so the app shades the fixed moderate band from
   `MetricSpec` (10–14) and labels it with the band word ("moderate"), never "target".
   - **Proposal:** `DailyScore.strain_target_min` and `strain_target_max` (number?, the day's recommended strain range;
     `null` until the baselines exist).
   - **Until then:** the fixed moderate band, labelled as a band. Nothing waits on this.
2. **R-N2: an editable display name.** Today greets with the first word of `User.name` ("Good evening, Alex"). For a
   Sign in with Apple account the platform stores `""` when Apple sent no name, and `PATCH /v1/me` can't set one.
   - **Proposal:** `PATCH /v1/me` accepts `name` (string, trimmed, 1–40 characters, `422` otherwise). Profile (Nocturne
     PR 5) would offer to edit it.
   - **Until then:** "Good evening" without a name or comma.

Not filed: a platform "slept enough" flag (R-N3). The app counts a night as enough when the time asleep is at least
90 % of the need (plan decision L24); the rule can move to the platform later if both sides should agree on it.

## Training import (closed, 2026-10-27)

All thirteen questions (T1–T13) from the app's design (`docs/work/2026-10-23-train-csv-import/design.md` §13) are
answered in the platform's API.md → "Training import: answers to T1–T13" (anchor `training-import-answers`; on branch
`feat/train-import-api` until the platform PR merges). Nothing is open. Where the answer differs from what the app asked for, it is noted.

| # | Question | Answer (API.md anchor) |
| --- | --- | --- |
| T1 | Origin belongs to the endpoint | Yes; `origin`/`import_source` in the request is `400`, the app encodes them absent (`#t1`) |
| T2 | No `skipped` flag | Yes; a sent set was done, `completed_at: null` is `invalid` in an import (`#t2`) |
| T3 | Bodyweight convention, `null` = `0` | Confirmed; stored as sent, compared as equal (`#t3`) |
| T4 | Assisted sets | `assist_kg` 0–200 on `Set` instead of a negative load (`#t4`); the app's import of it is a follow-up |
| T5 | Plan references in a batch | Validated, but a `rejected` item `unknown_plan_reference` rather than `422`; resend the session without references (`#t5`) |
| T6 | No enrolment move, no push | Confirmed (`#t6`) |
| T7 | Rescore answer | `days_touched` + `scoring` as in `SyncResponse` (`#t7`) |
| T8 | Enrol where the user is | `EnrollPost` on `POST /v1/plans/{id}/enroll` (`#t8`); mirrored in C2 |
| T9 | Limits and the second import | In Conventions: 1 MiB, ≤ 5 plans, ≤ 50 sessions, `429 import_in_progress` + `Retry-After: 10` (`#t9`) |
| T10 | "Identical content" | Server fields excluded, everything else compared; `newer_on_server` protects edits (`#t10`) |
| T11 | Bodyweight plan target | Docs were wrong; `null` or added kg 0–500 (`#t11`) |
| T12 | Archived custom exercise | `POST /v1/exercises` un-archives it (`#t12`) |
| T13 | One result per item; `X-Request-ID` on `2xx` | Both hold: "One entry per submitted item" under the endpoint, and Conventions → Request IDs (`#t13`) |

Also confirmed in the platform's Conventions → UUIDs: every id in the import body is parsed as a UUID (upper case is
fine); `results[].id` comes back lower case, so the app matches by `UUID` value.

## Activities and My Day (open, 2026-10-22)

For `CLAUDE_FOLLOWUP_MY_DAY_ACTIVITIES.md` (app) and `../plattform/CLAUDE_FOLLOWUP_ACTIVITIES.md` (platform). The app builds
against an in-memory fake until `API.md` → Activities is published, and mirrors it then in its own contract PR. These are
the questions and additions from the app's design note (`docs/work/2026-10-22-my-day-activities/design.md` §13). The
first one decides how the app reads My Day.

| # | Request |
| --- | --- |
| R1 | **My Day read.** Prefer extending `GET /v1/days/{day}` (additive): `activities: [Activity]` (no route, no `hr_samples`), `merged_with`, and the sleep fields in R11. Today's existing read and refresh paths then carry My Day with no new resource. If `GET /v1/my-day/{day}` is chosen instead, the app needs per item: `type`, `id`, `start`, `end`, `sport` or `activity`, `title`, `distance_m`, `strain`, `scoring_state`, `sources: [{name, bundle_id?}]`, `origin`, and `merged: [{type, id}]`. |
| R2 | `scoring_state` values for activities (`pending`, `scored`, …) and when `strain_source: none` is final. |
| R3 | After `PUT /v1/activities/{id}` or `/v1/sleep/manual/{day}`: the response carries `days_touched` and `scoring.expected_within_sec` (as `POST /v1/sync`), and the day is in `GET /v1/me/sync` `pending_days` until rescored. Is the silent push sent for it? |
| R4 | Route encoding: polyline precision (5 or 6) and max points. The app sends latitude and longitude only (simplified ≥ 3 m), never altitude or timestamps. |
| R5 | Route segments: `route` as an array of polylines (privacy-zone gaps), or a documented separator. |
| R6 | `GET /v1/activities/{id}`: `hr` and `zone_min` for the window (like `WorkoutDetail`) when the platform has heart rate, so the detail screen shows the curve for unmerged activities. |
| R7 | Laps (the lap button) aren't in the contract: local and Apple Health only for now. Add `laps?` if wanted. |
| R8 | `hr_source` as `{name, bundle_id}` (or a tracker id), so the app shows the catalogue's display name. |
| R9 | A downsampled `profile?` (t, distance, altitude) for charts on other devices. Otherwise charts come from splits there. |
| R10 | The sport families of the merge rule, published, so Apple Health's overlap rule (§5) matches. |
| R11 | `SleepDetail.origin` (`manual` / `tracker`) and its source (`name`, `bundle_id`), for "added by you" and the source badge. The manual sleep's day convention (wake day?), its validation, and tracker-wins behaviour in examples. |
| R12 | `PUT` semantics: the response body (the stored `Activity`?), `200` vs `201`, conflicts by `client_updated_at`? `DELETE` idempotent (`404` = gone)? |
| R13 | `hr_samples` size: 1 Hz for 2 h is about 7 200 entries, near the 256 KiB cap. Accept 5 s means (the app's plan), or a compact `{start, interval_sec, bpm: []}`. |
| R14 | Export: `GET /v1/activities?from&to&include=route` (or the export endpoint) so "Export my data" includes routes without one GET per activity. |
| R15 | How far back a manual activity may start (the app allows 14 days), and `notes` ≤ 500 counted in characters or bytes. |
| R16 | `route` and `hr_samples` appear **only** in `GET /v1/activities/{id}` (and R14's export), never in `GET /v1/activities?from&to`, the day detail, `GET /v1/my-day` or `PUT` answers. |
| R17 | A final `401` for an account deleted on the web carries a distinct `code` (e.g. `account_deleted`), so the app deletes parked activities at once instead of after 30 days (§8.4). |
| R18 | `GET /v1/activities?from&to`: the parameters as RFC 3339 instants with offset, matched `[from, to)` on `start`, so the app asks for one local day (the phone's midnight to midnight, as it does against the fake). If the platform prefers `YYYY-MM-DD` like `GET /v1/days`, say which time zone decides an activity's day (`GET /v1/me` → `tz`?). Either way, an activity across midnight belongs to the day it starts on. (A1, 2026-10-23) |
| R19 | **`PUT /v1/activities/{id}`: missing vs `null`.** A field the body leaves out keeps what the platform stores; an explicit `null` clears it. The app relies on both: it leaves out `route` and `hr_samples` when it has none to send (an edit of effort or notes after the route went up, or a route the user withheld), and it sends `null` for an editable field the user cleared (`notes`, `perceived_effort`, `distance_m`, `ascent_m`, `descent_m`). Please document it under the endpoint with an example of each, and say how the app removes a route it already sent (Remove route, design §8.6): `"route": null`, or a dedicated call. (A1 review, 2026-10-23) |
| R20 | **Splits: the index base and what a split covers.** The app numbers splits from 1 (the first kilometre is `index: 1`); please state the platform's convention with an example. Please confirm: `distance_m` is 1000 except for the last split, which may be partial with its real distance; a remainder under 50 m isn't sent as a split, so the splits can sum to up to 50 m less than the activity's `distance_m` (and `duration_sec` to less than `moving_sec`); `duration_sec` is moving time within the split, pauses excluded; `ascent_m` is null without elevation. (A3a, 2026-10-23) |
| R21 | **New `sport` and `origin` values, and manual sleep's `DELETE`.** (A2, 2026-10-26) (1) Please say whether `sport` and `origin` may gain values later. The app keeps an unknown `sport` exactly as received and sends it back on an edit, unless the user picks a sport; it shows an activity with an unknown `origin` read-only (no edit, no delete). If the platform ever needs older apps not to edit a new kind, a new `origin` value is the way. (2) `DELETE /v1/sleep/manual/{day}`: please confirm `404` means "nothing stored for that day" (the app then treats the night as deleted), as R12 asks for activities. (3) After a confirmed `PUT` or `DELETE` of either, the app waits for scoring of the day (and of the day an edit moved an activity from) through `GET /v1/me/sync` → `pending_days`, as R3 asks. Until the platform lists those days there, the wait ends at the first status answer that doesn't (after `expected_within_sec`, 30 s by default), so the refresh can still show the day's old strain. |
| R22 | **Writes during an account deletion.** (A2, 2026-10-26) While `DELETE /v1/me` is in progress for an account, please refuse `PUT`/`DELETE` on `/v1/activities/{id}` and `/v1/sleep/manual/{day}` for it (e.g. `409` or the deletion's own code). The app stops its uploader before it calls `DELETE /v1/me`, but a request already on the wire can still land after the data was deleted. |
| R23 | **Consent on activity and manual-sleep writes.** (A2, 2026-10-26) Please confirm that `PUT` and `DELETE` on `/v1/activities/{id}` and `/v1/sleep/manual/{day}` answer `403 consent_required` when the account's consent is to an older `privacy_policy_version`, as `POST /v1/sync` does (API.md, sync). The app holds these uploads until it knows the policy in force, but a cached version can be one bump behind, and then the platform's refusal is what keeps the item out. For `DELETE`, R25 (2) replaces this request: the app now sends deletes without a current consent. |
| R24 | **Announce a privacy-policy bump before it applies.** (P2, 2026-10-26; not blocking) **Why.** A new `privacy_policy_version` applies to `POST /v1/sync` at once. A phone that read `/v1/config` up to `ttl_sec` earlier still sends one page under the old consent before `403 consent_required` stops it. **(1) Announce the next version.** Please consider `privacy_policy_next_version` and `privacy_policy_effective_at` in `GET /v1/config` (null when nothing is scheduled), published at least `ttl_sec` ahead. The app would ask for consent ahead and hold uploads from `effective_at`. **(2) Tell the other phones about a withdrawal.** When an account's consent is withdrawn, please send the silent refresh push with the gate (e.g. `"gate": "consent_required"`), so the account's other phones hold without sending a page. |
| R25 | **Consent on Train writes; deletes without consent; training data received without it.** (P2, 2026-10-26) **Why.** The app treats training logs as health data (Art. 9): body weight, effort, notes, and their use in strain and recovery scoring. It holds `PUT /v1/sessions/{id}`, `POST /v1/sessions/{id}/complete` and `POST /v1/train/import` until the account has consented to the policy in force. **(1) Refuse writes without consent.** Please answer these with `403 consent_required` for a missing or outdated consent, as `POST /v1/sync` does. **(2) Accept deletes without consent.** The app sends DELETEs without a current consent (erasure, Art. 17); please accept them: `DELETE` on `/v1/sessions/{id}`, `/v1/activities/{id}` and `/v1/sleep/manual/{day}`, regardless of consent. Today the app records a `consent_required` answer to a `DELETE` as a refusal and keeps the delete queued. **(3) Check the data already received.** Please check whether training data was stored for accounts without a consent at the time, and say what happens to it. **(4) The import refuses as a whole.** For `POST /v1/train/import` (draft, C2), a missing or outdated consent is the whole request's `403 consent_required`, never a per-item `rejected` in `results`: the app holds a `403` and sends the job again once consent is there, but it lists a `rejected` item as not imported and sends it only on the user's Retry (I5 review, 2026-10-26). |
| R26 | **A refused body is never stored, and consent is checked before the body is read.** (P2, 2026-10-26) For every write that can answer `403 consent_required` or `invite_required` (`POST /v1/sync`, activities, manual sleep, Train, the import), please confirm two things: the gate is decided from the token before the body is read, decompressed or parsed; and a refused body is neither stored, queued nor logged. Then a refused page leaves no trace beyond the access-log line. |
| — | Naming only: API.md `Activity` is `SportActivity` in the app (ActivityKit owns `Activity`), and `strain_source: "none"` is `StrainSource.noSource` (a case called `none` would read as `Optional.none`). |

## Train (open, 2026-10-19)

The app now mirrors `API.md` → Train and its Swift block. Two divergences are
naming only: `Session` is `TrainSession` in the app, because Supabase's `Session`
is the auth session, and `Set` is `SessionSet` as in the mirror.

1. **Deleting a set while a session is in progress.** `PUT /v1/sessions/{id}`
   keeps the sets the body leaves out while `in_progress`, so a set deleted on the
   phone stays on the server until the session is completed. Completion then
   replaces the document whole, and its sets disappear. During the session it
   still counts in `/sessions` summaries, and in a 409 copy (the app drops it from
   its own merges).
   - **Proposal:** a tombstone, `"deleted": true` on the set, or
     `DELETE /v1/sessions/{id}/sets/{set_id}`.
   - **Same for exercises (2026-10-29).** The same merge keeps an *exercise* the body
     leaves out, and its sets with it. A user who removes an exercise, or replaces one
     before doing a set (ticket T1), leaves a server row that still counts at finish
     (a sets-less row also makes that exercise's next "Last time" empty). That
     contradicts Train #1 / `API.md`, which say completion replaces the document whole.
     The app can't observe this either; it rests on reading `train.Merge` (called at
     `backend/internal/store/train.go:498`).
   - **Proposal (extended):** exercise tombstones next to the set ones
     (`"deleted": true` on the exercise, or `DELETE /v1/sessions/{id}/exercises/{exercise_id}`),
     and on completion the documented behaviour: the body is the whole document, so
     rows it leaves out are dropped.
2. **A paused enrolment in `GET /v1/plans`.** `active` is "the active enrolment,
   or `null`", so after `DELETE /v1/plans/enrollment` the app can't tell which plan
   was paused. It remembers the plan id locally to offer Resume, which re-enrols
   via `POST /v1/plans/{id}/enroll`. A second phone, or a reinstall, loses that.
   - **Proposal:** return the paused enrolment too, e.g. as `active` with
     `status: "paused"`, or a separate `paused: Enrollment?`.
   - **Nocturne PR 6 B (2026-11-19):** `GET /v1/plans` should return the paused enrolment with `paused_at`, its week and
     its next day, so Plans' paused tile can say "since Nov 3" and "Next: Upper A · week 6"; until then it says only
     "Resume continues where you stopped."
3. **Workouts RYFT writes to Apple Health (opt-in, 2026-10-21).** With "Save strength
   workouts to Apple Health" on, the app writes one `HKWorkout` per completed session
   (`traditional_strength_training`, the session's start and end, brand "RYFT",
   `HKMetadataKeyExternalUUID` = the session id). Not when a strength workout from the
   watch or another app covers at least half of the session, and it deletes its own when
   one arrives later. The sync **skips** RYFT's own workouts (by source bundle), so the
   platform keeps attaching the load as `API.md` → sessions describes.
   - **Please confirm** that skipping is what you want. The alternative is to send them and
     have the platform link a workout to its session by `session_id` (the external UUID)
     instead of creating a `ryft-session` workout. Then a second phone would see it as the
     session's too.
4. **`last_time` per occurrence when a day holds an exercise more than once.** (P2, 2026-10-29;
   beta feedback round 2 §4, T4) **Why.** `PlanTarget.last_time` is built per `exercise_id`
   (`LastWorkingSets`, called once per plan exercise in `GET /v1/plans/today`): every completed
   working set of that exercise in the newest completed session, ordered by the session exercise's
   position, then `set_index`. If a day has the same exercise on two rows (synthetic example: "Face
   pull" twice, 3 sets each), and the last session logged it twice, both rows get the same 6 sets.
   The card then shows the joint list (cut at five) and the ghost values of the second row come
   from the first row's sets. Same-exercise rows are legal in the plan builder and arise from
   imports too.
   - **What.** No new field, only the content of `last_time`. For plan exercises that share an
     `exercise_id` in the day, the k-th plan row (by `position`) gets the working sets of the k-th
     `session_exercise` of that exercise in the last session (by position). If the last session's
     `session_exercise` carries the same `plan_exercise_id` as the row, prefer that one. If the
     session has fewer occurrences than the day has rows, the rows past the last occurrence get
     the last occurrence (or `[]`, your choice; please say which in API.md). A day with the
     exercise once is unchanged. Please also document the order of `last_time` in API.md (today
     `ORDER BY position, set_index` in `LastWorkingSets`, an implementation detail the app relies on).
   - **Screens.** Train: the session card's "Last time" line and its ghost values (from a plan
     day); the plan day preview.
   - **App stop-gap (branch `fix/train-last-time-occurrence`).** The app splits the concatenated
     list where `set_index` stops increasing, and gives the k-th row of the exercise the k-th run,
     only when the number of runs equals the number of rows; otherwise it keeps the joint list.
     Limit: it is a heuristic. `last_time` keeps only completed working sets, so an occurrence that
     starts with an unchecked or warm-up set after a short occurrence continues the previous run
     (the two merge, and the app falls back to the joint list); an occurrence with no working sets
     disappears; a duplicate `set_index` after a merge splits a run; and it cannot use
     `plan_exercise_id`. It is a no-op once you ship this: each row then gets one run.
   - **Old clients.** Unchanged: they read `last_time` as before, and for a day with the exercise
     once the content is identical.
5. **Question, not a request: can an import move an untouched session row to another
   `exercise_id`?** (2026-10-29) A future "re-map imported exercises" repair would need an
   imported session's exercise rows to point to another exercise (a wrong match on import, e.g.
   two source rows on one RYFT exercise). A resend of the same file today yields ids derived per
   account and key, so we expect `unchanged` or, if the app touched the session, `newer_on_server`.
   - **Question.** If a `POST /v1/train/import` item has the same session id but a changed
     `exercise_id` on one or more rows, and the session is untouched since the import (no
     `PUT`/edit by the app), does the server return `updated` and move the rows? Or is
     `unchanged`/`newer_on_server` the answer regardless? If it is not possible, is there a
     better way you would offer (a re-map endpoint, or deleting the imported sessions and
     importing them again)?
   - **Why we ask now.** To decide whether the repair is worth a design. Nothing in the app
     depends on it yet.

6. **Progression fallback counts an unlinked exercise twice (needed, P2, 2026-10-29).**
   `PlanExerciseAttempts` counts a session exercise with `plan_exercise_id: null` as an
   attempt for every plan exercise of the session's plan day with the same
   `exercise_id` (`backend/internal/store/train.go:848`). When a user replaces planned
   exercise A by B mid-session and B is also planned that day, the app sends one B row
   linked to B's plan exercise and one B row with `plan_exercise_id: null` on the same
   `plan_day_id`. Both count for B, so `NextTargetKG`
   (`backend/internal/scoring/strength.go:476`) sees two attempts from one session and
   can step up, or deload, twice. Which one of the two it counts first is arbitrary.
   The app can't observe progression itself; this request rests on reading the platform
   code at the lines above.
   - **Proposal:** the fallback applies only when no exercise of the same session names
     that plan exercise. Sessions without links (older apps, unmapped imports) keep
     today's behaviour.
   - **Screens affected:** Train > Today and the plan's next targets, after a replaced
     exercise.
7. **A movement pattern on `Exercise` (nice to have, 2026-10-29).** For "Similar" in the
   replace sheet. Muscles alone can't tell a press from a fly. Until then the app ranks
   by muscles, load type and kind (`Ryft/Train/ExerciseSimilarity.swift`).
   - **Proposal:** `movement_pattern` (string?, **open** like `equipment`, the app must
     tolerate unknown values), e.g. `horizontal_press`, `incline_press`,
     `vertical_press`, `horizontal_pull`, `vertical_pull`, `squat`, `hinge`, `lunge`,
     `fly`, `curl`, `triceps_extension`, `raise`, `carry`. Set on built-ins, optional on
     `POST /v1/exercises`. The app ranks same-pattern exercises first and falls back to
     muscles.
   - **Screens affected:** the replace-exercise sheet in an active session.

## Focused session (open, 2026-11-04)

1. **Which session `last_time` came from.** The workout screen's last-time card heads its table with the date and the
   session's title ("Tue 3 Nov · Upper"). `PlanTarget.last_time` is `[Set]`, so the app has no title, and only a date
   when `completed_at` is set.
   - **Proposal:** add `PlanTarget.last_time_session`: `{ "id": "…", "title": "Upper", "started_at": "…" }`, or `null`
     with an empty `last_time`. The same on whatever serves a single exercise's last time, for exercises added or
     replaced during a session.
   - **Until then:** the card shows the date from `completed_at`, and a plain "Last time" without one. Nothing waits on
     this.

## Charts and gauges (open, 2026-10-19)

The Today / chart redesign asked for fields `API.md` doesn't have. The app doesn't
invent them; these are the stand-ins until the platform serves them.

1. **Strain band on the score: `DailyScore.strain_band`.** A string (`light`,
   `moderate`, `high`, `all_out`) from the platform's own thresholds. Until then the app
   derives the band from `strain` at 10 / 14 / 18 (`MetricSpec.strainBand`).
2. **Readiness → recommended strain range per day: `DailyScore.strain_target_lo` /
   `strain_target_hi`.** Checked 2026-10-30 (plattform 7f0f8db): `API.md` and `SCORING.md`
   have no per-day strain recommendation.
   - **Why:** the readiness bands already tell people what to do with the day, in the
     `MORNING_SCORE_BODY_*` push copy: "a good day to push" for `balanced`, "Keep the
     load moderate today" for `strained`, "Take it easy today" for `depleted`. A full
     outer orbit is strain 21, which is all-out rather than good, so the Today gauge
     needs the range to show what today's budget is. The app won't invent the weights
     that turn a readiness into a range.
   - **Proposed shape:** two nullable numbers on `DailyScore`, on the 0–21 strain scale
     with one decimal, `strain_target_lo ≤ strain_target_hi`. Both `null` when there is
     no readiness or the `state` is `calibrating`; both set or both `null`.
   - **Screens:** the Today `OrbitGauge` (the band on the outer track, and the arc
     colour past the upper end; built and hidden) and the Strain tab's `MetricGauge`
     target arc (built, empty).
   - **How the app picks it up:** decode and a fixture test, then one mapping line into
     `OrbitGaugeValues.strainBand`. Until then the band stays hidden.
3. **Baseline spread: σ for HRV and resting HR.** For example `hrv_baseline_sd_ms` /
   `rhr_baseline_sd` on `DailyScore`, and `baseline_sd` on `GET /v1/trends` for `hrv`
   and `rhr`: the standard deviation over the same 30 days as the baseline. The
   personal-range bands would then be baseline ± σ. Until then they use the 30-day
   trend's `min` / `max` (Insights), and `RangeBar` shades the inter-quartile range of
   the 30-day points.
4. **Respiratory rate and SpO₂ trends.** `GET /v1/trends?metric=resp_rate|spo2`, so
   `RangeBar` can show them against a personal range like HRV and resting HR.
   `DailyScore` already has today's values.

## Sync and performance (open, 2026-10-21)

From `CLAUDE_FOLLOWUP_SYNC_PERFORMANCE.md` §5. The app side of each is built and waits
for the platform; nothing here is sent before the platform says it takes it.

1. **`Content-Encoding: gzip` on `POST /v1/sync`.** A page of 10 000 samples is ~2 MB of
   JSON that repeats `"type"`, `"unit"`, `"source"` in every record; gzip makes it about
   a tenth (measured in `SyncGzipTests`: more than 8×).
   - **Proposal:** ingest accepts `Content-Encoding: gzip` (and still plain JSON), applies
     the 32 MiB limit to the decompressed body, and answers `415` for an encoding it
     doesn't take.
   - **How the app learns it:** the flag `sync.gzip` in `GET /v1/config` (flags are open
     keys; the app's compiled default is off). The app gzips while it's on and falls back
     to plain JSON for the rest of a sync on a `400` or `415`.
2. **HealthKit UUIDs, so deletions can reach the platform.** Samples and sleep segments go
   up without the HealthKit UUID (workouts already use it as `id`), so a record deleted in
   Apple Health, or rewritten by a watch app, stays on the platform. The app now collects
   the anchored reads' `deletedObjects` per account (bounded) and keeps them for this.
   - **Confirmed bug, 2026-10-27, now the priority of this section.** A Garmin run that Apple Health holds once
     (checked by the user) shows 7 times in My Day: 6 on 2026-10-20, 7 a week later. The day reads "7 activities ·
     63.3 km". Garmin Connect rewrites its workouts in Apple Health under a new UUID and deletes the old one. The
     app uploads each new UUID as a new workout, and the deleted copies stay on the platform. My Day already shows
     one row per workout id, so these are 7 distinct ids from the platform.
   - **Also needed:** a one-off cleanup of the copies uploaded before the app began collecting `deletedObjects`
     (e.g. same user, source, activity type, start and end), since the app can't name those ids.
   - **Proposal:** `Sample.id` and `SleepSegment.id` (uuid?, the HealthKit sample's UUID;
     records without one keep today's uniqueness), and on `SyncRequest`
     `deleted: [{"kind": "sample" | "sleep" | "workout", "id": uuid}]`. The platform
     removes what it has under those ids (unknown ids are fine, counted in
     `ignored.*.unknown_id`) and queues the days for rescoring.
   - **(New 2026-10-31) Why a flag is needed.** Ingest decodes with `DisallowUnknownFields`
     (`backend/internal/httpx/httpx.go:143`; `API.md` Conventions: "Request bodies reject unknown fields (`400`)"). A
     `deleted` key or a record `id` sent before the ingest deploy is live would answer `400` for every page, and a `400`
     isn't retried, so every sync would fail on the same page.
   - **How the app learns it:** the flag `sync.deletions` in `GET /v1/config` (an open key; the app's compiled default
     is off). Please add it, off, and turn it on in an environment only once the ingest deploy that takes `deleted` and
     the record `id`s is live there. Ingest should take the fields whatever the flag says (the flag only tells the app
     when to send them). While it's on, the app sends `Sample.id`, `SleepSegment.id` and `SyncRequest.deleted`. On a
     `400` to a request that carries them, it sends that request once more without them and uses the old shape for the
     rest of that sync. Please also: list the flag in API.md → `GET /v1/config` → Shipped with; include the days a
     deletion touched in `days_touched` / `scoring.queued_days`; and fill `hk_id` on a stored row that has none when a
     record with an `id` matches it on the natural key, so rows stored before ids existed become deletable.
   - **Also:** confirm the 10 s cache on `GET /v1/me/sync`, or invalidate it on ingest and scoring, so the app's
     scoring wait doesn't read a stale answer after a deletion.
   - **The orphan gap.** A record the first sync's recent window uploaded and Apple Health deleted before the first
     anchored read is never reported (that read starts without an anchor too). The workout fold (Q2) covers workouts;
     sleep segments from one source could double. Please say whether Q2's fold or a sleep equivalent covers it.
   - **What the app does meanwhile.** The deletion code lands only after the changelog entry "Deletions and HealthKit
     ids" and sends the new fields only while `sync.deletions` is on.
3. **Pre-aggregated high-volume samples.** An Apple Watch writes steps and active energy
   in tiny samples (tens of thousands a day). Scoring takes steps from one source per hour
   and sums energy per day (`SCORING.md`), so per-source hourly sums carry the same
   information at a fraction of the size.
   - **Proposal:** `Sample.agg` (`"sum"`) and `Sample.bucket` (`"PT1H"`), with `start` /
     `end` the hour, `value` the hour's sum for that `source`. The app re-reads the last
     48 hours on each sync (`HKStatisticsCollectionQuery`, `.separateBySource`), so a
     bucket's value grows: the platform keeps the latest value per `(type, start, source)`.
   - **Question for scoring:** are 1-minute heart-rate averages outside workouts good
     enough for TRIMP? If yes, the same shape with `agg: "avg"`, `bucket: "PT1M"`.
     Please decide and document it in `SCORING.md`; until then the app sends raw samples.
4. **The in-between states on Today** (import card, pending gauge, watch-sync hint) need
   nothing new: `GET /v1/me/sync` (`today.state`, `pending_days`, `expected_within_sec`,
   `latest`) and HealthKit's own counts are enough. If a reinstalled phone should show
   what the platform already holds per category, `SyncStatus.counts` (records per
   `SourceKind`) would do; not requested yet.
5. **(New 2026-11-04) Which account a silent scoring push is for.** The refresh push carries only the day (`{"ryft":
   {"kind": "refresh", "day": "2026-10-19"}}`). APNs can deliver it late, so a push for account A can arrive after a
   direct change to account B on the same phone, and the app can't tell. It then takes that day as scored for B: no data
   of A's, but it can hold back B's "being scored" until a later status read (ADR 0013, "A delayed push from another
   account").
   - **Proposal:** an additive `ryft.account` on the `refresh` push, the id the app knows as `User.id`. If that id
     shouldn't pass through APNs, an opaque per-account value that `GET /v1/me` also returns does the same job.
   - **What the app does with it:** drops a push whose `account` isn't the signed-in one, and treats a push without it
     as today, so old and new payloads work during a rollout.

## Universal links: the AASA (open, 2026-10-20)

1. **`applinks` for the app's paths.** `https://ryftlab.de/.well-known/apple-app-site-association`
   lists `applinks` only for `/auth/*` (OPERATIONS.md → Apex site). The app parses
   these paths with one `AppRoute` parser, for links, push `ryft.url`s and insights:
   - `/day/*`
   - `/sleep/*` (also `/sleep/plan`)
   - `/insights/*` (also `/insights/behaviors`)
   - `/train/sessions/*` and `/train/session/*` (the push table's form)
   - `/train/exercises/*`
   - `/train/plan/*`
   - `/train/history`
   - `/invite/*` (`ryft://invite/<code>` fills in the invite step; added 2026-10-21)

   **App ID:** `M77SKHKG63.dev.timkrebs.ryft` (team `M77SKHKG63`, bundle
   `dev.timkrebs.ryft`).

   **Proposal:** one `applinks.details` entry with that `appID` and the components
   above next to `/auth/*`, served as `application/json` with no redirect.
   Optionally, a small "Open in RYFT" page at each path for phones without the app.

   **Until then:** the app has no `associated-domains` entitlement at all; an empty array made iOS refuse to launch it.
   `https://` links open in Safari. `ryft://…` links and notification taps (the app
   reads `ryft.url` itself) work today. Once the AASA is live, the app adds
   `applinks:ryftlab.de` in Xcode (Signing & Capabilities); no code change is needed.

## Bedtime & wake (open, 2026-10-21)

The app plans tonight with `GET /v1/sleep/plan?wake=HH:MM` and keeps the rest on the phone,
behind `sleep.planner`.

1. **The sleep schedule on the account.** Per weekday wake times (Monday first, `HH:MM`),
   the goal (`100`, `85` or `70`, i.e. which of `bedtime_100/85/70`), the wind-down
   (15, 30, 45 or 60 min) and whether the reminder and the alarm are on. Today it lives in
   `UserDefaults` per account, so a second phone or a reinstall starts without it.
   - **Proposal:** `User.sleep_schedule: SleepSchedule?` and `PATCH /v1/me`
     (`sleep_schedule`), e.g.
     `{ "wake": ["06:30","06:30","06:30","06:30","06:30","08:00","08:00"], "goal": 85, "wind_down_min": 30, "reminder": true, "alarm": false }`.
2. **Planned vs actual.** The morning shows "Planned 22:41–06:30 · actual 23:12–06:28". The
   app keeps the planned bedtime per night (the last 14) on the phone, frozen once that
   bedtime passes (after midnight `strain_topup` starts again from zero).
   - **Proposal:** the platform keeps what it planned per night, e.g. `SleepDetail.planned:
     { bed, wake, goal }?`, filled from the last plan asked for before the planned bedtime
     (or from the schedule in 1).
3. **A server-sent `BEDTIME` push.** The reminder is local: it moves when the app plans
   again (after syncs that touch today and in the evening refresh), and later nights use
   tonight's time in bed. A strain that arrives while the app sleeps doesn't move it.
   - **Proposal (optional):** with 1 in place, a `BEDTIME` category in the push table, sent
     `wind_down_min` before the planned bedtime when it moved by 10 minutes or more. The
     app would then drop its local reminder for that night.
4. **Which night `wake` means.** `wake=HH:MM` resolves to the next time it occurs. On a
   morning when tomorrow's wake time is later than now (Friday 07:30 with Saturday at
   08:00) the app needs tomorrow's 08:00 but gets today's. It moves the bedtimes by that
   day, which holds because the need is tonight's either way and the bedtimes are
   `wake − share · in_bed_min`. When `users.tz` isn't the phone's time zone (travel), the
   answer is for another time zone and the app shows no plan.
   - **Proposal:** `GET /v1/sleep/plan?wake=HH:MM&day=YYYY-MM-DD` (the wake's day), and
     optionally `tz=` (IANA) to plan in the phone's time zone.

## Tracker setup (open, 2026-10-22)

From TestFlight feedback on 1.0.0 (`20261021.141128`, the same tester as Refresh resilience §1): "The Baseline counter is
not moving after 1 day." The tester wears a Garmin. App brief: `CLAUDE_FOLLOWUP_TRACKER_SETUP.md`; platform brief:
`../plattform/CLAUDE_FOLLOWUP_BASELINE_WITHOUT_HRV.md`. The vendor facts below are from
`docs/work/2026-10-22-tracker-setup/trackers-research.md`, checked 2026-10-22.

1. **Count baseline nights from resting heart rate, as the platform brief plans. That is enough for Garmin, which does
   write resting heart rate.** *(Corrected 2026-10-22 after a check on a real iPhone. The first version of this
   request said Garmin writes none.)*
   - **What the device shows.** On the user's iPhone 16 Pro (iOS 27.0.1), Apple Health has **daily resting-heart-rate
     samples from Garmin Connect, stamped 00:00**, plus heart rate, sleep with stages, steps and workouts. There is **no
     HRV**, no respiration and no SpO₂.
     - Garmin's FAQ omits resting heart rate from its list
       (<https://support.garmin.com/en-US/?faq=lK5FPB9iPF5PXFkIpFlFPA>), but the device data beats the FAQ.
     - So `rhrBase.N` fills for Garmin users and only `lnHRVBase.N` stays 0. The brief's change (baseline nights from
       resting HR; HRV counted on its own as `hrv_baseline_days`; calibrating only on HRV when there is an HRV source)
       gets this tester to 7/7.
   - **Answered in part, 2026-10-22.** API.md now has `DailyScore.calibrating_reason` (`short_history` | `no_hrv` |
     `no_rhr`), `baseline_hrv_days` and `baseline_rhr_days` (`baseline_days = min(...)`), see
     [`calibrating_reason`](../../plattform/docs/API.md#calibrating_reason). The app mirrors them in `Models.swift`
     (`DailyScore.calibratingReason`, `baselineHrvDays`, `baselineRhrDays`). These names replace the draft's
     `hrv_baseline_days`. **Still open, as a smaller request:** `recovery_inputs` (which inputs Recovery actually used,
     e.g. `rhr_source`), which the Insights sentence needs. It was not provided and the app invents nothing for it.
   - **Daily samples stamped 00:00.** Garmin's resting HR is one value per calendar day, not a night measurement. Please
     check that `e.last(… SampleRestingHR, dayStart, dayEnd)` (`compute.go:166`) attributes it to the intended day.
   - **A fallback, lower priority.** Oura's export list has no HRV and no resting HR
     (<https://support.ouraring.com/hc/en-us/articles/360025438734-Apple-Health-Integration>; not yet checked on a device).
     For trackers that really write no resting HR, derive a night's resting HR from heart-rate samples in the main sleep
     (method chosen by the scoring-scientist, documented in `SCORING.md`), and say so in `recovery_inputs` (e.g.
     `rhr_source: "tracker" | "derived"`). Apple Watch numbers must not change.
   - **Also:** build the planned Insights sentence "Recovery uses resting heart rate, sleep and breathing rate" from the
     actual inputs. Garmin shares no breathing rate.
2. **`User.trackers: [string]` via `PATCH /v1/me`:** what the user says they wear, the ids from `trackers.json`
   (`apple_watch`, `garmin`, `oura`, …, `other`, `iphone`), validated against a closed set. Shown in
   `GET /v1/admin/users` and `beta_report.sh`. The app stores the choice locally until this exists.
3. **Serve `https://ryftlab.de/trackers.json`** from `web/` (`web/content/trackers/`), cached with an `ETag`. The
   draft content and its schema are in `docs/work/2026-10-22-tracker-setup/trackers.draft.json` and
   `trackers-research.md` (en; de follows). Every entry carries `help_url` and `checked`. Optionally render
   `/setup/<tracker>` pages from the same file. The brand rule applies.
   - **(New 2026-10-31)** The app's catalog schema gains an optional `sync` text per tracker (en + de, plain text under
     ADR 0002's rules), filled in the bundled copy. The served `trackers.json` should carry it when the web side
     publishes the file. URL schemes are compiled in the app and never served (ADR 0012).
     - **The served file must use a `version` later than `2026-10-31.1` and carry `sync`.** The app keeps the newest
       valid copy (ADR 0002 rule 4, "Versions"): a served file at that version or older is outranked by the bundled
       copy and never used, and a newer one without `sync` silently drops the sentences from Today's hint.
4. **Supersedes Refresh resilience §2** (`calibrating_reason`). Done on 2026-10-22: `calibrating_reason`,
   `baseline_hrv_days` and `baseline_rhr_days` are in `API.md`; only `recovery_inputs` stays open (§1).

5. **(New 2026-10-23) A Garmin account never leaves calibrating.**
   - **What happens.** The published contract keeps `calibrating = min(H, R) < 7`. A source that writes no HRV (Garmin, verified
     on a device) gives `no_hrv` with H = 0 forever. So `state` stays `calibrating` for good: no band, and no "vs 7 d" delta
     on Today. That holds even though the account's resting-HR and sleep baselines are personal after 7 nights.
   - **Why it matters.** The brief that started this (§1, "gets this tester to 7/7") isn't met. The app now explains the
     state honestly (design.md §7 rev. 2), but it can't end it.
   - **Ask.** On a `no_hrv` row with R ≥ 7, end calibration (`calibrating: false`, `state` banded from readiness), with
     `calibrating_reason` kept or a new field saying HRV is absent. If that's not the plan, document why `no_hrv` must stay
     calibrating, so the app copy can say so.

6. **(New 2026-10-29, priority: medium) Calibration: `no_hrv` before 7 days of data when no source has ever delivered HRV.**
   - **Why.** `no_hrv` needs `W >= 7` (API.md, `calibrating_reason`, rule 3). Before that, an account whose watch never writes
     HRV to Apple Health (e.g. a Garmin, whose app does not share HRV) gets `short_history` with H = 0 for the whole first
     week, and the app can't tell "HRV will come" from "HRV never comes". Seen in the beta with a Garmin: weeks of scored days without any HRV.
     Screens affected: Today (the baseline counter and the learning note), the Today widget.
   - **What (ask).** Decide `no_hrv` (or a new hint) earlier when the account has never received any HRV sample from any
     source, e.g. after N >= 3 days with data, H = 0 and no HRV on the day. The platform picks the rule and documents it in
     `calibrating_reason`. `calibrating_reason` is a closed enum, so a new value needs /v2; a hint would be a new optional
     field (e.g. a bool on `DailyScore`). Reusing `no_hrv` needs no new shape.
   - **What the app does meanwhile.**
     - It counts the filling signal (resting HR, n of 7) with a note.
     - It shows the "no HRV" state (N1) at once when the user's tracker setup says the source doesn't share HRV.
     - Otherwise it still shows "0 of 7" when both counts are 0 and the day has neither signal.
   - **Old clients.** An earlier `no_hrv` makes them show N1 earlier, which is correct. A new optional field is ignored.

**Corrections to the evidence commands in the brief (from the debugger, T0):**
- `scripts/user.sh <id>` prints `with HRV N` (`days_with_hrv_14d`) and the newest record per kind, not
  `User.sources`. Use `scripts/beta_report.sh` for source kinds.
- No operator route serves `GET /v1/days` for another user. Use the read-only SQL in
  `docs/work/2026-10-22-tracker-setup/t0.md`.
- The kind `hr` also covers resting HR, so the sources alone can't prove resting HR arrives.

## Refresh resilience (open, 2026-10-21)

From TestFlight feedback on 1.0.0 (`20261021.141128`). The account has about 90 days of history. Today showed
"Baselines · 0 of 7 nights" beside a scored day (recovery 75, readiness 80, strain 0.9). The app now decides
Today from its own history (`TodayPresentation`, `docs/work/2026-10-21-refresh-resilience/design.md` §7), but the
platform's row is the root of it (`STATUS.md` → Incidents).

1. **`calibrating: true, baseline_days: 0` on a scored day for an account with history.** Reporter: user
   `<short id>` (to fill in from `scripts/user.sh`). Today, 2026-10-21: `calibrating: true`, `baseline_days: 0`,
   `recovery: 75`, `readiness: 80`, with ~90 days of history. `compute.go` takes
   `baseline_days = min(N_lnHRV, N_rhr)` over the 30 scored days before, and migration 0006 defaulted the column to
   0 "until rescored". Either today was scored before the days before it (backfill order, or the account
   merge/rescore), or the account has no HRV/RHR nights at all.
   - **Ask:** check the reporter's rows (`calibrating`, `baseline_days`, `computed_at`, `hrv_ms`, `rhr`,
     `hrv_baseline_ms`, `rhr_baseline` from 2026-07-24 to 2026-10-21). If the earlier rows have their baselines, rescore
     oldest-first after a merge or backfill, so no day is scored before the 30 days it depends on. Rescore every row
     still at the 0006 default.
2. **Superseded 2026-10-22 (answered by API.md: `calibrating_reason`, `baseline_hrv_days`, `baseline_rhr_days`; see
   Tracker setup §1 and §4).** Why a day is calibrating. Today the app can't tell "history is short" from "no HRV or resting HR at
   night" (phone-only, or a watch that doesn't write HRV to Apple Health). The second never ends by waiting.
   - **Proposal:** `DailyScore.calibrating_reason: "short_history" | "no_hrv" | "no_rhr" | null`, and optionally
     `baseline_hrv_days` / `baseline_rhr_days` (the two N's whose minimum is `baseline_days`). Until then the app
     infers it from the history it has (nights with `hrv_ms` and `rhr`).
3. **"This app is too old."** There's no signal for it, so the app can't tell a user to update.
   - **Proposal:** `426` with `code: "app_update_required"` on any `/v1/*` route for builds below a minimum, and/or
     `GET /v1/config` → `min_build` (the build number as a string, compared numerically). The app has the card
     ready and reserved (`FailureKind.appTooOld`).
4. **An idempotency key for `POST /v1/feedback`.** The app queues a report offline and resends it after a timeout or a
   lost connection. If the platform had already stored it, the user's report arrives twice and uses up 2 of the 10 a day.
   - **Proposal:** accept an optional `Idempotency-Key` header (or `client_id` in the body; the app sends the queued
     report's UUID) and answer `204` without storing again when it has seen the key in the last 24 h.

## Resolved by API.md (2026-10-19)

- `PlanSummary` and `SessionSummary` are their own shapes. They are mirrored.
- Pausing is `DELETE /v1/plans/enrollment`. Resuming is enrolling in the same
  plan again (`200`, it continues where it stopped). There is no PATCH and no
  "leave".
- A `409` on `PUT /v1/sessions/{id}` carries the server's `Session`.
- `…/complete` returns the `Session` with `prs`, and takes `ended_at`. The app
  sends it when replaying from the offline queue.
- `status: completed` on `PUT` only for an already completed session. The app now
  PUTs a session finished offline as `in_progress` until `…/complete` succeeds.
- `ExerciseHistory.sessions[].date` is a day (`YYYY-MM-DD`), with `started_at`
  alongside.
- `Workout.session_id` and `Workout.muscular_load`.
- **"load" on the Today card:** `Session.strain` is "the muscular load alone on
  the strain scale". The card shows that ("Done · load 10.6"). The summary shows
  `muscular_trimp` as *Muscular load* and `strain` as *Strain*.

## Sleep stage totals and unstaged sleep (RFT-173 F-44)

Does the `stages` response omit minutes classified only as `asleep`? API.md:2665 describes named-stage percentages as a
share of staged sleep. Please document whether named-stage minutes can sum to less than `total_min` and whether unstaged
minutes are served separately. The app shows any positive remainder as Asleep.

## Days without meals in the nutrition summary (RFT-173 F-46)

For `GET /v1/nutrition/summary`, please document whether days without meals are omitted or returned with complete zero
totals. The app shows an absent day as unknown and a served complete zero as zero.

## Erasing a sticker while hydration is off (open, 2026-12-11)

A tester deletes a sticker offline. Another device edits it before the deletion syncs, then hydration is turned off for the account.
The tester can confirm **Delete anyway**, but the phone cannot get the revision it needs to finish.

Please either allow a deletion-scoped `GET /v1/hydration/tags/{id}` for the caller’s own tag while hydration is off,
or let an explicitly confirmed `DELETE` use the latest revision, for example by omitting the revision or supplying a force option.

The hydration contract in `docs/API.md` (`feat/hydration`, `c82a734a`) applies the beta gate to both routes and returns a bare 404
for flag-off reads (lines 6512–6513). An unknown or deleted tag gives the same 404 (6535–6537). DELETE works with the flag off (6516),
but requires a revision and returns `409 revision_conflict` for a stale one (6631–6635).

## Direction onboarding goals (open, 2026-12-15)

Frame 132:795 offers Get fitter, Prepare for an event, and Sleep and recover better.
The five writable `PATCH /v1/me` goals cover Build strength and Stay healthy directly.
Define goal values and recommendation behavior for the other three choices before
the app enables them. Connected (132:1154) also draws counts of nights, workouts
and heart-rate days. `GET /v1/me/sync` supplies the latest receipt by kind, so
Direction shows those receipts. A count would need a defined time window and
source scope in the sync contract.

## Direction Today (open, 2026-12-15)

1. **Strain as a percent of target (frame 116:494).** `daily_scores.strain` and
   `strain_target.min/max` use the 0–21 strain scale (`API.md:3339,3376`).
   The frame calls for a percentage of a target and a target band expressed in
   percentages. Define the denominator and the percentage conversion, including
   what to show when there is no target. Today shows the served strain and any
   applicable target range on the 0–21 scale.
2. **Goal-to-focus mapping (G1).** `GET /v1/me` gives the selected `goal`.
   Define which metrics each goal selects, or return recommended focus metrics
   with their rationale. Today can show measured HRV independently of the goal.

## 2026-12-26 · Training plan import and Pli

The generic single-week CSV stays local. The app uses the existing exercise library, custom exercise queue,
plan PUT and separate enrollment. The local matching namespace is never a train/import source. Alpha Progression
keeps its existing history importer. Please clarify how to represent an unweighted goal for a loaded movement.
Until then the user must enter a supported target. No default weight is inferred.

The current Plus contract has no explicit access mapping or service for the following operations.

- Resolve multiple ambiguous exercises with reasons and independently selectable changes.
- Suggest replacements with equipment requirements and explicit target and set changes.
- Propose a personal week from a confirmed goal, equipment selection and days.
- Revise an existing week with a diff against the specific user-approved plan revision.

Please confirm separate rollout, entitlement, server authorization, consent and processing requirements for
each operation before sales. Specify idempotency, cancellation, version conflicts, expiry, retryable failures
and request limits. Return only eligible exercise references or unresolved choices, validated rep ranges, targets,
rest, position and a short explanation. The client must reject stale or cross-account results and unknown or
archived references. Applying an edit, saving and activating require separate user decisions.

Keep raw files, filenames and unrelated history on device. Treat cell text as untrusted data. Specify whether
sending private exercise names is permitted and the consent required. No reuse of a chat or photo entitlement.
The existing StoreKit offer and account-confirmed Plus access are prerequisites to continuing a paid request.
A cancelled, pending or failed transaction must leave the local draft intact.
