## Internal pilot on TestFlight · 2026-12-29

Branch `docs/testflight-pilot-check`

- **Done.** Merged #339 at 5180bb42. Verified the signed-in test profile against a single platform account. Read back the four pilot flags with exactly that account and zero percentage rollout. No other flag changed. Verified the six Quick Add actions in German and English on iPhone 16 Pro, iOS 27.2.1, build 1.1.0 (20261229.075641). Checked manual entry, invalid water amount, food search and manual barcode validation, timer without GPS including discard, and the breathing controls. [Report and matrix](../work/2026-12-29-testflight-gps-acceptance/README.md).
- **Open.** Public beta remains on hold. The live client lacks activity publishing. The active 2026-12-17 policy blocks meal and hydration writes. The standard platform beta script would clear the four pilot lists. No permission, consent, app code or platform files changed.
- **Blocked on Apple, Supabase or the owner.** Only automated checks this session. Physical barcode, outdoor locked GPS, HealthKit across days, real push, authentication and account switching, and minimum iOS need separate evidence. No second device or disposable second account was available.
