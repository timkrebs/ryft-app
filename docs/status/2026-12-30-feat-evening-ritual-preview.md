# An optional wind-down ritual in the simulator

Branch `feat/evening-ritual-preview` from `4e3da174`

## Done

- Added a [two-evening SwiftUI example](../work/2026-12-30-evening-ritual/README.md) using the existing Direction night sky, optional companion and Health breathing sheet. The Debug example accepts an early exit, skips tonight or finishes after three breath cycles. Only a deliberate choice can change the next example evening. The rehearsal is discarded on reset or exit.
- The example clock is fixed. The proposed 15-minute window and its opt-in and training exclusions are unit tested. There is no live invitation, personal data, preference store, push, XP, AI call or account write. Live Today and the public entry flow remain unchanged.
- Passed 65 tests in eight suites and three UI tests on iPhone 17e simulator, iOS 27.3. Verified pause, resume, completion, cancellation, skip, alternative order and absence of a schedule or companion. Compared native captures to the Direction type, controls, spacing and sleep panorama. Checked German and English including large text. Increased the night figure after the first comparison.
- Passed make lint and make style. Verified the generated bilingual Direction catalog and the seed for 173 exercises.

## Open

- Validate the proposed timing and benefit with volunteers. Check VoiceOver on a device before any live integration. Reconcile generated catalog counts if the separate companion prototype lands first.

## Blocked on Apple, Supabase or the owner

- Owner decision on the product experiment and preference handling before integrating with Today or any real bedtime. No new platform surface is needed for this example.
