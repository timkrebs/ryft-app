# Direction onboarding · 24 December 2026

Branch `feat/direction-onboarding` on `feat/direction-today-details` (#285)

## Done

Added native light onboarding, adaptive motion, goal handoff, optional illustrated lesson and stage previews. Kept Apple and Google authentication, consent, invite, account checks, first import, resume and optional tour. The location step is explanatory. Only served notification categories can be submitted. No capability or backend changes. Checked 20 visual references, the WebKit prototype and the two simulator UI flows. Two final simulator runs passed 183 + 172 Swift tests and five XCTest cases. Local lint passed and the separate platform comparison matched all 173 exercises.

PR #290 review follow-up. Continue now waits for confirmation of all notification edits, including turning every served category off. In that case the primer advances without asking iOS. A refused save remains retryable. Not now still skips the write. All 114 tests in DirectionFirstRunETests, NotificationSettingsViewModelTests and DirectionLiveSourceTests passed on the iPhone 18 Pro Max simulator with mock notifications and platform responses.

## Open

76 items reviewed. 35 automated, 27 partial, 10 device and 4 contract checks outstanding. Body entry keeps the supported individual steps and age gate. Device, access, authorization and import steps follow account state. The live summary cannot claim a companion, location access or a first score from preview data. See [acceptance matrix](../work/2026-12-24-direction-onboarding/ABNAHME.csv). Xcode Canvas and interactive VoiceOver verification are outstanding. Recheck after the base is squashed.

## Blocked on Apple, Supabase or the owner

Real provider callbacks, Apple Health, GPS and push require owner validation. See docs/API_REQUESTS.md for persistent companion choice, verified XP, profile fields, consent policy and scheduling. The choice lasts only for this sign-up preview. Sleep and recovery share a supported goal. Owner handles device acceptance and merge.
