# Companion motion
PR #295

## Done
- Isolated native studio, six rigs, five shapes, six activities per companion, 61 gesture assignments. Linked the existing companion surfaces to the new renderer. The debug selection, demo progress and standalone studio are separate from the drawing code.
- Confirmed the absence of a companion profile and unlock event in platform main and updated API_REQUESTS. No platform, account, health, entitlement or API writes.
- iOS 27.3 Simulator, iPhone 18 Pro, 107 targeted tests passed. iPhone 17e studio and iPhone 18 Pro Max recorded UI test for all six selections and Pli's accessory gate. Lint and style commands passed. Existing unrelated style warnings remain.
- [Evidence, 180-row matrix and comparison method](../work/2026-12-25-crew-motion/README.md). Local 62-second simulator recording. Common-raster comparison covered 3,192 frame pairs.
- Release simulator build succeeded before the base update. After #290, 130 tests passed on main 97b2fc1e plus the integrated renderer. The onboarding clock now scales by scene and freezes the outgoing pose. The final run passed 82 tests in 14 suites.

- The combined branch check caught the component inventory, numeric gesture names and a collision between drawing helpers and the icon action scan. Moved non-view drawing code to Design, kept the SwiftUI previews with Components and verified all 50 numbered gestures against the scene matrix. Lint and 96 tests in 12 suites passed, including the isolation and catalog scans.

- Updated both lake and profile seam checks for each scene’s actual speed and used the Direction light preview wrapper. The 50 catalog, isolation, motion and legacy checks and 14 profile, training and panorama tests passed.

## Open
- CI, independent browser playback and sustained review at both speeds. Recheck Plus when integrated. The lighter account-free drawing layer follows the Onboarding folder split.

## Blocked on owner
- Production access and account-specific progression require platform contracts and approval. Device frame timing, energy, VoiceOver, Reduce Motion and Low Power Mode remain open.
