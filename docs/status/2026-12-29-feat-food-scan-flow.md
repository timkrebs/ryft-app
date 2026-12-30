# App F · Barcode selection

Branch `feat/food-scan-flow`

## Done

Direction shows a choice for ambiguous and truncated scans, identifies existing custom matches and warns when the food is already in this meal. A unique camera hit goes to amount review only if it is new to the draft. The scanner closes once and uses a confirmation haptic on a match. Name search, manual code entry and the existing offline fallback remain available.

The iPhone 17 simulator passed 246 tests across 17 suites. Hosted SwiftUI previews and screenshots were checked against Direction and Fuel 116:1024. Lint and style passed with existing style warnings. No Xcode Canvas, physical device, live server or production data was used.

## Open

The private association API and the final way of distinguishing ownership are pending. The private match is a local example. Verify camera and haptics on device. No private barcode is written.

## Blocked on Apple, Supabase or the owner

Private linking awaits the platform contract. Manual creation stays available.
