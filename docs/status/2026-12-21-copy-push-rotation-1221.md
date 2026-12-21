## 2026-12-21 · Push texts that vary: the rotation

PR: draft, on `main` after #266 (whose wording is slot A) merged

- Done. `Ryft/Resources/RYFT-Push.xcstrings` (35 IDs × slots A–G, EN and DE) is in the app bundle. Slot A equals the
  main catalog, including the owner's 21 Dec "Noch kein Erholungswert" / "No recovery score yet". 19 remote
  combinations rotate in the notification service code. The 7 families each draw without replacement from a shuffle of
  A–G, with no repeat across a reshuffle. Only on `.asSent`; the state per account holds the permutation and position
  only. 6 local combinations pick a slot by calendar day and kind (journal: the asked day; bedtime: the wake day; sync
  stale: each stage's trigger day; wake below iOS 26: one slot per weekday ID). AlarmKit keeps the base wording.
  Design: `docs/work/2026-12-21-push-rotation/plan.md`. Local gate on the simulator (iOS 27.2): `make lint`,
  `make style`, strict build for testing, and 60 suites (567 tests, green) — the scan tests, every class touching the
  changed types, and the new `PushVariantCatalogTests`, `PushRotationTests` and `LocalPushRotationTests`.
- Done (21 Dec, second part). The owner added the `RyftNotificationService` target in Xcode (bundle
  `dev.timkrebs.ryft.NotificationService`, App Group `group.dev.timkrebs.ryft`, embedded in the app). Its CI and archive
  checks: `check-entitlements-signed.py` and fixtures, `adhoc-sign-archive.sh`, `check-embedded-extensions.py` in
  `make check-entitlements`, `docs/CI.md`.
- Open.
  - Device: real APNs in DE and EN, the lock screen with previews shown and hidden, an account switch with a pending
    push, the ring image, the wake notification below iOS 26, AlarmKit on iOS 26+.
- Blocked on the owner.
  - The extension's `TARGETED_DEVICE_FAMILY` reads `iPhone` in both configurations; the app uses `1`. The repo's guard
    blocks hand edits of the pbxproj. In Xcode: target RyftNotificationService → General → Supported Destinations,
    leave only iPhone, or Build Settings → Targeted Device Family → iPhone.
  - The first TestFlight export registers `dev.timkrebs.ryft.NotificationService` through the API key. If it refuses,
    register the App ID with App Groups → `group.dev.timkrebs.ryft` in the developer portal.
