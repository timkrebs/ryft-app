# Combined simulator results for the January beta

Branch `docs/beta-dec30-evidence` from `67527d6f`

## Done

- Recorded the [combined simulator checks](../work/2026-12-25-beta19-reliability/2026-12-30-simulator.md) for #347 and #358 through #361. Across three simulator selections, 4,558 Unit executions and 30 UI executions passed. Five optional captures were skipped.
- Rechecked the five individual status notes against their logs and excluded skipped captures from pass counts. Left the signed candidate and its device results unchanged.
- Checked the counts against 14 test logs, checked local links and matched the four blocked cases to the candidate matrix. `make lint` passed, including validation of 173 exercises.

## Open

- Verify the fixes in a newer signed build. The device matrix still applies to internal build `20261229.075641`. The simulator cannot determine the cause of the reported Garmin receipt age.

## Blocked on Apple, Supabase or the owner

- Physical checks require approved devices and accounts. Pilot access, consent coverage and durable storage follow the [platform handoff](../work/2026-12-29-platform-pilot-handoff/README.md). No upload, platform change or release action.
