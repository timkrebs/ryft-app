# RFT-194 · review

Reviewed commit 8466d0f9; fixes in the second commit.

## code-reviewer
- **Blocking, fixed:** `NocturneTodaySleepA11yTests` didn't know the ⓘ elements. The order table now has
  `today.guide.*` after the gauge and after each tile; the one-element check leaves them out.
- **Fixed:** the guide showed the raw row while the tile showed a withheld Recovery, an estimate or an earlier day.
  `ScoreGuideContent.Shown` now carries the tile's Recovery, the "Estimated" caption and the day's name.
- **Fixed:** relaxed heights. The scored pair is exactly 124 again. The calibrating pair is 124–144 and alike.
- **Fixed:** the orbit's ⓘ opens at the top, so "Readiness and Recovery" is read first. The scroll waits 80 ms, not one yield.
- **Fixed (nits):** `.PHONY` typo, the catalog comment for `"%@, all out"`, the file header.
- **Kept:** "1 to 100", as the brief says it.

## ui-validator (from the shots, read-only)
- **Fixed:** every row in a card had the same weight. What a score measures stays primary; the scale, what moves it and
  the notes are secondary.
- **Fixed:** the German "Sie verbindet" could read as formal address. The English no-HRV sentence now reads "When
  Recovery is shown, it uses the other inputs that arrived."
- **Kept:** the Readiness/Recovery overlap between the side-by-side card and the sections (the brief asks for both).
  Kept the German hyphenation at AX3.
- **Older than this change:** the strain value at AX3 is smaller than its caption.

## Decisions (ios-lead)
- Codex turned the strain needle blue from 18. Reverted: Volt is the ruler needle's position mark at every value, not
  a success colour (`check-accent-use.py`: "Volt only in its marks").
- The tile ⓘ goes inline after the title, with the series under it. The alternatives didn't work: a corner glyph sits
  in 14 pt padding under a 24 pt radius, where the sparkline is. Sizing the title for a 44 pt slot reshuffled the tiles
  and let the title shrink. The hit target is an overlay, so no row grows for it.

## Codex r1 (on 54e154c), fix round
Every finding was checked with a test that failed on 54e154c before the fix:
- **High, Readiness opened above its section:** `ScoreGuideRoutesTests` (Readiness heading at 326 pt, Recovery's Back
  at y −453). All four routes now anchor their section once it's laid out, VoiceOver lands on the section heading after
  the push, and the plain row opens at the top.
- **Pending orbit had no entry:** `thePendingOrbitOffersReadiness`. The ⓘ now follows "Scoring your night…".
- **Hit area covered the tile titles:** `theTileTargetLeavesTheTitle` / `theOrbitTargetLeavesTheLabelRow`. The target
  now starts at the glyph and reaches trailing. The strain row keeps 44 pt before its value, or it stacks
  (`theStrainTargetClearsTheValueOnAnEarlierDay`).
- **Readiness, Recovery and Sleep copy (EN, DE):** follows `internal/scoring`, with assertions in `ScoreGuideTests`.
- **No-HRV note missing during calibration:** fixed, with a `.blockedEarly` assertion.
- **Sleep minutes:** the guide uses the tile's minutes.
- **VoiceOver dropped all-out Strain:** `WidgetNocturneTests` and `TodayNocturneTests`.
- **TestFlight notes:** no "sends everything" claim. Product names appear only as data sources from `trackers.json`.

Review of the fix round:
- **code-reviewer, blocking, fixed:** `OrbitGaugeTodayTests` still expected the old `.night` speech.
- **code-reviewer, should-fix, fixed:** the strain value's clearance.
- **code-reviewer, nit, fixed:** the German "beruht sie allein" now reads "geht sie allein … aus".
- **ui-validator:** nothing blocking. The German "40 / %" break is fixed with no-break spaces.

### Decisions
- **Pinned header, guide only (`SubpageScaffold(pinsHeader:)`).** This departs from DG-6, where a pushed page's header
  scrolls with the page. The brief needs Back visible while the page opens part-way down. Every other page keeps DG-6.
- **Garmin Connect and Oura stay in the public notes.** They are named only as data sources, which the brief allows
  because the catalog names them. Codex asked for generic wording.
- **Sleep debt and naps stay in the Sleep copy.** The served `sleep_need_debt_min` / `sleep_need_nap_min` back them.

## Codex r2 (on 4dc6980), the last fix round
Each fix has a test that failed on 4dc6980 plus this round's no-behaviour refactor (a `locale` on `ScoreGuideContent`, the
pending title line as `TodayPendingTitleLine`). The red log is `build/r2-red.log` (not committed).
1. **Strain's ⓘ opened in Sleep.** `eachRouteOpensAtItsSection` now runs scored and with no score at 390 × 844, with no
   "at the end" escape. Red: Strain (both) and Sleep (no score); from Today, Strain. Fix: opened at a section, the guide
   has room under the last one: the viewport less the last section's and the footer's heights. It measures sizes only;
   measuring a position in a named space looped ("Geometry action is cycling") and stalled the test.
2. **Copy, EN and DE.** `readinessAndRecoveryCopyIsComplete` (both languages) needs these phrases: the adjustment's 14
   to 21, up to 10 points, between 1 and 100, Recovery's 7 days and its bands, and "only measured sleep counts".
3. **Estimated sleep.** `sleep_estimated` is decoded (absent → false) and survives the day cache
   (`sleepEstimatedDecodesOnlyWhenPresent`, fixture `daily_score_estimated_sleep.json`, built from the brief's contract
   summary because `../plattform` isn't readable from this session). `anEstimatedNightIsNotARecoveryInput` (EN, DE):
   Slept and the performance carry "Estimated from time in bed", Recovery has no sleep row, and Readiness says it starts
   from Recovery alone. `aMeasuredNightStaysARecoveryInput` covers the absent key.
4. **The ⓘ covered the stacked title.** `theStackedTargetLeavesTheWordsAbove` (AX1, pending and settled) hosts the row
   under a marker, measures the words from the top, and taps their last line (not the guide) and the glyph (the guide).
   Fix: stacked, the glyph's line is 44 pt high.
5. **German %.** `percentValuesFollowTheLocale`: "82 %" with a no-break space. The value rows use `IntegerFormatStyle`'s
   percent in the region's format. `%lld%%` is gone from the catalog (only the guide used it).

Review of the round:
- **code-reviewer, should-fix, fixed:** "Readiness is Recovery alone" contradicted the strain adjustment that follows it.
  The text now says "starts from", as the German does.
- **code-reviewer, should-fix, fixed:** the German now says "Basiswerte … ermitteln", as the rest of the app does.
- **code-reviewer, nits:** fixed the always-true glyph check and the missing `#Preview` for `TodayPendingTitleLine`.
  **Kept:** the data export now writes `sleep_estimated` (false when absent), because it exports the score as stored.

### Decisions
- **Numbers follow the region, words the app language.** On this simulator (English app, German region) the guide shows
  "82 %". That is the app's rule (`OrbitGaugeBandTests`). The older tests that built the guide with `Locale.current` now
  pass `en_US`, or compare against the region's format.
- **The runout only when opened at a section.** From the plain row the page ends at the footer, as before.

## Local test runs (iPhone 18 Pro simulator, iOS 27.2)
These pass: ScoreGuideTests, TodayNocturneTests, OrbitGaugeBandTests, and the rest of NocturneTodaySleepA11yTests and
TodayTwoUpTileTests.

Three tests fail locally, and fail the same way on an unmodified origin/main build here, because this checkout has no
Satoshi fonts (`make fonts` was refused): the AX3 tile width (350.67), "no caption below 80 %" and "pair captions alike".
CI fetches the fonts.

**Update, fix round:** Satoshi is now installed in this worktree. Every class touched in that round passes locally, one
class at a time:
- `TodayTwoUpTileTests`, which covers the three tests above;
- `ScoreGuideRoutesTests`, `ScoreGuideTests`, `WidgetNocturneTests`, `OrbitGaugeLockedWidgetTests`;
- `TodayNocturneTests`, `NocturneTodaySleepA11yTests`.

`make lint` is green.
