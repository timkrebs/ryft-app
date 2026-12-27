# Beta night checks for health data and navigation
Branch `test/beta-night-data-integrity`

## Done

- Tested the internal build source f2633828 on the iPhone 17e simulator (iOS 27.3). The initial simulator process failed to launch. After booting the simulator explicitly, 133 tests in 11 suites passed with three iterations. Included account cleanup, consent withdrawal, queued training writes, diary cache and wake days.
- Fast-forwarded to 0f301363. A synthetic unrecognised HRV method after an RMSSD day reproduced four failed assertions. Health hid the current value and showed the previous method while Today and Sleep showed the value. The current observation now stands alone throughout the health and recovery charts, with no inherited method, baseline or delta. A genuinely missing HRV still allows the last known series. No scoring or ingestion changes.
- 36 focused tests passed. Compared the German simulator capture with the existing Direction Health page and the metric hierarchy in 116:1295. The current panorama layout is retained. The displayed value, day marker and measurement list agree. No design changes.
- The HRV and chart gestures could land under the dock. Scroll the target into view and allow the training scroll to settle within the original three-point tolerance. Nine motion UI tests passed, then all three affected paths passed three times each.
- RYFT_PLATFORM_DIR lint checked all 173 exercises. Style ran without warnings in the changed files.

## Open

- Verify the signed app after a real overnight sync. Compare by local wake day and method. The change is not in internal build 20261227.211258.
- The main run for f2633828 was cancelled. The subsequent main run for 0f301363 stopped before simulator creation with 25 GB free against a 30 GB floor.

## Blocked on Apple, Supabase or the owner

- Owner device access for real HealthKit, offline and account checks. No runner changes.
