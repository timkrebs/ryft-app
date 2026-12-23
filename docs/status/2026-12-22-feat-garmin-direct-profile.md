## 2026-12-22 · Garmin direct connection in Profile

Branch `feat/direction-activity-garmin`

### Done

- Opening Devices & sync checks the signed-in account’s connections, even when the Garmin rollout is off. This lets people manage an existing connection and confirm Disconnect. Today and the Profile overview make no additional connection requests.
- Connect and Reconnect require the current account, an active rollout, an accepting server offer, connectivity and a clear upload gate. Both open the existing Garmin data card first. It explains what RYFT reads and keeps, the Apple Health history option and what disconnecting deletes. Only Continue opens authentication. Cancelling leaves the connection alone.
- The adapter rechecks the account and gates before confirmation. Switching accounts cancels an open authorization. Disconnect remains available without upload consent. The page reports pending provider revocation if needed.
- The owner tested and approved the installed iPhone package on 23 December and confirmed Garmin Connect worked.

### Open

- A successful connection confirms authorization only. The device test did not establish that Garmin delivered data, that the platform ingested it or that scores changed. The page uses the server’s reported data kinds and last receipt time and shows a waiting state until data arrives.

### Blocked on Apple, Supabase or the owner

- None for this package.
