# Garmin delivery status in Devices & sync
Branch feat/garmin-delivery-status

## Done
- Review follow-up: avoid inferring a score contribution from processed deliveries. HRV-only fixture checks English and German wording. All 83 tests in six suites passed on iOS 27.3. Compared the updated German simulator row against Direction and verified all 173 exercises against the platform seed.
- The focused simulator run passed 155 tests across 11 suites. Lint and style completed. The built-in exercise comparison was skipped because this worktree has no sibling platform checkout.
- Read D468 step 3b from the platform contract. Decode connection delivery states and timestamps with the shared decoder. Keep last known details only for the same grant and screen during a transient unknown response. Never treat a receipt as a measurement date.
- Localized per-kind details and separate receipt and processing times. Use the existing connection read and actions. Offer only categories the platform declares. No new scopes, score calculations or history requests.
- Compared the installed internal build with Garmin Connect on iPhone 16 Pro. See the [redacted findings and handoff](../work/2026-12-27-garmin-status/README.md). The additional post-refresh check stopped before launch when the device became unavailable.
- The new UI was tested separately in the iPhone 17e simulator using contract fixtures. Compared the German status row with the existing light Direction settings component and the device hierarchy. Device recordings and account values remain outside version control.

## Open
- Check these new details in a signed internal build, repeat after a stable sync and complete the seven-night comparison. Verify receipt, application and the metric of the displayed day independently. Keep the existing HealthKit path.
- Confirm delivery and coverage for additional metrics with the platform before expanding Garmin direct. No proof of a historical grant.

## Blocked on Apple, Supabase or the owner
- Owner-only replay requires the authorized operator. No production database credentials or private account identifier supplied. No replay or platform changes made.
- Direct overnight RMSSD is not consumed by the currently deployed SDNN scoring path. Await scoring and provenance support.
