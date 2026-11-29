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

Codex's own verification was a standalone harness only. The real build was done by the lead: zero warnings, 74 unit tests passing (both Fitness suites, Decoding, MirrorDecoding, Repository), and the UI tests with the flag on.
