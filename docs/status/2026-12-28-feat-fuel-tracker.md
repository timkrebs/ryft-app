# Nutrition diary · 28 December 2026

Branch `feat/fuel-tracker` from `40284815`

## Done

The live Direction diary puts intake, personal calorie target and the foods logged each day first.
The calendar, meal editing, pending saves and hydration remain available. No recipes or dish suggestions.
Manual entry creates a private label record per 100 g or 100 ml, then opens meal review. The photo
shortcut uses existing eligibility checks and the recognition flow. Only user-confirmed meals count.
The current diary caches up to 24 unambiguous barcode hits by code and market for two minutes.

Compared hosted simulator captures to Direction Fuel frame 116:1024, the orchard and current components.
The updated design puts tracking shortcuts above the list and keeps secondary details in the balance sheet.
German and English previews, accessible text, label entry, meal review and scanner controls use fixtures.
The [German catalog handoff](../work/2026-12-28-fuel-tracker/Deutschland.md) includes results of the local
BLS transformation and a proposed retailer validation sample.

## Open

Verify device camera and barcode scans, VoiceOver interaction and a complete live save with test accounts.
Hosted simulator tests render the preview views. Xcode Canvas and a real AI upload were not exercised.
Production product coverage and free Supabase capacity remain unmeasured.

## Blocked on Apple, Supabase or the owner

No blocker for app review. Release depends on platform rollout, current consent and the
`nutrition.photo` Plus policy. No changes to the platform, Supabase or billing.
