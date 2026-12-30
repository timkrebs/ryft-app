# Consistent headers across the four Direction tabs

Branch `fix/direction-tab-header` from `47bc6746`

## Done

- Matched the current Today reference across the four tab roots with a shared 74 pt wordmark, account sync control, profile, date and title. Kept the D3 launch destination and the initial import invitation on Today. The three calendars stay in the title row. The diary shows its selected date in its own calendar and keeps the swipe, busy guard and future-day restriction.
- Each header reads the existing sync presentation. Opening the panel only reveals details. The existing retry, first-use claim, reduced motion and active-page checks still apply. The syncing indicator yields to a pull on that page. Unavailable status stays empty. The diary retains its separate write and pending-entry notices.
- Compared simulator captures against the supplied Today layout and Direction frames 116:494, 116:770, 116:1024 and 116:1295, retaining the current D3 and SyncPulse. Checked 402 pt German and 320 pt English at accessibility size 2. Compared title positions, calendar targets, profile access and opening and closing sync details. Captures used isolated sample data in an iPhone 17e simulator on iOS 27.3.
- Passed make style and make lint. Checked all 173 exercises using the platform seed read-only. The targeted simulator run reported 149 tests in 14 suites with two optional capture tests skipped. Six UI tests passed, including interrupted sync with retry, large text, Today to Health, Training load, morning check-in and profile search.

## Open

- Verify the four tabs on the internal build with a signed-in account, including switching diary days and a real sync.

## Blocked on Apple, Supabase or the owner

- Physical TestFlight acceptance remains with the owner. This change uses no new API, permissions or production flags.
