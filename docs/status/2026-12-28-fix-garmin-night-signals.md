# Garmin overnight readings and sync in Direction

Branch `fix/garmin-night-signals`

## Done

- Reviewed the day, sources, sync, connections and recompute contracts at platform main 96dd43b3, including the narrower metric projection in the #497 draft. No platform, account, pilot or deployment changes.
- Decode HRV method independently of model version. Keep legacy SDNN, RMSSD and readings with an unknown method separate in the cache, comparison nights, calibration and recovery. Show a sleep record's source, route and provisional state only when supplied. The sleep route does not establish a source for each vital.
- Use dated daily rows for breathing rate and oxygen in Today, Sleep and Health. Show breathing for the selected day of the sleep chart. Explain the prior seven nights used for sleep debt. A missing measurement stays missing.
- Separate direct receipt from Apple Health uploads. Use source categories when sample counts are absent. Invalidate the verified Today read on changed direct delivery. Keep the more recently computed row in history. Restrict explicit 90-day rescores to 90 inclusive dates and keep pending or unchanged timestamped results unconfirmed.

## Verification

- Xcode 27.2, iPhone 17e simulator, iOS 27.3. The final targeted Full plan passed 481 tests across 36 suites and four UI tests. The UI paths covered Today to Health, the sleep explanation, Sleep to HRV and back, and Health week selection with breathing and return. No compiler warnings in the final run.
- Reviewed simulator captures of Today, Sleep, Health and Devices against Direction frames 116-494, 116-1295 and 125-761 and the current tokens for additions. The hosted previews used synthetic inputs, including optional source fields and counts. English and German accessibility labels were tested programmatically. No physical VoiceOver session or Xcode canvas verification.
- make lint passed against the platform seed of 173 exercises. SwiftFormat passed for the changed Swift files. SwiftLint reported existing advisories and no errors.

## Open

- Platform #497 targets 2026.12.5. Test the metric-only response and a legacy day in a signed build after deployment. Verify the same wake date in Today, Sleep, Recovery and Health with the pilot account. For a method switch, compare only matching nights. Confirm the direct and Apple Health paths separately.
- D471 and D472 are independent. Verify newly received nights after each activation. A rescore cannot recreate discarded direct breathing or oxygen series. No repeat replay of the December parse failures.
- API_REQUESTS.md tracks signal-level provenance, source counts and confirmation of range completion. A 202 queues work and does not guarantee completion.

## Blocked on Apple, Supabase or the owner

- Signed iPhone and TestFlight checks, actual server data, platform review and authorization for activation and recomputation. No live health data was accessed or changed.
