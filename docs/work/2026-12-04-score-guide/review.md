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
