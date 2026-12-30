## B4 and C1 acceptance, C2 outdoor profiles · 2026-12-30

Branch `feat/outdoor-recording-profiles`

- **Done.** Distinguish reduced accuracy from denied access. End the Live Activity on loss of precise access and retain the timer and partial measurement. Show average speed or pace only for eligible complete GPS distances. Allow one of five additional profiles at a time in the in-memory Debug preview. Release pilot access remains limited to walking and running. No new server keys, upload, coordinate storage or HealthKit changes.
- **Verification.** On the #370 base, `make lint` and the signed test build passed. 504 simulator tests passed, with the opt-in Yoga test run separately for 1,080 real seconds (900 active). Verified forced termination, reopen and discard on a dedicated simulator. All seven GPS profiles passed simulated denial and movement across background, pause, resume and finish. Inspected Direction captures for permission status, live readings and complete and partial summaries. [Details](../work/2026-12-28-training-delivery/B4-C1.md).
- **CI follow-up.** The first full run caught an extra light scheme override on the new preview. Removed it in favor of the shared Direction presentation. Verified the source gate, presentation root, recording screens, live flow and string catalog in a separate simulator rerun.
- **Open.** [C2](../work/2026-12-28-training-delivery/C2.md) field validation, separate sport grants and P1 decisions for the four missing sport identities. Upload remains disabled.
- **Blocked on Apple, Supabase or the owner.** The iPhone was unavailable for this run. Physical lock for the 18-minute case, actual reduced permission and Live Activity dismissal, saved TestFlight GPS review, six reference routes and battery measurements remain open.
