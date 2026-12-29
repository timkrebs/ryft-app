# Barcodes and diary · phase 2 app B

Branch `feat/food-barcode-diary`

## Done

Scan another product from the meal review without losing the draft, validate GTIN check digits before lookup, and keep the code as text. Unknown codes leave a route to manual creation or name search. The existing private creation API cannot associate a barcode. The request is in docs/API_REQUESTS.md.

Choose a past day to copy individual foods or an entire meal into the selected slot. Copies send fresh food selections without item IDs, notes, timestamps or old calorie values. Review shows an estimated total only when every amount has an estimate. Swipe the header to move between local dates. The calendar remains available.

iPhone 17 simulator passed 105 tests across 11 suites. Hosted SwiftUI captures were checked in German and English including accessibility sizes against Direction components and the Fuel reference 116:1024. Preview content ran in hosted tests. Xcode Canvas and physical devices were not used. Local lint and style passed with existing style warnings.

## Open

Verify the physical camera and consecutive scans on device. Confirm a private barcode association only when supported by the platform. Check recently retired portions against the new live catalog.

## Blocked on Apple, Supabase or the owner

No blocker for app review. Production catalog coverage and rollout remain with the platform owner.
