# Food entry · phase 2 app A

Branch `feat/food-entry`

## Done

The Direction food picker shows up to twelve distinct foods from the selected day and other recently loaded days. A plus reuses the saved amount in a new draft with undo and editing. Tapping the row opens the product for review. The favorites and personal tabs use only products seen in the current diary session. Common gram and milliliter amounts update the live preview.

The current contract supplies a favorite flag and portions on individual results. It has no complete per-account shortcut list. The request is in docs/API_REQUESTS.md. No account export or new persistent store is used.

iPhone 17 simulator passed 105 tests across 11 suites. Hosted SwiftUI captures were checked in German and English including accessibility sizes against Direction components and the Fuel reference 116:1024. Preview content ran in hosted tests. Xcode Canvas and physical devices were not used. Local lint and style passed with existing style warnings.

## Open

Check account-wide lists when the platform documents them. Verify real product portions and VoiceOver on device.

## Blocked on Apple, Supabase or the owner

No blocker for app review. Production catalog coverage and rollout remain with the platform owner.
