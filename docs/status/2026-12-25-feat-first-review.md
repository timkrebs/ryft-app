# Personal review of the first 90 days

Branch `feat/first-review` on `feat/first-import` (PR #300, 7078779c).

## Done

- The completed first import offers a review and the existing exit to Today. Today can reopen it without restarting sync. All sections share one metric, period and local question history. The information view preserves the underlying content. The existing Today health metric and navigation remain in place.
- Read D464, ADR 0032 and the Direction frame index. The app reads sleep minutes and steps through dated quarter trends and visible workouts over the explicit interval. The local calendar and end date are fixed. The account's CachedDocument stores the window, import counts and daily values. The existing wipe clears this cache. Raw workouts, questions, names, figures and focus tasks are not persisted by the review. No HealthKit upload is requested.
- Verified 90 synthetic rows, 71 nights, 33 workouts, 79 step days and all nine combinations. Unobserved days are excluded from means. Only a successful visible workout read produces zero. The first comparable series is preferred for the entry card. A single observation is marked as a small sample. This is a presentation choice.
- Opened Referenz.html in Chromium and ran check.cjs in all three modes. Compared eight native states with the reference. The native view adds local dates, uses existing Direction icons, keeps the real app's navigation and accommodates large text. Compared all six native figures and the neutral state.
- iPhone 17e simulator, iOS 27.3. Four FirstReviewUITests passed in the Full plan. With a build/Review directory these emit screenshots. Debug entry points are -ReviewJourney, -ReviewStudio and -ReviewCast with -RyftDirection 1 and -demoMode YES. -ReviewPartial and -ReviewError exercise the studio's partial and failed states.
- 381 tests in 29 suites passed locally, including offline resume, selective retry, window validation, API routing and account ownership. Local make lint and SwiftFormat passed. The separate SwiftLint scan reports nine warnings on unchanged lines in ScreenModels and APIClient. See the [42 acceptance cases](../work/2026-12-25-first-review/Abnahme.csv).

## Open

- The guided questions are local. The three weekly tasks can be explored in the product. Save, retry, edit and the example task card on Today are isolated preview behavior pending the weekly focus contract in docs/API_REQUESTS.md. No goal or entitlement changes.
- The current onboarding figure is available for this session. Without a verified profile after a restart the landscape is neutral. Reopening after a local wipe would need server support. Checking a missing source leads to Profile where the existing Devices controls are available.
- Recheck base and diff after #298 and #300 land. No merge performed.

## Blocked on owner

- On iPhone, verify actual HealthKit completion, permissions, a later daily sync, interruption and account changes during reads. Check VoiceOver announcements, system Reduce Motion and remaining Dynamic Type sizes. The local simulator used fixtures.

## Review follow-up

- Capturing a completed import and loading its dated reads now have separate lifetimes. Dismissing the import leaves the request identity unchanged. 22 local tests passed across five suites.
