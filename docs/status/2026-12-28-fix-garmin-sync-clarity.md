# Last sync and missing nightly HRV in Direction

Branch `fix/garmin-sync-clarity`

## Done

- Based on app main 40284815. Checked the current platform contract at 96dd43b3. The sync timestamp is separate from direct Garmin receipt. A source receipt alone establishes neither the metric nor the night. The patch changes presentation only.
- Label the last sync in Today and describe completion separately. Keep the existing priority for offline, errors, pending scoring, Garmin processing, reconnect and import. A Garmin notice no longer labels the general sync time as a provider delivery.
- A scored recovery with missing HRV has a compact note and an explicit accessibility label. Check-in estimates and absent recovery retain their own paths. Explain the missing daily value on the current night when the server reports missing HRV and confirms Garmin receipt. Omit the redundant generic placeholder when the row already explains the missing reading.
- Use German conventions for displayed readings and sync times even on a US-region phone. Keep the local time zone, English regional formatting, input parsing, health data, score computation and API models unchanged.

## Verification

- Xcode 27.2, iPhone 17e simulator, iOS 27.3. Selected Full-plan tests passed (502 tests in 40 suites plus six UI tests). Covered Today, Sleep, Recovery, Health, device state, Garmin processing, interruption and retry, large text and English/German accessibility labels. No compiler warnings. Simulator logs also contain SwiftUI navigation update diagnostics in hosted tests.
- Compared hosted previews and UI captures with Direction frames 116-494, 116-770, 133-841 and 138-1508 for layout and with the current Direction components for the newer arcs and sync panel. Corrected the compact timestamp fallback and removed a redundant placeholder. The German US-region fixture checks local time and separators alongside the English case. No Xcode canvas or physical VoiceOver run.
- After aligning the hosted recovery fixture with the live calendar, 23 tests from four of those suites passed again. The new assertions match the local date in the Today header and Recovery.
- make lint passed with the platform seed (173 exercises), as did SwiftFormat on the touched Swift files. SwiftLint reported existing advisories only.

## Open

- Verify the signed build on a German-language iPhone with a US region, including VoiceOver and a fresh Garmin delivery. Compare one scored night without HRV and one with confirmed RMSSD once available. The preview and simulator use synthetic data.
- The inventory and scoring changes in platform #500 and #497 are independent. This patch neither reruns scoring nor enables new metrics.

## Blocked on Apple, Supabase or the owner

- Signed device verification and platform rollout decisions remain with the owner. No production operations, platform edits, TestFlight upload or account changes.
