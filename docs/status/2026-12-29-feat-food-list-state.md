# App H · Food lists

Branch `feat/food-list-state`

## Done

The picker has an injectable page source for loading, retrying and automatically requesting additional pages. A source change drops old rows, duplicate IDs and repeated cursors are guarded, and unsupported lists use the session fallback. Favorite changes update the star immediately and revert on failure. Only confirmed favorites update session lists. No new production route, stored response or wire field. The hosted scrolling test verifies exactly one automatic follow-up request for the second page.

The iPhone 17 simulator passed 249 tests across 17 suites. Hosted SwiftUI previews and screenshots were checked against Direction and Fuel 116:1024. Lint and style passed with existing style warnings. No Xcode Canvas, physical device, live server or production data was used.

## Open

Connect the documented list API and tested JSON fixtures after the platform handover. Scope the source identity to account, grant, locale and catalog changes. Verify multi-device refresh with a test account.

## Blocked on Apple, Supabase or the owner

Full account lists await documented endpoints and examples. No network request is made by the new list source in production.
