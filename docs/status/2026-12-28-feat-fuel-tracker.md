# Nutrition diary · 28 December 2026

PR #320 · `feat/fuel-tracker` from `40284815`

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

### Food entry follow-up

Compact label rows put the value beside its unit. The bottom action shows the portion and calories
together, with an inline layout for accessibility sizes and compact height. Product variants retain
their brand. The barcode action announces the amount review. Compared hosted German and English
renders, including accessible type at 320 pt. Final iPhone 17 simulator run passed 186 tests in 14
suites. Local lint and style passed with existing style warnings.

### Integration with main

Reconciled the string table test with #315 at `e08a5f3a`. The catalog generator and a separate
comparison against both branches confirm all 3,363 keys, including the offline water actions.

The next sync through #317 and #318 at `3fb17c18` preserves all 3,364 keys from both branches.

## Open

Verify device camera and barcode scans, VoiceOver interaction and a complete live save with test accounts.
Hosted simulator tests render the preview views. Xcode Canvas and a real AI upload were not exercised.
Production product coverage and free Supabase capacity remain unmeasured.

## Blocked on Apple, Supabase or the owner

No blocker for app review. Release depends on platform rollout, current consent and the
`nutrition.photo` Plus policy. No changes to the platform, Supabase or billing.
