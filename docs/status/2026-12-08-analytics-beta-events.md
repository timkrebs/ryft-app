## 2026-12-08 · Analytics for the beta: why nothing arrived, and the new events

PR: #218 (`analytics/beta-events`).

- Diagnosis: the all-event blocker was `PostHogFence` refusing the SDK's `…/batch?` upload, fixed by #179 (12-03).
  The nightly TestFlight builds of 12-02 to 12-05 failed, so the 11-30 build stayed current until the 12-06 build.
  Every build since then carries the fix. Not checked in PostHog or on a device.
- Done: `meal_photo`, `hydration_action`, `coach_action`, `notification_opened`; new `screen_viewed` values (hydration,
  stickers, meal_photo, coach_brief; no muscle-groups screen exists yet). These four, `recovery_checkin`, `plus` and
  `onboarding_step_result` wait for privacy 2026-12-17. Plan: `docs/work/2026-12-08-analytics-beta-events/`.
- Open: #345's §7 must name the seven events, and Quick log/sync need `2026-12-17` once it's in force. The hosted test
  for `why_opened`/`recommendation_opened` was dropped (an outer `.ignore` accessibility element can't be activated in
  hosted tests). Simulator only (iOS 27.2).
