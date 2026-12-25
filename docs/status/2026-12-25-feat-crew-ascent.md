## Companion level changes (2026-12-25)

Branch `feat/crew-ascent` on `feat/crew-motion` (#295).

## Done

- Built the isolated SwiftUI preview before connecting it to the example. Six distinct poses, 1.65 s and 2.55 s timelines, shared limb anchors, two clipped stages at the sweep, four or eight particles and fixed reduced states. The label switches at 44.5%.
- Reused the existing path cache, body art and accessories. The learning exercise, stage selector, local profile demo and form preview share the new drawing. Replay is local. No XP write, fabricated event, new dependency or account enablement.
- [Evidence and limitations](../work/2026-12-25-crew-ascent/README.md). Debug and unsigned Release simulator builds succeeded. Local WebKit vs SwiftUI playback at both speeds, 300 image pairs and 34,974 native frame renders for 174 transitions. iOS 27.3 Simulator, iPhone 18 Pro Max and iPhone 17e. Lint and 117 targeted tests in 17 suites passed. Four UI tests passed across the demo profile, optional choice, full walkthrough and review controls.

- The combined branch run flagged the placement of the sheet appearance wrapper. Moved it to the actual presentation closure and verified 134 tests in 20 suites and the profile UI flow again.

## Open

- Verify the updated PR stack, CI and physical device performance. The source branch supplies the daily renderer. Recheck the drawing and catalog after its squash.
- Independent Xcode Canvas and hardware VoiceOver, Low Power Mode, interruption, thermal and frame-rate checks remain open. No real account integration test.

## Blocked on owner or platform

- PR #480 in the platform repository proposes a preference only. Confirm a separate event contract before connecting an account or acknowledging progress. Device approval and merge remain with the owner.
