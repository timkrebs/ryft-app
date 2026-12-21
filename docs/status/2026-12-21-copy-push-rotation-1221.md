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
- Open.
  - **The notification service extension target doesn't exist yet**, so the remote rotation (and the ring) doesn't run
    on a device until it is added in Xcode (see Blocked).
  - Device: real APNs in DE and EN, the lock screen with previews shown and hidden, an account switch with a pending
    push, the wake notification below iOS 26, AlarmKit on iOS 26+.
- Blocked on the owner. Xcode → File → New → Target → Notification Service Extension `RyftNotificationService`. Replace
  its template with `RyftNotificationService/NotificationService.swift`. Add `Ryft/Push/PushRecipient.swift`,
  `NotificationRing.swift`, `PushVariants.swift` and `PushRotation.swift`, plus `Ryft/Resources/Localizable.xcstrings`
  and `RYFT-Push.xcstrings`, to its membership. Add the App Group capability `group.dev.timkrebs.ryft`.
