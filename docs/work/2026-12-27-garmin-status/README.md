# Garmin · device and platform handoff

The internal TestFlight build 1.1.0 (20261227.112543), main 3fd02c7c, was compared on an iPhone 16 Pro with Garmin Connect 5.31.2 in German. The phone retained the signed TestFlight app. The UI runner navigated only. No account data, screenshots, identifiers or raw deliveries are included here.

## Device comparison

- Devices showed a connected direct grant and a separate Apple Health source. The direct grant's advertised categories are not proof that each reached scoring.
- On the same wake day the local sleep interval, sleep duration and quality points agreed. The coverage percentage is a separate measure. The displayed resting pulse agreed.
- Garmin showed a nightly HRV reading while Health and Sleep lacked an HRV value during refresh. Garmin also showed a breathing rate missing from Sleep. A displayed score cannot identify the winning source.
- For seven successive nights compare wake day, local interval and duration, quality in points, coverage separately, metric and window, source selection, last receipt and last successful application. Use private records only. One day is not an acceptance of the full week.

## Platform follow-up

1. Owner only, D468 runbook. Before 30 December 06:00 UTC check the earlier failed pair with the read-only check and effect modes. Verify whether replay already happened. A zero count alone cannot establish successful application. For an eligible outstanding pair, keep replay and post-replay verification with the authorized operator. Return aggregate outcomes only.
2. Confirm per-night deduplication and score provenance. Confirm the direct overnight RMSSD average separately from individual measurement samples. The currently deployed SDNN scoring path does not consume direct RMSSD. No substitution, combining metrics, or local recovery adjustment.
3. For each category in docs/API_REQUESTS.md, confirm partner permission, processing, score behavior, history, consent, withdrawal and duplicate handling. Prove a late correction, a repeated upload, a missing day and a timezone change. Keep daily and activity records out of live scoring until supported.
