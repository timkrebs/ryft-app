# Garmin delivery status and HRV in Direction
Branch `fix/garmin-sync-coverage`

## Done
- make lint passed. 119 simulator tests passed across nine suites, including the temporary capture harness. The original capture harness was restored after the run.
- Keep the HealthKit sync time separate from Garmin's waiting, pending and reconnect states. Use a neutral receipt label on Devices when Garmin reports a timestamp.
- Explain recovery without HRV and show the measurement method and method-specific calibration count. Direct RMSSD reading counts stay separate from the number of nights. Scores remain server-owned.
- Checked Devices and Recovery with synthetic data on an iPhone 17e simulator against the Direction references 138:1508 and 133:841 and the current live components. Preserved the current score ring and live device controls.

## Open
- Verify a fresh Garmin night on hardware after platform activation. Check the overnight value against Garmin Connect and confirm that the same scored revision reaches Today, Sleep, Health and Recovery.
- See docs/API_REQUESTS.md for distinguishing held or failed records from waiting or received deliveries.

## Blocked on Apple, Supabase or the owner
- Production score verification depends on the platform parser, release from hold and metric-aware scoring. No backend changes, production replay or device installation in this branch.
