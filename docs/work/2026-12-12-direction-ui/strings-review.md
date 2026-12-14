# Direction strings: German review

Reviewed 2026-12-12 against `strings.json` (527 keys, English and Deutsch). Scope per the owner prompt: tone ("du", calm, precise), glossary, grammar, anglicisms, consistency between keys, and length risk. Read-only: English text, keys and `strings.json` are unchanged. `decisions.md` is not edited here; copy rows 1 to 29 into it when the owner accepts them.

Length is counted in characters (Unicode) for the German string, current against proposed. No Figma frame was measured, so "check frame" means the German-mode frame needs a look before the change lands.

## 1. Summary

**Keys reviewed:** 527 (every entry).

**Corrections proposed:** 29 keys. Each key has one primary kind.

| Kind | Keys |
|---|---|
| Tone (du, calm) | 2 |
| Wrong term vs glossary or Apple UI | 2 |
| Grammar or typo | 4 |
| Anglicism | 8 |
| Inconsistency between keys | 8 |
| Accuracy or meaning (added kind) | 5 |
| **Total** | **29** |

**By length:**

| Length change | Keys | Status |
|---|---|---|
| Same or shorter (0 to -9) | 11 | Apply |
| Longer by 1 to 3 | 12 | Apply after a frame check |
| Longer by 5 or more | 6 | Hold until a frame check: rows 9, 13, 16, 18, 19, 21 |

**Checked and clean:** no formal "Sie" or "Ihr" forms; "du" is used throughout. No other wearable brand is named as a comparison (section 4). Glossary terms Heute, Training, Ernährung, Gesundheit, Erholung, Belastung, Bereitschaft, Schnell-Log and Neuigkeiten are used correctly, except row 13.

## 2. Proposed corrections

Rows 1 to 21 are the substantive changes. Rows 22 to 29 are one anglicism batch (the verb "loggen"), which is a team decision. The glossary keeps the noun "Log" (Schnell-Log, KI-Log), and that is not changed.

| # | Key | English (unchanged) | Current German | Proposed German | Kind | Reason | Length (chars) |
|---|---|---|---|---|---|---|---|
| 1 | `couldn_t_load_this_page` | Couldn’t load this page | Seite konnte nicht laden | Seite nicht geladen | Grammar | "laden" has no object; "geladen werden" is missing. This is the shortest correct form. | -5 |
| 2 | `updating_last_synced_07_12` | Updating · last synced 07:12 | Aktualisiere · letzter Sync 07:12 | Aktualisierung · letzter Sync 07:12 | Grammar | "Aktualisiere" is an imperative, shown on a status line. The noun is the status. | +2 (check frame) |
| 3 | `recovery_is_ready` | Recovery is ready | Erholung ist da | Erholung bereit | Grammar | "ist da" means "is here", not "ready". "bereit" matches the ready state. | 0 |
| 4 | `none` | None | Keiner | Keine | Grammar | "Keiner" agrees with a masculine noun that this label does not show. "Keine" is neutral. Check the antecedent in Figma. | -1 |
| 5 | `peaking` | Peaking | Hoch | Spitze | Inconsistency | `high` is also "Hoch", so two different states read the same. | +2 (check frame) |
| 6 | `what_shapes_it` | What shapes it | Was es prägt | Was sie prägt | Inconsistency | `what_moved_it` uses "sie" for the same subject. The pronoun must match its noun. Check the referent in Figma. | +1 (check frame) |
| 7 | `build_42_december_2026` | Build 42 · December 2026 | Build 42 · Dezember 2026 | Build 42 · Dez. 2026 | Inconsistency | Every other German date uses "Dez.". | -4 |
| 8 | `continue_with_google` | Continue with Google | Mit Google fortfahren | Mit Google anmelden | Inconsistency | Matches "Mit Apple anmelden" (`sign_in_with_apple`), the sign-in row. The English stays "Continue". | -2 |
| 9 | `last_7_days` | Last 7 days | 7 Tage | Letzte 7 Tage | Inconsistency | `last_14_days` is "Letzte 14 Tage"; this key drops "Letzte". HOLD: the label may be a tile. | +7 (hold) |
| 10 | `outdoor_ride` | Outdoor ride | Radfahrt draußen | Outdoor-Rad | Inconsistency | `indoor_ride` is "Indoor-Rad". Same pattern now. | -5 |
| 11 | `outdoor_run` | Outdoor run | Lauf draußen | Outdoor-Lauf | Inconsistency | Matches the "Outdoor-/Indoor-" pattern in row 10. | 0 |
| 12 | `save_to_apple_health` | Save to Apple Health | In Apple Health sichern | In Apple Health speichern | Inconsistency | "Save" is "Speichern" in every other key (`save`, `save_sleep`, `save_check_in`). | +2 (check frame) |
| 13 | `strain_yesterday` | Strain yesterday | Last gestern | Belastung gestern | Wrong term | Glossary: Strain = Belastung. "Last" is a different German word. HOLD: length, check frame. | +5 (hold) |
| 14 | `change_what_ryft_can_read_in_the_health_app_` | Change what RYFT can read in the Health app under Sharing → Apps. | …unter Teilen → Apps. | …unter Freigabe → Apps. | Wrong term (iOS UI) | The Health app's sharing tab must carry the label of the German iOS screen, so the instruction can be followed. VERIFY on a device set to German. | +2 (check frame) |
| 15 | `unlocks_everything_above` | Unlocks everything above | Schaltet alles oben frei | Umfasst alles oben | Tone | "freischalten" is the "unlock" hype that the voice rules exclude. The plan simply lists what it includes. | -6 |
| 16 | `how_hard_was_it` | How hard was it? | Wie hart war es? | Wie anstrengend war es? | Tone | "hart" is blunt. The effort scale elsewhere is "Anstrengung" (`yesterday_strength_55_min_effort_7`). HOLD: length, check frame. | +7 (hold) |
| 17 | `bedtime_within_35_min_on_5_of_7_nights` | Bedtime within 35 min on 5 of 7 nights | Bettzeit in 5 von 7 Nächten auf 35 min genau | Bettzeit in 5 von 7 Nächten ±35 min | Accuracy | "auf 35 min genau" says "accurate to 35 min", a different claim from "within 35 min". "±35 min" is exact and shorter. | -9 |
| 18 | `max_heart_rate_188_bpm_sleep_need_7h_45m` | Max heart rate 188 bpm · Sleep need 7h 45m | Max. Puls 188 · Schlafbedarf 7 h 45 | Max. Puls 188 bpm · Schlafbedarf 7 h 45 min | Accuracy | "bpm" and the minute unit are dropped, so "45" is an unlabelled number. "bpm" is a unit and stays. HOLD: length, check frame. Note: "Max. Puls" differs from "Maximalpuls" (`max_heart_rate`); the owner picks one. | +8 (hold) |
| 19 | `readiness_estimate` | Readiness estimate | Bereitschaft | Geschätzte Bereitschaft | Accuracy | The English says "estimate". The German drops it, and the estimate is how a number without a device is marked. HOLD: length, check frame. | +11 (hold) |
| 20 | `english` | English | Deutsch | English | Accuracy (verify) | This is the English option of the language picker. Language names are shown in their own language, so "Deutsch" here reads as the German option. VERIFY the key's use in Figma before changing. | 0 |
| 21 | `renews_until_cancelled_terms_privacy_policy` | Renews until cancelled. Terms · Privacy Policy | Bis zur Kündigung. Bedingungen · Datenschutz | Verlängert sich, bis du kündigst. Bedingungen · Datenschutz | Accuracy | Price footnote. "Bis zur Kündigung" does not say the plan renews automatically, which should be explicit near a price. HOLD: the footnote may wrap, check frame. | +15 (hold) |
| 22 | `log_a_meal_from_a_photo` | Log a meal from a photo. | Mahlzeit per Foto loggen. | Mahlzeit per Foto erfassen. | Anglicism | "loggen" is an anglicised verb. "erfassen" is the German verb. | +2 |
| 23 | `log_a_workout_a_meal_or_a_note` | Log a workout, a meal or a note | Workout, Mahlzeit oder Notiz loggen | Workout, Mahlzeit oder Notiz erfassen | Anglicism | As row 22. | +2 |
| 24 | `log_meal` | Log meal | Loggen | Erfassen | Anglicism | Button verb. | +2 |
| 25 | `log_meals_and_follow_your_targets` | Log meals and follow your targets. | Mahlzeiten loggen und Ziele verfolgen. | Mahlzeiten erfassen und Ziele verfolgen. | Anglicism | As row 22. | +2 |
| 26 | `log_workouts_and_track_your_strength` | Log workouts and track your strength. | Workouts loggen und Kraft verfolgen. | Workouts erfassen und Kraft verfolgen. | Anglicism | As row 22. | +2 |
| 27 | `log_your_first_meal_to_see_today_s_balance` | Log your first meal to see today’s balance. | Logge eine Mahlzeit für die Bilanz. | Erfasse eine Mahlzeit für die Bilanz. | Anglicism | Imperative (du). As row 22. | +2 |
| 28 | `nothing_logged_yet` | Nothing logged yet | Noch nichts geloggt | Noch nichts erfasst | Anglicism | Participle with the same length. | 0 |
| 29 | `try_another_word_or_log_it_as_other` | Try another word, or log it as Other. | Anderes Wort, oder als Sonstiges loggen. | Anderes Wort, oder als Sonstiges erfassen. | Anglicism | As row 22. | +2 |

Not changed on purpose: `quick_add` (Schnell-Log) and `ai_log` (KI-Log) keep the noun "Log" as the glossary sets it. `great` ("Super") is informal, but it is a state on a scale and the English is equally informal. `try_again` ("Nochmal") is the calm short form. `log_meal_tile` ("Mahlzeit") is a tile form.

## 3. Keys with sample values and format placeholders

Build these from fixture values with format strings and locale formatters. Rules that apply across the list:

- **Plurals.** German has a singular for 1 (Tag, Satz, Aktivität, Quelle, Nacht, Sekunde, Jahr). Decimals always take the plural. "Lebensmittel" does not change. Each plural case needs its own variant in the catalog.
- **Number format.** German thousands use "." and decimals use ",". English is the other way round.
- **Percent.** Put a non-breaking space (U+00A0) before "%" in German.
- **Duration.** German "h" and "min" are separated by spaces ("7 h 32 min"). English "7h 32m" differs. Use a duration formatter per locale.
- **Dates.** German day-month with dot and weekday ("Sa., 12. Dez."). Tiles use the short weekday with no dot ("Sa"). Keep these as two forms.

| Key | German now | Format placeholder | Care |
|---|---|---|---|
| `12_vs_prior_7d` | +12 % ggü. Vorwoche | `+%lld %% ggü. Vorwoche` | NBSP before %; "7d" becomes "Vorwoche". |
| `18_foods` | 18 Lebensmittel | `%lld Lebensmittel` | No German plural. English needs "1 food" / "18 foods". |
| `1_845_of_2_382_kcal` | 1.845 von 2.382 kcal | `%@ von %@ kcal` | Thousands ".". Unit kcal stays. |
| `eaten_1_845_used_2_382` | Gegessen 1.845 · Verbraucht 2.382 | `Gegessen %@ · Verbraucht %@` | Thousands ".". |
| `goal_10_000` | ZIEL 10.000 | `ZIEL %@` | Thousands "."; uppercase tag stays uppercase. |
| `of_10_000` | von 10.000 | `von %@` | Thousands ".". |
| `23_10_06_50_good` | 23:10 – 06:50 · Gut | `%@ – %@ · %@` | Times are the same in both languages (24 h, colon). Only the status word is translated. |
| `bed_by_22_50` | Ins Bett bis 22:50 | `Ins Bett bis %@` | Time at the end in German; English starts with the time. |
| `in_bed_by_22_50_for_a_full_night` | Bis 22:50 im Bett für eine volle Nacht. | `Bis %@ im Bett für eine volle Nacht.` | Time mid-sentence. |
| `2_6_years_younger_than_your_calendar_age` | 2,6 Jahre jünger als dein Kalenderalter | `%@ Jahre jünger als dein Kalenderalter` | Decimal ","; decimals take the plural. A whole 1 needs "1 Jahr jünger". |
| `calendar_age_31` | Kalenderalter 31 | `Kalenderalter %lld` | No plural. |
| `5_2_h_per_week` | 5,2 h pro Woche | `%@ h pro Woche` | Decimal ","; "h" stays. |
| `run_5_0_km` | Lauf · 5,0 km | `Lauf · %@ km` | Decimal ","; "km" stays. |
| `60_min_before_bedtime` | 60 min vor der Bettzeit | `%lld min vor der Bettzeit` | "min" stays. |
| `strength_upper_body_55_min` | Kraft · Oberkörper · 55 min | `Kraft · Oberkörper · %lld min` | "min" stays. |
| `yesterday_strength_55_min_effort_7` | Gestern · Kraft · 55 min · Anstrengung 7 | `Gestern · Kraft · %lld min · Anstrengung %lld` | Effort is 1 to 10; no plural. |
| `target_150_min` | ZIEL 150 min | `ZIEL %lld min` | Uppercase tag. |
| `of_150_min` | von 150 min | `von %lld min` | "min" stays. |
| `7h_32m_on_average` | Ø 7 h 32 min | `Ø %@` (duration) | "Ø" is German only. Word order differs: German "Ø" first, English "on average" last. |
| `7h_32m_total` | 7 h 32 min gesamt | `%@ gesamt` | "gesamt" follows the duration. |
| `82_a_good_day_for_a_hard_session` | 82 % · guter Tag für eine harte Einheit. | `%lld %% · guter Tag für eine harte Einheit.` | NBSP before %. |
| `max_heart_rate_188_bpm_sleep_need_7h_45m` | Max. Puls 188 · Schlafbedarf 7 h 45 (see row 18) | `Max. Puls %lld bpm · Schlafbedarf %@` | Units are missing today. |
| `after_7_nights` | Nach 7 Nächten | `Nach %lld Nächten` | Dative plural. "Nach 1 Nacht" is singular. |
| `recovery_appears_after_7_nights` | Erholung erscheint nach 7 Nächten. | `Erholung erscheint nach %lld Nächten.` | Dative plural; "nach 1 Nacht". |
| `your_scores_sharpen_over_your_first_7_nights` | Deine Scores schärfen sich in 7 Nächten. | `… in %lld Nächten.` | Dative plural; "in 1 Nacht". |
| `of_7_nights` | von 7 Nächten | `von %lld Nächten` | The total is fixed at 7; plural follows the total. |
| `bedtime_within_35_min_on_5_of_7_nights` | Bettzeit in 5 von 7 Nächten ±35 min (row 17) | `Bettzeit in %lld von %lld Nächten ±%lld min` | "in 1 von 7 Nächten" is correct. |
| `2_activities` | 2 Aktivitäten | `%lld Aktivitäten` | Plural: "1 Aktivität" / "2 Aktivitäten". |
| `7_days` | 7 Tage | `%lld Tage` | Plural: "1 Tag" / "7 Tage". Strongest plural case. |
| `last_7_days` | 7 Tage (proposed row 9) | `Letzte %lld Tage` | Plural rule as above; "Letzter Tag" for 1. |
| `last_14_days` | Letzte 14 Tage | `Letzte %lld Tage` | "Letzter Tag" for 1, not "Letzte 1 Tag". |
| `next_update_in_6_days` | Nächstes Update in 6 Tagen | `Nächstes Update in %lld Tagen` | Plural: "in 1 Tag". |
| `fresh_9_sets_in_7_days` | Frisch · 9 Sätze in 7 Tagen | `%@ · %lld Sätze in %lld Tagen` | Two plurals: "1 Satz", "in 1 Tag". Each needs its own variant. |
| `recovering_6_sets_in_7_days` | Erholend · 6 Sätze in 7 Tagen | `%@ · %lld Sätze in %lld Tagen` | As above. |
| `loaded_14_sets_in_7_days` | Belastet · 14 Sätze in 7 Tagen | `%@ · %lld Sätze in %lld Tagen` | As above. |
| `total_sets` | Sätze gesamt | (none) | No number in the key. |
| `last_sync_07_12_2_sources` | Letzter Sync 07:12 · 2 Quellen | `… · %lld Quellen` | Plural: "1 Quelle" / "2 Quellen". |
| `trying_again_in_30_seconds_you_stay_signed_i` | Neuer Versuch in 30 Sekunden. | `Neuer Versuch in %lld Sekunden.` | Plural: "in 1 Sekunde". |
| `up_6_from_yesterday` | 6 mehr als gestern | `%lld mehr als gestern` | Number first; no plural. |
| `version_17_dec_2026` | Version vom 17. Dez. 2026 | `Version vom %@` | Date in dative with "vom". English "17 Dec 2026" has different order. |
| `build_42_december_2026` | Build 42 · Dez. 2026 (row 7) | `Build %lld · %@` | Build number stays. |
| `as_of_sat_dec_12` | Stand Sa., 12. Dez. | `Stand %@` (date) | Day-first date with weekday and dot. |
| `sat_dec_12` | Sa., 12. Dez. | date | As above. |
| `thu_dec_10` | Do., 10. Dez. | date | As above. |
| `today_dec_12` | Heute, 12. Dez. | `Heute, %@` (date) | As above. |
| `today_sat_dec_12` | Heute · Sa., 12. Dez. | `Heute · %@` (date) | As above. |
| `last_night_sat_dec_12` | Letzte Nacht · Sa., 12. Dez. | `Letzte Nacht · %@` (date) | As above. |
| `night_3_of_7_sat_dec_12` | Nacht 3 von 7 · Sa., 12. Dez. | `Nacht %lld von %lld · %@` | Index: "Nacht" stays singular. |
| `today_07_12`, `last_sync_07_12`, `offline_data_from_07_12`, `couldn_t_update_data_from_07_12`, `synced_07_12_apple_health_garmin` | Time 07:12 in each | `%@` (time, 24 h) | Times identical in both languages. |
| `range_61_75` | Spanne 61 – 75 | `Spanne %lld – %lld` | Plain numbers; en dash with spaces. |
| `of_10` | von 10 | `von %lld` | No plural. |
| `request_id_a81f_c2` | Request-ID a81f…c2 | `Request-ID %@` | Code, not translated. |
| `mon`, `tue`, `wed`, `thu`, `fri`, `sat`, `sun` (tiles) | Mo, Di, Mi, Do, Fr, Sa, So | locale short weekday | Tile form has no dot. Date forms use "Sa.,". |
| `kcal_day`, `g_day` | kcal/Tag, g/Tag | unit labels only | Invariant units. |
| `1_what_ryft_processes`, `2_why`, `3_your_rights` | list numbers | none | Not sample values. |

**Formatting differences from English (text is not translated):**

- "1,845" / "2,382" (en) become "1.845" / "2.382" (de).
- "10,000" (en) becomes "10.000" (de).
- "2.6" / "5.2" / "5.0" (en) become "2,6" / "5,2" / "5,0" (de).
- "Sat, Dec 12" (en) becomes "Sa., 12. Dez." (de). "17 Dec 2026" becomes "17. Dez. 2026".
- "7h 32m" (en) becomes "7 h 32 min" (de). English itself uses "55 min" and "150 min", so English is mixed. The German keeps one style. Do not change the English.
- "82 %" and "+12%" (en) become "82 %" and "+12 %" (de).
- Times ("23:10", "07:12", "22:50") and the en dash in ranges are the same in both.

Units "h", "min", "kcal", "km", "bpm" and "%" are not translated. The German forms are the same letters. The only real problem is the dropped "bpm" and "min" in row 18.

## 4. Not German, not translated, or brand concerns

**Brand check:**

- No other wearable brand is named as a comparison. A case-insensitive search of all German and English values found no other wearable brand.
- The one data-source brand used in the strings (five keys) appears only as a data source, and each use is factual.
- Borderline, no change proposed: `sleep_and_hrv_arrive_straight_from_garmin_co` says "ohne Umweg über Apple Health" ("without the detour through Apple Health"). It compares two data routes, not wearable brands, and the English says the same. The owner decides whether it stays.

**Not German:**

- `english`: value "Deutsch" (row 20). Verify before changing.
- No other English word is left where German is expected.

**Anglicisms kept on purpose** (team vocabulary, consistent across keys): Check-in, Sync, Workout(s), Coach, Score(s), Support, Build, Health (app name), Request-ID, Feedback, Plus, RYFT Age, Trailrun, Bowl, Fitter, Indoor-/Outdoor-, KI-Log and Schnell-Log (noun). Optional if the owner wants them German: "Event" (`prepare_for_an_event`), "Update" (`next_update_in_6_days`), "Briefing" (`morning_briefing`), "Session-Layout" (`session_layout`). I have not proposed these.

**Untranslated where it should be:** none beyond row 18 (the dropped "bpm" and "min").

**Length notes (not proposed):** `lats` ("Latissimus", +6) and `resp_rate` ("Atemfrequenz", +2) may need a frame check if the tile is narrow.

**Points to verify, not blockers:**

- Row 14: the Health app's German sharing-tab label (on a German-language device).
- Row 20: how Figma uses `english`.
- Rows 4 and 6: the antecedent of "Keiner" and the referent of "sie" / "es" (Figma).
- Rows 9, 13, 16, 18, 19, 21: length holds (German-mode frame).
