# Keep erased morning check-ins out of Profile and Health

Branch `fix/checkin-erasure-history` from `e2573634`

## Done

- Reproduced four failed assertions with synthetic accounts. A range read started before or during a deletion could restore the erased day after confirmation. A second open history retained a row during an offline erasure and even after the store changed accounts.
- Profile and the seven-day Health view without a tracker now observe the same account-bound, memory-only history. Queued erasures are hidden. Confirmation discards that date in memory and excludes it from range responses already in flight. A newer read can show a newly created answer for that date. A definitive refusal keeps the confirmed entry. Account changes drop the range and invalidate its outstanding reads.
- Checked the recovery contract at `e0adee68`. History access and deletion remain available when new submissions are gated. No change to network payloads, consent policy, persistent storage, retry behavior or rollout.
- Xcode 27.2, iOS 27.3 Simulator. The Unit selection passed 655 tests in 48 suites with coverage, including delayed replies, re-entry, refusal, account changes, withdrawal, offline deletion, reconnect and the two no-tracker week values. The intentional storage failure cases emitted Core Data diagnostics. `make lint` passed including the 173 exercises.
- Three UI tests passed for the German and English no-tracker check-in and the German return from Profile search to Settings. No compiler warnings in the final test runs.
- Compared `build/HistoryReview/{before,after}-{de,en}.png` with Direction frame 139:1636. The isolated live component uses time in bed and gaps for unavailable readings. With just yesterday present, both marks disappear on erasure. Restored space below the caption and matched the card and device hints to the view language. The capture excludes the tab bar. Compared check-in and return captures under `build/captures/r5` with 139:1318 and 139:1468. The live flow also shows the editable time dial and the current Today panorama. No new view. Xcode Canvas was not exercised.

## Open

- TestFlight 20261229.075641 predates this correction. On the next signed candidate, delete a previous morning from Profile online and offline, inspect both charts, relaunch, reconnect and switch accounts. Confirm the erased date stays absent and unrelated entries remain.

## Blocked on Apple, Supabase or the owner

- The simulator exercises synthetic accounts and a controlled API. Real account, HealthKit and physical device checks remain with the owner.
