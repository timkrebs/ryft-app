# Direction food details

Branch `feat/food-detail`

## Done

The nutrition picker uses a single Direction detail screen for a search result, a barcode and editing. The editor applies its diary environment to the navigation stack. Measured portions show their weight once. Selecting another package keeps a selected quick multiplier. Energy, macros and the measured amount update above the controls. Catalog references expand on demand. Sources, reporting and the read-only restriction remain available.

The simulator passed 272 Swift tests in 18 suites and five nutrition UI tests. Checked hosted SwiftUI preview screenshots for the German yogurt example, the English barcode view with incomplete macros and accessibility text against the Direction components and Fuel 116:1024. No dedicated food-detail frame is indexed. Lint and style passed with existing warnings.

## Open

Confirm the keyboard, VoiceOver and private favorites on device with a live catalog. No physical device or production writes were used.

## Blocked on Apple, Supabase or the owner

None for review.
