# Companion motion
Branch feat/crew-motion

## Done
- Isolated native studio, six rigs, five shapes, six activities per companion, 61 gesture assignments. Linked the existing companion surfaces to the new renderer. The debug selection, demo progress and standalone studio are separate from the drawing code.
- Confirmed the absence of a companion profile and unlock event in platform main and updated API_REQUESTS. No platform, account, health, entitlement or API writes.
- iOS 27.3 Simulator, iPhone 18 Pro, 107 targeted tests passed. iPhone 17e studio and iPhone 18 Pro Max recorded UI test for all six selections and Pli's accessory gate. Lint and style commands passed. Existing unrelated style warnings remain.
- [Evidence, 180-row matrix and comparison method](../work/2026-12-25-crew-motion/README.md). Local 62-second simulator recording. Common-raster comparison covered 3,192 frame pairs.

## Open
- CI, independent browser playback and sustained review at both speeds. Recheck the separate Onboarding and Plus branches when integrated. The lighter account-free drawing layer follows the Onboarding folder split.

## Blocked on owner
- Production access and account-specific progression require platform contracts and approval. Device frame timing, energy, VoiceOver, Reduce Motion and Low Power Mode remain open.
