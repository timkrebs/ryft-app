# Estimated sleep during a partial refresh

Branch `fix/sleep-estimate-provenance` from `e05aa39e`

## Done

- Reproduced the P0 “Schlaf und Gesundheit” gap. An estimated night from the day detail or weekly range appeared as a measurement before its daily score supplied a duration. Both paths failed the same three assertions before the fix.
- Checked D340 and the SleepDetail and SleepDay examples in API.md at `e0adee68`. Decoded the optional estimate flag in both shapes and round-tripped the cache. Today, sleep detail, Health and My Focus follow the duration source. A newer measured score supersedes an old estimate even at equal minutes. Estimated nights show no measured phases or awake time. The scoring model and sync are unchanged.
- Xcode 27.2, iOS 27.2 and 27.3 Simulator, synthetic inputs. Each Full selection passed four UI routes covering sleep quality and coverage, Health week and breathing, HRV return navigation and vertical gestures. Each passed 570 of 572 tests across 82 suites. Both failures were in the SwiftData thread probe `ReadModelContextFactsTests` at lines 99, 101 and 123. A separate clean checkout of `e05aa39e` reproduced both on iOS 27.3. The app writer checks in `ReadModelOffMainTests` passed. No test expectations were relaxed.
- Compared the DE and EN simulator captures in `build/SleepReview/estimates-*.png` with Direction tokens and the newer weekly chart. Only the estimated date shows the hint across two identical durations. Checked accessibility labels for both dates. Compared sleep detail and Health with frames 125:761 and 116:1295, accounting for the newer panoramas. No dedicated frame for estimates. Xcode Canvas and spoken VoiceOver were not exercised.
- Repeated the same 572 tests with the Unit plan on iOS 27.3. With coverage disabled the same two probes failed. With the plan's normal CI coverage enabled all 572 passed across 82 suites, including both probes. No new build warnings. `make lint` passed including the 173 exercises.

## Open

- Investigate the two generic SwiftData probe results when running locally without coverage. Keep the existing thread assertions.
- Internal build 20261229.075641 predates this change. Check one estimated and one measured night on hardware, including an offline restart and subsequent score refresh. Previously cached payloads missing the flag cannot recover it until refreshed.

## Blocked on Apple, Supabase or the owner

- Real HealthKit data, physical VoiceOver and device acceptance remain with the owner.
