# App G · Daily diary actions

Branch `feat/food-daily-view`

## Done

Day rows open existing meals and a separate control adds to a populated slot. An empty diary has a direct first-entry button. A horizontal swipe in meal review reveals explicit edit and remove actions. Undo preserves the exact removed draft item, including saved item identifiers. The existing editor controls moving between dates and slots. Only saving applies changes to the diary.

The iPhone 17e simulator passed 246 tests across 17 suites. Hosted SwiftUI previews and screenshots were checked against Direction and Fuel 116:1024. Lint and style passed with existing style warnings. No Xcode Canvas, physical device, live server or production data was used.

## Open

Check swipe interaction with a screen reader and the standard back gesture on device. Immediate undo is scoped to the current editor and the same remaining draft rows.

## Blocked on Apple, Supabase or the owner

No blocker for app review.
