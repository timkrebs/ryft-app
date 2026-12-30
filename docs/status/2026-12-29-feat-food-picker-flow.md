# App D · Food selection

Branch `feat/food-picker-flow`

## Done

Direction shows product, brand, amount and available energy in the picker. Selected products are marked without preventing another serving. The sticky review bar shows the count and an estimate only for complete totals. Undo removes just the most recent quick addition. The current editor remembers the name query and restores the selected row when it is on the returned page.

The iPhone 17 simulator passed 247 tests across 17 suites. Hosted SwiftUI previews and screenshots were checked against Direction and Fuel 116:1024. Lint and style passed with existing style warnings. No Xcode Canvas, physical device, live server or production data was used.

## Open

Check keyboard and VoiceOver behaviour on a physical phone and time the three-food breakfast with representative accounts. Returning from meal review does not prefetch additional pages.

## Blocked on Apple, Supabase or the owner

No blocker for app review.
