# Keep the recovery comparison consistent with daily readings

Branch `fix/recovery-driver-evidence` from `8387f2ed`

## Done

- P0 values and sources. Reproduced three failures with synthetic day details. Conflicting sleep percentages, incompatible units and previous-day strain could reach the comparison. Invalid ranges could reach the ruler and percent formatter. An out-of-range respiratory rate was labelled stable when the supplied position contradicted the bounds.
- Checked D437 and the API changelog at `e0adee68`. Validate units, precision and the displayed day. A valid previous-day strain can still come from a detail when the previous row is absent. Keep readings without an eligible range, accept 14 to 30 days and inclusive edges, and suppress unsupported stability claims. Updated the older revision test to provide the required range for a valid within-range result.
- Reproduced the missing HRV method in both accessibility languages. The comparison now includes the same method shown alongside the number. No new strings or changes to scoring, sync or the API.
- Xcode 27.2 and iOS 27.3 Simulator. 598 tests passed across 62 suites with coverage and one optional capture was skipped. Includes mixed methods, delayed data, missing and oversized values, the accessibility tree, date rollover and consent. Lint and the 173-exercise check passed without compiler warnings.
- Compared simulated renders in `build/GarminReview/drivers-{de_US,en_US}.png` with frames 148:2495 and 133:841 and the R3 comparison brief. Checked labels, units, range needles and the fallback for an invalid range. Kept the current Direction header, gauge and weekly chart. No layout changes.

- Six UI tests passed for HRV navigation, the two sleep entries, German and English use without a device, profile search and simulated provider management.

## Open

- Verify spoken VoiceOver and the comparison with an authorized real account on the next signed candidate. Xcode Canvas and a physical phone were not exercised.

## Blocked on Apple, Supabase or the owner

- A live Garmin check requires an approved pilot account and available nightly data. No provider, scoring or distribution changes.
