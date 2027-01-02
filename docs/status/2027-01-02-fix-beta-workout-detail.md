# Resolve missing tracker details from the workout's day
Branch `fix/beta-workout-detail`

## Done

- A detail 404 triggers one account-bound read of the affected day. The updated list distinguishes an absent ID from unavailable details. A failed check keeps the cached list. No ID substitution, effort write or stale session link follows a missing ID.
- A scored day without an individual strain no longer implies scoring is queued. A newer workout detail supplies pulse and strain while a newer day keeps its corrections.
- The same open detail follows newer day corrections by exact ID and keeps session visibility restricted to the original list. Added a regression test for successive detail and day updates.
- Exercised synthetic missing, retained and late IDs and rendered the workout previews in the simulator. The missing-detail notice wraps in English and German at standard and accessibility sizes respectively. Compared against the Direction training detail layout and tokens. The opt-in UI tests opened the load page and went from history to detail and back.

- Local checks passed for lint, the platform exercise seed, 59 selected unit and layout tests and two UI tests. The follow-up passed lint and 198 focused tests including the open-page correction and account changes, followed by both training UI tests. One opt-in profile capture was skipped. The hosted onboarding and profile tests emitted SwiftUI navigation diagnostics that need separate investigation.

## Open

- Verify both distinct tracker activities on an internal build. Without a fresh response for the original account the reason for the earlier 404s remains unknown.

## Blocked on Apple, Supabase or the owner

- Physical tracker data and the VoiceOver walkthrough need the device session. No service or account changes.
