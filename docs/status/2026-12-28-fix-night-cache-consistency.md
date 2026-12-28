# Sleep after a score refresh · 28 December 2026

Branch `fix/night-cache-consistency` from `5f40eed5`

## Done

- Reproduced stale sleep duration after a newer no-night score and stale phases, awake minutes, in-bed time and efficiency after a rescore in both response orders. Verified the new cases failed before the fix.
- Today, sleep details, the weekly chart and the manual entry check now validate the detail against the displayed score. A delayed detail cannot copy an older night under a newer timestamp. Preserve a matching detail already on disk.
- Use the existing weekly cache timestamp to reject superseded summaries, even if total minutes match. Keep a manual fallback for a confirmed gap and allow a fresh tracker night to replace it. The API has no per-night computation timestamp on the weekly response. No new wire fields, health writes, scoring changes or production actions.
- Local iOS 27.2 simulator, Xcode 27.2, isolated RYFT Sync UX 317. The final focused run passed 633 Swift tests in 76 suites and three UI tests covering the sleep explanation, HRV return and Today to Health. Lint passed including the 173-exercise seed comparison. Compared the German simulator capture to Direction frame 148:2353. Kept the approved panorama and the split between quality and coverage. English and German hosted views and large text exercised. All examples used synthetic data.

## Open

- Verify offline restart, a new score followed by fresh phases, delayed tracker delivery and manual fallback on a signed candidate containing this change. The internal build from `5f40eed5` predates the fix. Simulator evidence cannot establish the cause of an individual Garmin discrepancy.
- Weekly fetch time is a local freshness check. It cannot establish the source revision of every night. No new UI or preview controls were added. Xcode Canvas and device HealthKit were not exercised.

## Blocked on Apple, Supabase or the owner

- Device acceptance with authorized data remains with the owner. No infrastructure changes required.
