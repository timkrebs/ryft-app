# Analytics for the beta: why nothing arrives, and the new events

Brief: ios-lead, 2026-12-08 (owner approved 2026-12-08). One PR: `analytics/beta-events`.

## 1. Diagnosis: why no event arrived

The gate for a TestFlight Release build of an opted-in account with `analytics.enabled` at 100 %:

| step | result |
|---|---|
| config destination (`analytics.host`, `project_key`) | passes when the platform serves `https://eu.i.posthog.com` and a `phc_` key. The platform sends `analytics: null` when its key secret is empty, which blocks by design. |
| opt-in record | passes: `setOptIn` writes and `optIn` reads `analytics.answer.<session UUID>` |
| demo mode | passes (device default off; on blocks by design) |
| consent-withdrawal hold | passes with no withdrawal; a hold blocks every event by design |
| policy-version checks | blocks only the listed events, by design; the others pass |
| `AnalyticsSDKSettings.required` | passes: every 3.98.2 getter reads back what `configuration(for:)` set, so Release starts |
| `beforeSend` | passes: it keeps `distinct_id` (a top-level field), `$lib` and the catalogue's keys |
| flushing | **was the blocker**: posthog-ios 3.98.2 posts every batch to `https://eu.i.posthog.com/batch?` (an empty query). Up to #179, `PostHogFence` required no query at all, so it cancelled every upload, `Application Opened` included. |

**Cause: a bug, already fixed** by #179 (`8b9fed2a`, merged 2026-12-03, with regression tests in `PostHogSinkTests`).
Nightly TestFlight builds from 2026-12-02 to 12-05 failed, so the newest build with the old fence (2026-11-30,
`d5385c1d`) stayed current until the 2026-12-06 build (`b514a940`). Every later build has the fix. No code change in
this PR. Not verified on a device or in PostHog: in this run the PostHog MCP needed an approval nobody could give, and
no iPhone was attached.

## 2. Tickets

| # | ticket | owner | acceptance |
|---|---|---|---|
| T1 | `AnalyticsSmallCount` bucket (`0`, `1`, `2-3`, `4+`), and `-` allowed in token values | Codex | boundaries pinned; `2-3` safe, email/space/upper/`.`/`/` still unsafe |
| T2 | `meal_photo`, `hydration_action`, `coach_action`, `notification_opened` in `AnalyticsEvent` and `AnalyticsCatalog`; `meal_photo` step-shaped keys | Codex | catalogue == `everyCase`; wrong shapes refused by `check` and `sanitized` |
| T3 | `namingPolicyVersions`: the four + `recovery_checkin`, `plus`, `onboarding_step_result` = `["2026-12-17"]` | Codex | delivered on 2026-12-17/2026-12-17, dropped on 2026-12-08 |
| T4 | call sites: photo log, hydration card, stickers, Quick log, coach brief rows, notification taps, new `screen_viewed` values | Codex | one call-site test per event |
| T5 | `docs/ANALYTICS.md`: event table, dashboards, gate paragraph | Codex | reviewed by lead |
| T6 | tests run on iOS 27.2, one worker; `make lint` | lead | green |

Don't touch: `Seams.swift`, crash reporting (parallel PR `beta/defaults-on`).

## Decisions

- **`-` in token values.** The fixed spec's buckets `2-3` and `4+` need a hyphen, which `isUnsafeValue` refused. A
  hyphen can't carry an email, a name or a number with units, so the character set grows by `-` alone, rather than the
  spec being renamed to `2_3`.
- **`meal_photo` keys by step** are enforced in the type (`AnalyticsMealPhotoStep`) and again in the catalogue, so the
  sink's `beforeSend` refuses a wrong shape too.
- **Unknown notification category → no event**, not `other`: the list stays the app's fixed categories.

## Risks / open

- PR #345's current §7 draft doesn't name the seven events yet, but it does name Quick log and sync, which still list
  only 2026-11-28/12-01/12-08. Once 12-17 is in force, those three stop until their lists get `2026-12-17`.
- `meal_photo.items` sends a bucketed count of items in a saved photo meal, while `nutrition_food_logged` deliberately
  never sends how many foods are in a meal. The spec is fixed; flagged for the privacy text.
