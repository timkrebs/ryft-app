# P4 review — code-reviewer, one pass on the Codex draft

| # | Finding | Severity | Outcome |
| --- | --- | --- | --- |
| 1 | The strings `%lld sets` and `%lld of %lld days` are missing from the catalog | blocking | Half of it held. `%lld of %lld days` already exists in the catalog with German, so Codex reused it. `%lld sets` was missing: added with en/de plural forms (1 set / 1 Satz). |
| 2 | A wrongly typed `vo2max`/`hrr_bpm`/`active_min` fails the whole day, and with it `GET /v1/days` with the flag off | non-blocking | Fixed: `try?` per field. Test `wronglyTypedFitnessNumbersKeepTheDay`. |
| 3 | A VO₂ max change under 0.05 shows "+0.0" or "-0.0" | non-blocking | Fixed: the change is rounded before the sign is added (`FitnessCardio.signedChange`). Test `vo2maxChangeRoundsBeforeTheSign`. |
| 4 | The `.unavailable` load part tells VoiceOver "No data" although data exists | non-blocking | Fixed: it now says "Not available" (an existing key). |
| 5 | The explainer lines may claim more than the contract says | non-blocking | No change: API.md defines `vo2max` as "the newest reading in the 30 days up to the day's end" and `hrr_bpm` as "the mean of the day's heart_rate_recovery samples (the 1-minute drop after a workout)". The copy says the same. |
| 6 | VoiceOver reads the abbreviation "vs 7 d" | non-blocking | Fixed: the spoken value is "+0.4 versus 7 days ago" (en/de). |
| 7 | Tests: the flag-off case is covered only through the gate function, and the UI test doesn't check the section order | non-blocking | Accepted as is. `StrainPage` renders the sections only when `structureV2` is set and `content.fitness` is present, and both conditions are tested through `fitnessSections`. There is no view-inspection tool in the repo. Order is a visual check: screenshot and device checklist. |

## Codex adversarial review (static, at 312b325)

| # | Finding | Severity | Outcome |
| --- | --- | --- | --- |
| C1 | `1e20` in `active_min` / `days_with_data` / `window_days` traps in `decodeLenientInt` (`Int(d.rounded())`) past `try?`, flag off | high | **Confirmed, fixed.** The shared helper now converts with `Int(exactly:)` and throws `dataCorrupted` outside Int's range, so no field (old ones such as `steps` too) can trap; the new fields drop only themselves. Tests `outOfRangeCountsNeverTrap` (day, detail and range, ×3 fields), `lenientIntThrowsOutsideIntsRange`. |
| C2 | Fitness shows the cached detail's load after a newer range refresh | medium | **Confirmed, fixed.** `Repository.score(_:)` always prefers the detail's score, but `scoreData` is written by both the detail and the range fetch, so it is never older. New `Repository.newestScore(_:)` / `AppState.newestScore(for:)`. Fitness takes load and cardio from it and muscles from the detail. No new requests. `score(_:)` is unchanged for the rest of the app (same staleness for strain/readiness, but out of P4's scope). Tests `aLaterRangeRefreshIsTheNewestScore`, `newerScoreWinsOverTheDetails`. |
| C3 | `state` before the 21-day check; a missing count decodes as 0 | medium | **Confirmed, fixed.** `LoadPart.daysWithData` is `Int?` (missing or invalid → nil). `FitnessLoad.Part` checks for a valid count in 0…`window_days` first (unavailable otherwise), then < 21 → building, then state. Tests `coverageComesBeforeState`, `invalidCountIsUnavailable` (nil, −1, 29). |
| C4 | A malformed cardio part hides the valid muscular part | medium | **Confirmed, fixed.** `TrainingLoad` decodes each part with its own `try?`; a missing part shows as unavailable beside its sibling, and there is no section when neither decodes. Tests `malformedCardioKeepsValidMuscular`, `validSiblingStillShows`. |

Codex's own verification was a standalone harness only. The real build was done by the lead: zero warnings, 74 unit tests passing (both Fitness suites, Decoding, MirrorDecoding, Repository), and the UI tests with the flag on.
