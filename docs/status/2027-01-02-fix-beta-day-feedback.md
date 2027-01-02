# Verify late syncs and clarify recovery and sleep on the day pages
Branch `fix/beta-day-feedback`

## Done

- The existing follow-up and Check status can retry a failed Today read once after two seconds, conditional on the account, foreground, access, network, status and last upload. The check makes no additional status poll or upload. An unconfirmed day keeps a clear heading, one sync time and a retry button with a minimum height of 46 pt.
- The 55 focused sync tests passed. A parameterized test changes the session during the two-second wait. Only the unchanged case reads the day again. Backgrounding, a pending withdrawal, an account switch or a newer pending status each stop the retry before a second day request. No case reads HealthKit or uploads.
- The permission and onboarding selection passed 203 tests. It checks account-specific Apple Health choices, notification opt-out and GPS eligibility using synthetic data. The separate real-time yoga timer case was disabled in that selection.
- Recovery uses an outline for the day selected in the chart. The briefing and the comparisons keep their own date. Explain the HRV reference period, how the available inputs are weighted and what a missing usual range means.
- Label coverage separately from sleep quality. Date the seven local days that count toward debt and name the comparison with the preceding average. The app preserves the server's readings and does not infer a rating from a tap.
- Retain a stable navigation binding for each tab as Today and Training load. Across four comparable simulator UI tests, SwiftUI reported five repeated bound path updates before this change and zero afterwards. Six navigation observer messages remained in both runs. These are diagnostic counts from the simulator. No device performance claim.
- Inspected the light simulator captures in English and German at normal and accessibility sizes against Direction 133:841, 125:761, 148:2353, SyncPulse and the current score components. A local integration run with training, sync, consent, nutrition, Garmin, onboarding and the score pages passed 629 tests with one optional profile capture skipped before the navigation change. The four targeted UI tests for the final tab binding covered workout launch, recovery pull and back, the sleep explanation and the foreground sync. Lint and a final follow-up with 236 tests passed. One optional profile capture was skipped.
- After the navigation and consent tests the combined simulator run passed 765 tests in 49 suites, with two opt-in checks skipped. The timer check ran separately for 18 minutes including three minutes paused. Both language variants of the profile capture passed separately.
- Devices and sync uses the same Apple Health timestamp as Today. The page omits only a duplicate timestamp above the card, keeps actionable banners and separates Garmin receipts. The account transition clears the outgoing local timestamp even with a custom wipe. A hosted test caught a change in the compact stale VoiceOver label. Restored its original wording and kept the explanation in the expanded panel. Inspected both languages against Direction 138:1508. The follow-up simulator run passed 205 tests across ten suites including the optional capture cases. Lint passed.

## Open

- On the internal build leave Today open through a delayed score. Compare status and final readings after Check status, then try foregrounding and VoiceOver. Confirm the selected earlier day, missing HRV range and the sleep debt interval at New Year.
- Check transitions after onboarding, tab switching and a manual sync on the device. Further investigation of navigation observer diagnostics remains open.

## Blocked on Apple, Supabase or the owner

- Real HealthKit access, a delayed production response and a spoken VoiceOver walkthrough need the device. Meal and water write access remains dependent on the platform rollout. No account or service changes.
