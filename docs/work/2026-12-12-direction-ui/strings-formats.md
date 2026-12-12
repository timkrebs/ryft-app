# Direction format arguments

The catalog contains 527 Figma keys. **60 keys take arguments, and 18 of those have plural variations** in both languages.
The argument order, types, descriptions, source samples and both formats are in [direction-strings-formats.json](../../../scripts/direction-strings-formats.json).
Pass 64-bit integers for `lld` and strings for `@`. A plural substitution binds its argument by position even when German reorders the sentence.

| Keys | Decision |
|---|---|
| `12_vs_prior_7d` | Pass the complete signed percentage from a locale-aware percent formatter as `%1$@`. The formatter supplies the sign, the percent symbol and its spacing. The comparison window is one fixed week in both languages, spelled “7d” and “Vorwoche”. |
| `2_6_years_younger_than_your_calendar_age` | Pass the formatted age difference and a separate integer for agreement. Use 1 when the formatter displays the whole number one, otherwise 0. This preserves decimal commas and gives “1 Jahr” and “2,6 Jahre”. |
| `23_10_06_50_good`, `fresh_9_sets_in_7_days`, `loaded_14_sets_in_7_days`, `recovering_6_sets_in_7_days` | Pass a localized status. The three set summaries independently inflect the sets and days. |
| `bedtime_within_35_min_on_5_of_7_nights` | The total nights control the noun. German puts the time tolerance last and uses ±. |
| `last_7_days`, `last_14_days`, `of_7_nights`, `night_3_of_7_sat_dec_12` | Day and night counts inflect. The night index always labels one particular night. The shorter German seven-day label keeps its reviewed wording. |
| `7h_32m_on_average`, `7h_32m_total`, `max_heart_rate_188_bpm_sleep_need_7h_45m` | One formatted duration carries both hours and minutes. Use the reference’s compact unit style per language. The longer German heart-rate wording awaits its frame check. Single-unit, abbreviated minute labels keep “min” in the format. |
| `three_questions_about_20_seconds`, `trying_again_in_30_seconds_you_stay_signed_i` | Seconds inflect, including at the end of the countdown. Three questions describes the fixed check-in design. |
| `request_id_a81f_c2`, `nothing_called_padel`, `synced_07_12_apple_health_garmin` | The diagnostic identifier, quoted search text and source list are fixture values. The translation owns punctuation and quotation marks. |
| `build_42_december_2026`, `version_17_dec_2026` | Build identifiers retain their spelling. The caller’s date formatter supplies the build month and year, with a wide month in English and an abbreviated month in German (“Dez. 2026”). Format the version date as a whole date. |
| `1_what_ryft_processes`, `2_why`, `3_your_rights` | Fixed section titles keep their numbers. Weekday tile names, the three promises, and instructions about two taps are also fixed copy. |
