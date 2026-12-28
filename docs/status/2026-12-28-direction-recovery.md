## Direction form recovery and empty states (2026-12-28)

Branch `fix/direction-recovery`

- **Done.** Merged PR #315 after resolving the catalog count conflict with #316. Audited remaining iOS surfaces and documented state-specific checks in [the review](../work/2026-12-28-direction-recovery/README.md). Added unsaved-change protection, visible save progress, inline recovery, offline library states, device navigation and app icon refusal feedback. Existing API and account boundaries stay in place. Verified with make lint, catalog checks and 888 tests in 66 suites including 12 new recovery tests on an isolated iPhone 17e simulator. After integration with #317, 105 targeted tests passed. Extended protection to the private food label introduced by #320, including direct entry and the picker. Another 82 tests passed, including the edited and untouched label and swipe rules. Compared hosted SwiftUI captures with the Direction frames and tokens. No Xcode Canvas or physical-device verification.
- **Open.** Run the physical-device matrix for external sign-in, HealthKit, GPS, APNs, alternate app icons, widget privacy and real VoiceOver navigation. StoreKit sandbox coverage is still required before enabling purchases.
- **Blocked on Apple, Supabase or the owner.** None for the iOS changes. The new pull request needs its own merge decision.
