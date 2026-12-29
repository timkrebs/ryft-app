# Offline diary reliability · phase 2 app C

Branch `feat/food-reliability`

## Done

A signed-in, consenting user can select a metric amount from recent complete local days or a fresh in-memory favorite or barcode match and review a new meal offline. The confirmed draft uses the existing single-request outbox and retry path. The current snapshot stays read-only. Source amounts expire, incompatible measures stay unavailable and a new connection restores the live catalog.

No new persistent cache, analytics fields or API contracts. Photo access still follows server flags, age, consent and confirmed entitlement. The optional camera never gates manual logging.

Offline selection stays open for multiple foods. Review allows adding another item even after the last removal. Saved meals and pending requests stay locked offline. The three changes passed 244 tests across 17 suites together in an isolated iPhone 17e simulator build.

iPhone 17 simulator passed 137 tests across 13 suites. Hosted SwiftUI captures were checked in German and English including accessibility sizes against Direction components and the Fuel reference 116:1024. Preview content ran in hosted tests. Xcode Canvas and physical devices were not used. Local lint and style passed with existing style warnings.

## Open

Verify the offline to online transition on device with a test account, and the subscription and consent changes against the live service. No live purchase, photo upload or health data changes.

## Blocked on Apple, Supabase or the owner

No blocker for app review. Production catalog coverage and rollout remain with the platform owner.
