# App E · Portion controls

Branch `feat/food-portion-controls`

## Done

Metric entry and meal editing can halve, reset and double amounts. Draft edits preview estimated energy without mutating an existing snapshot. Only an explicit Apply replaces the row. The original amount is the edited or last compatible amount, falling back to 100 for a fresh metric entry. Household portions use the existing measured catalog controls.

The iPhone 17e simulator passed 246 tests across 17 suites. Hosted SwiftUI previews and screenshots were checked against Direction and Fuel 116:1024. Lint and style passed with existing style warnings. No Xcode Canvas, physical device, live server or production data was used.

## Open

Verify custom portions on a physical device with the production catalog. Editing an existing item keeps the unit of its saved selection.

## Blocked on Apple, Supabase or the owner

No blocker for app review.
