## Installation-bound notifications (2026-12-27)

Branch `fix/push-install-binding`

- **Done.** Bind registration, remote alerts, taps and background refresh to this installation and sign-in. Keep local notifications account-scoped and the local fallback until the new registration succeeds.
- **Open.** Deploy the matching platform change first. Run the app after the upgrade to register the new address. Never retain a cached registration as proof of delivery after a server rollback.
- **Blocked on device validation.** Verify real APNs delivery on a physical iPhone, including a delayed alert and silent refresh after account change, return to the original account, sign-out and token rotation. Local verification uses a simulator.
- **Verification.** App lint and 140 focused tests across eight suites passed on the iPhone 18 Pro simulator. The platform and app agree on the address fixture and registration fields.
