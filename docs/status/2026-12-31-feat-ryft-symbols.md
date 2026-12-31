## 2026-12-31 · Original RYFT symbols

PR #388 · `feat/ryft-symbols`

### Done

- Drew 190 distinct motifs on the Direction grid. Replaced the original 61 paths and five glyphs. Kept the original Figma export for reference. Added the editable artwork and usage notes under `docs/brand/ryft/`.
- Replaced 260 image, label and button lookups with RYFT artwork. The app resolves 218 existing identifiers to 174 native symbols. The widget extension carries only 12. Preserved provider branding, system-managed controls and the existing larger illustrations.
- All 23 activity picker entries have individual motifs. The food diary distinguishes each meal and uses a separate barcode scanner symbol. The selected Today house shows the mountain against Volt. No new permissions, data or service calls.
- Compared simulator captures against 116:494, 148:1774 and 133:1278 for layout and sizing, and against Direction tokens for newer surfaces. Reviewed all four tabs with ordinary and accessibility text. Checked SwiftUI and compiled symbol drawings side by side and refined the smallest dots and figures.
- Passed 160 focused tests in 15 suites and two UI tests in the iOS simulator. Project lint, SwiftFormat on all 118 changed Swift files, the compiler warning check and the independent 173-exercise seed comparison passed. SwiftLint found no errors or warnings on added lines.
- Reproduced the three CI failures locally and passed all three unchanged tests after the fixes. Gave the superset and stand-alone Live Activity images explicit labels, kept the end-of-rest text inside its insets at accessibility sizes and enlarged the tiny icon beside the readiness caption. The two UI smoke shards had passed on the first run.
- Added native small and large symbol variants after simulator logs and images exposed missing artwork at nondefault scales. Verified all 174 native symbols at all three scales. Reviewed updated simulator captures of the readiness note, end-of-rest text and reorder sheet. The targeted run logged no missing images.

### Open

- Verify compact and minimal Live Activity regions, the workout control, VoiceOver and the widget on an iPhone. No TestFlight build or device installation in this change.

### Blocked on Apple, Supabase or the owner

- Owner review and merge. No service changes needed.
