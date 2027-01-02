# Regression checks across local midnight

Branch `test/beta-day-boundary` from `44d03d79`

## Done

- The combined simulator run began late on 1 January and continued after midnight. The test process kept its starting day for MockData. The profile, calibration, My Day spoken date and sleep week assertions mixed that date with the wall clock. The test fixtures now use their source day. Also require an actual night in the sleep check.
- Added a test with an injected clock advancing from one second before local midnight to midnight. The signed-in profile stops displaying yesterday's strain and keeps the historical entry.
- Reproduced the activity form test during the first hour of the day. A start at midnight and an end later in the hour already share an hour wheel value. The invalid interval test now uses yesterday's fixed 12–13 window. A separate test checks the calendar limit from today. The assertions on the visible reason, disabled Save, future dates and the initially valid form remain.
- iPhone SE simulator, iOS 27.2, seven suites with 119 passing tests. iPhone 16 Pro simulator, iOS 27.3, the same suites and all seven AddActivityUITests with 126 passes during the first hour. No skips or project compiler warnings. make lint and SwiftFormat passed. SwiftLint had configuration advice only.
- Only test fixtures and checks changed. No product, consent, API, scoring or data changes.

## Open

- CI and the combined full plan. The signed build still needs a real offline night, time zone change and later sync.

## Blocked on Apple, Supabase or the owner

- Device and release acceptance remain open.
