# Explain Garmin delivery times in Devices and sync

Branch `fix/garmin-receipt-times` from `40046305`

## Done

- P1 Devices and sync, internal candidate 20261229.075641. The prior screen showed the age of a successful delivery, but a pending, held or failed delivery omitted its receipt time. The previous success could look like the latest delivery. Reproduced 20 missing timestamp assertions across two languages, including the unknown-state fallback.
- Show the local date and time of receipt per offered kind in every state. Keep the relative age for a processed delivery. Label the platform storage timestamp separately and explain why an evening watch sync can leave the morning data in place. The last successful processing time remains independent. No inference about the measured night, recovery score or cause of a missing HRV value.
- Checked the API changelog, Connections and sync contracts at `e0adee68`. Kept existing state handling for an absent report, an unknown response, a new grant, unrecognized data types, a failed delivery and disconnection. No account queries, API changes, feature changes or new background work.
- Xcode 27.2 and iOS 27.3 Simulator. 376 tests passed across 32 suites with coverage and one optional capture was skipped. Includes a 14-hour difference between two synthetic receipts, a later failed delivery, account isolation, consent and catalog checks. Four UI tests passed for the isolated provider management fixture, German Profile search and return, HRV navigation and sleep coverage. Lint passed including the 173 exercises. No compiler warnings.
- Compared `build/GarminPreview/{applied,processing,failed}-{de_US,en_US}.png` with the device list in Direction frame 138:1508 and the shared settings row. The additional delivery states have no dedicated frame. Checked the full accessibility label, German time with a US region and the position of the management button. The screenshots use simulated connection data. Xcode Canvas and spoken VoiceOver were not exercised.

## Open

- On the next signed candidate, compare an evening watch sync with the next morning's direct delivery. Check the per-kind receipt, last successful processing and the separately dated health result. The existing contract does not identify a measurement night from a delivery timestamp.

## Blocked on Apple, Supabase or the owner

- Physical verification requires the authorized Garmin pilot account. The personal delivery was not inspected. The app cannot request another Garmin delivery by refreshing its status.
