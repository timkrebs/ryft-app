# Compare: captures against Figma

One line per screen: node, capture, and "matches" or the remaining differences with their reason. Captures are made by
`make direction-shots` (393 × 852 pt at 3x, Inter, 8-bit sRGB) into `build/direction-shots/`. They are compared by
`scripts/direction-compare.py`, which follows D-L5: 1 pt = 1 px, exact colour on flat fills, geometry within 1 pt, and the
status bar and home indicator left out.

## Slice 1

Slice 1 has no Figma frame. The specimen is checked against the token table instead (`--specimen`): all ten token
colours sit at the centres of the colour strip, x = 22 pt, directly under the safe area. The pipeline (crop, downsample,
edges, difference image) is run once against a 1x reference made from a capture.

| Screen | Node | Captures | Result |
|---|---|---|---|
| Specimen (Debug) | none | `specimen-{en,de}-{default,ax3}.png` | `--specimen`: PASS on all four. The strip's top is at 59 pt, and all ten centres are exact, in 8-bit sRGB with no conversion. Pipeline: PASS (213 pairs, 56 flat fills, 0 differing pixels in the compared area). Known: the `cloud` square is the same colour as its ground, so it can't be seen, by design. The band under the status bar is `#F3F3F5` (D-L27, left out). |

Known differences that later slices will meet (D-L14, D-A7):
- The status bar, the Dynamic Island and the home indicator are system chrome. The launch screen is dark (entry.md R5).
- The glass blur is matched to Figma's convention (D-L7, D-L21), but measured only from slice 2, against the tab bar
  and circle button screenshots.

## Slice 2 · Components

The lead’s round 4 English capture (`build/scratch/shots-en.xcresult`, iPhone 15 Pro, iOS 27.2) contains all 31 component slugs. The strict test build succeeded and all 28 Direction tests passed. Nine of the 19 slugs with a reference pass comparison. The other ten have 98 diagnostics. Across the 56 variants, 16 match, 28 differ for the reasons recorded below, zero have an identified fixable difference and 12 lack a reference PNG. Coordinates and ink widths use the 1× comparison scale. Sample pairs give capture first and Figma second.

| Component | Variant | Node | Result |
|---|---|---|---|
| tab-bar | Active=Today | `131:541` | Accepted glass and shadow rendering. 11 differences (3 geometry, 1 flat fill, 7 extra regions). |
| tab-bar | Active=Train | `131:560` | Accepted glass and shadow rendering. 12 differences (2 geometry, 1 missing region, 9 extra regions). |
| tab-bar | Active=Fuel | `131:579` | Accepted glass and shadow rendering. 16 differences (6 geometry, 10 extra regions). |
| tab-bar | Active=Health | `131:598` | Accepted glass and shadow rendering. 14 differences (4 geometry, 2 flat fills, 8 extra regions). |
| circle-button | Icon=Back | `131:632` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Close | `131:637` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=More | `131:642` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Plus | `131:649` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Share | `131:654` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Calendar | `131:659` | Lower disk at its centre x and set y 53 is #F4F4F4 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Info | `131:665` | Lower disk at its centre x and set y 53 is #F4F4F5 vs #F6F6F7. Accepted baked disk shadow. |
| circle-button | Icon=Settings | `131:671` | Lower disk at its centre x and set y 53 is #F4F4F5 vs #F6F6F7. Accepted baked disk shadow. |
| progress | Step=1 | `131:680` | matches |
| progress | Step=2 | `131:687` | matches |
| progress | Step=3 | `131:694` | matches |
| progress | Step=4 | `131:701` | matches |
| progress | Step=5 | `131:708` | matches |
| progress | Step=6 | `131:715` | matches |
| toggle | State=On | `131:724` | On thumb shadow at (55, 52) is #F0F0F2 vs #F1F1F3. Accepted baked thumb-shadow approximation. |
| toggle | State=Off | `131:727` | Off thumb shadow at (110, 49) is #B5B5BC vs #B4B4BC. Its exposed track region starts at x 112 vs 109. Accepted baked thumb-shadow approximation. |
| select-row | Kind=Radio, Selected=No, Lines=1 | `131:732` | Title ink is 83 vs 86 pt wide. Its top is 1 pt low and its bottom matches. Widths unexplained, accepted. |
| select-row | Kind=Radio, Selected=No, Lines=2 | `131:736` | Title ink is 83 vs 86 pt wide. Supporting ink is 91 vs 93 pt wide and both its vertical edges match. Widths unexplained, accepted. |
| select-row | Kind=Radio, Selected=Yes, Lines=1 | `131:741` | Title ink is 83 vs 86 pt wide. Its top is 1 pt low and its bottom matches. Widths unexplained, accepted. |
| select-row | Kind=Radio, Selected=Yes, Lines=2 | `131:748` | Title ink is 83 vs 86 pt wide. Supporting ink is 91 vs 93 pt wide and both its vertical edges match. Widths unexplained, accepted. |
| select-row | Kind=Check, Selected=No, Lines=1 | `131:756` | Title ink is 83 vs 86 pt wide. Its top is 1 pt low and its bottom matches. Widths unexplained, accepted. |
| select-row | Kind=Check, Selected=No, Lines=2 | `131:760` | Title ink is 83 vs 86 pt wide. Supporting ink is 91 vs 93 pt wide and both its vertical edges match. Widths unexplained, accepted. |
| select-row | Kind=Check, Selected=Yes, Lines=1 | `131:765` | Title ink is 83 vs 86 pt wide. Its top is 1 pt low and its bottom matches. Widths unexplained, accepted. |
| select-row | Kind=Check, Selected=Yes, Lines=2 | `131:772` | Title ink is 83 vs 86 pt wide. Supporting ink is 91 vs 93 pt wide and both its vertical edges match. Widths unexplained, accepted. |
| chip | State=Default | `131:787` | matches |
| chip | State=Active | `131:790` | matches |
| chip | State=Dot | `131:793` | matches |
| button-primary | Standalone | `131:619` | matches |
| button-secondary | Standalone | `131:622` | Centred label is 181 vs 185 pt wide. Width unexplained, accepted. |
| button-dark | Standalone | `131:625` | Centred label is 136 vs 139 pt wide. Width unexplained, accepted. |
| button-quiet | Standalone | `131:628` | matches |
| input-field | Standalone | `131:782` | matches. “Value” starts at (18, 31) in both. |
| segmented | Standalone | `131:799` | matches. Cloud begins at x 167 in both images. Both text runs pass. |
| card | Standalone | `131:805` | matches |
| banner | Standalone | `131:807` | Subtitle is 182 vs 186 pt wide. Width unexplained, accepted. |
| list-row | Standalone | `131:818` | “Notifications” is 88 vs 90 pt wide. Width unexplained, accepted. |
| list-row-two-lines | Standalone | `131:829` | built; no reference PNG (2026-12-13 budget) |
| metric-tile | Standalone | `131:841` | “Efficiency” is 61 vs 63 pt wide. Width unexplained, accepted. Accepted D-L6 styling adds a 6 pt Recovery dot at (95, 49) and specifies Carbon delta ink #151515 vs Figma Recovery #24A567. |
| stage-row | Standalone | `131:851` | built; no reference PNG (2026-12-13 budget) |
| macro-row | Standalone | `131:858` | built; no reference PNG (2026-12-13 budget) |
| notification | Standalone | `131:863` | built; no reference PNG (2026-12-13 budget) |
| ruler | Standalone | `131:871` | built; no reference PNG (2026-12-13 budget) |
| score-ring | Standalone | `131:876` | matches |
| dial | Standalone | `131:881` | matches |
| trend | Standalone | `131:887` | built; no reference PNG (2026-12-13 budget) |
| bars | Standalone | `131:891` | built; no reference PNG (2026-12-13 budget) |
| week-day | Standalone | `131:904` | built; no reference PNG (2026-12-13 budget) |
| sheet-header | Standalone | `131:910` | built; no reference PNG (2026-12-13 budget) |
| sleep-dial | Standalone | `138:1857` | Accepted Wake shadow falloff. The canvas contour differs by 2 pt at (241, 169) and up to 3 pt at (247, 162). The violet fill ends at y 134 in both. All six text runs pass. |
| empty-state | Standalone | `144:3515` | built; no reference PNG (2026-12-13 budget) |
| announcement-card | Standalone | `157:1769` | built; no reference PNG (2026-12-13 budget) |
| feature-row | Standalone | `157:1780` | built; no reference PNG (2026-12-13 budget) |

- At one pixel per point, the comparator measures the four ink edges of each text run with a 1 pt tolerance. One dominant core ink per run must match exactly, sampled before downsampling the 3× attachment. For the tiny “%”, the 1× reference has no opaque pixel. Node 131:849 supplies its expected #6C6C73.
- Local paint coverage places antialiased shape edges. Each visible canvas contour must have a corresponding edge within 1 pt in both directions.
- Flat fills and uniform rules use exact 8-bit sRGB samples. The diagnostic identifies the sample position in each image when the matched regions differ in position.
- Missing and extra regions fail. The side-by-side and amplified difference images retain all pixels. On shaded surfaces, multiple connected regions can come from the same shadow.

### Glass, shadows and instruments

All four lower tab bars sample #F3F3F4 at set coordinate (164 + 387i, 62), where i runs from 0 to 3. At y 80 the capture samples #F5F5F5 in all four. Figma samples #F3F3F4 for Today and #F4F4F4 for the others. Quick Add’s outer shadow at (355 + 387i, 80) is #DFDFE2 vs #DDDDE0 in all four. The active Health pill samples #E9E9ED at (1436, 41) in both images. With its dedicated trace the Today variant’s Train icon differs by one pixel in the red-below-128 mask, previously 67. [Tab-bar read](figma/components/tab-bar.tsx) · [Icon inventory](figma/icons-seen.md)

The tab-bar report compared 37 shape pairs, 16 text runs and 22 flat reference fills. The four variant rows account for 53 differences. Two geometry diagnostics span the full set and one flat-fill reference sample falls between variants. The full count is 17 geometry, 4 flat fills, 1 missing region and 34 extra regions. The extra regions start at y 27–47 along the shaded bar. The flat diagnostics compare the positions of matched regions, which can differ from the same-position samples above. Variant counts use reference coordinates for geometry, flat fills and missing regions, and capture coordinates for extra regions.

<details>
<summary>All 56 tab-bar differences from report.txt, in report order</summary>

```text
Geometry (x, y, w, h): expected (978, 33, 3, 4), found (979, 33, 4, 5)
Geometry (x, y, w, h): expected (1404, 26, 65, 50), found (1404, 26, 61, 50)
Geometry (x, y, w, h): expected (0, 4, 1564, 98), found (0, 0, 1564, 102)
Geometry (x, y, w, h): expected (76, 49, 218, 32), found (85, 51, 210, 20)
Geometry (x, y, w, h): expected (1212, 49, 210, 32), found (1202, 51, 210, 19)
Geometry (x, y, w, h): expected (440, 49, 59, 32), found (426, 51, 68, 19)
Geometry (x, y, w, h): expected (528, 49, 153, 32), found (544, 51, 139, 22)
Geometry (x, y, w, h): expected (825, 49, 145, 32), found (815, 51, 138, 19)
Geometry (x, y, w, h): expected (975, 49, 93, 32), found (1003, 51, 68, 22)
Geometry (x, y, w, h): expected (80, 70, 4, 3), found (59, 32, 2, 1)
Geometry (x, y, w, h): expected (1432, 37, 10, 9), found (1372, 41, 34, 6)
Flat fill: reference #E9E9ED at (1436, 41), capture #F4F4F5 at (1400, 43), region #F4F4F5 in (1372, 41, 34, 6)
Geometry (x, y, w, h): expected (1469, 96, 11, 6), found (1452, 0, 112, 31)
Flat fill: reference #F0F0F2 at (1472, 100), capture #F2F2F4 at (1549, 7), region #F2F2F4 in (1452, 0, 112, 31)
Geometry (x, y, w, h): expected (22, 49, 6, 15), found (91, 41, 38, 6)
Flat fill: reference #F6F6F7 at (23, 53), capture #F4F4F5 at (120, 43), region #F4F4F5 in (91, 41, 38, 6)
Geometry (x, y, w, h): expected (954, 70, 14, 7), found (842, 31, 2, 2)
Geometry (x, y, w, h): expected (996, 72, 3, 3), found (1230, 31, 2, 2)
Geometry (x, y, w, h): expected (988, 74, 7, 3), found (1356, 33, 18, 17)
Geometry (x, y, w, h): expected (0, 0, 1564, 44), found (822, 21, 240, 5)
Flat fill: reference #F2F2F4 at (781, 6), capture #F9F9F9 at (1059, 22), region #F9F9F9 in (822, 21, 240, 5)
Missing region (539, 70, 4, 3)
Extra region (539, 27, 140, 6)
Extra region (825, 27, 133, 6)
Extra region (1205, 27, 212, 6)
Extra region (449, 31, 45, 5)
Extra region (836, 31, 117, 5)
Extra region (1003, 31, 61, 5)
Extra region (1223, 31, 189, 5)
Extra region (88, 36, 42, 5)
Extra region (135, 36, 66, 5)
Extra region (207, 36, 61, 5)
Extra region (453, 36, 38, 5)
Extra region (547, 36, 41, 5)
Extra region (594, 36, 61, 5)
Extra region (840, 36, 64, 5)
Extra region (909, 36, 41, 5)
Extra region (1006, 36, 36, 5)
Extra region (1227, 36, 64, 5)
Extra region (1296, 36, 66, 5)
Extra region (1368, 36, 41, 5)
Extra region (134, 41, 63, 6)
Extra region (211, 41, 60, 6)
Extra region (456, 41, 32, 6)
Extra region (550, 41, 34, 6)
Extra region (598, 41, 60, 6)
Extra region (843, 41, 60, 6)
Extra region (908, 41, 39, 6)
Extra region (1009, 41, 36, 6)
Extra region (1230, 41, 60, 6)
Extra region (1295, 41, 63, 6)
Extra region (198, 42, 12, 5)
Extra region (585, 42, 12, 5)
Extra region (93, 47, 39, 4)
Extra region (908, 47, 37, 4)
Extra region (1295, 47, 109, 4)
FAIL: 56 differences
```

</details>

The circle set’s outer corner at (0, 76) now matches #F5F5F5. The first disk’s upper face at (40, 21) is #F9F9F9 vs #F9F9FA. Near its lower edge at (40, 53) it is #F4F4F4 vs #F6F6F7. The saved Back SVG confirms a drop shadow visible through a 72% white disk. Its filter extends 18 pt sideways, 12 above and 24 below. The component disk extends 24, 16 and 32 pt respectively. The circle disk, Quick Add and both toggle filter hashes are absent from the saved asset index. Their exact parameters remain unknown. The native toggle uses a 27 pt thumb on a 51 × 31 pt track. The active segment’s Cloud boundary now starts at x 167 in both images. Round 4’s fitted Off shadow gives #B5B5BC at (110, 49) against #B4B4BC in Figma, down from #BFBFC5 before the fit. Six region diagnostics remain across the two toggle states. [Back SVG](figma/assets/144-1547.svg) · [Effects and export bounds](figma/effects.md) · [Asset index](figma/assets/index.md)

The sleep dial’s violet fill beside Wake spans (112, 0, 138, 134) vs (113, 0, 137, 134) in x, y, width, height. All six text runs pass. The sole diagnostic is the outer canvas contour beside the Wake handle. Four reference contour points and one capture point lack a counterpart within 1 pt. Their nearest contour distances are 2–3 pt. At (247, 162) the shadow samples #F2F2F2 vs the #F5F5F5 canvas. This residual is consistent with the native shadow’s falloff at the SVG filter edge. [Sleep-dial read](figma/components/sleep-dial.tsx) · [Handle SVG](figma/assets/138-1478.svg)

### Text widths and optical size

All seven runs use the size, weight, text and zero tracking from their component reads. The registered bundle fonts identify themselves as Inter 4.001 (`git-66647c0bb`) with fixed optical size 18. The first width pair below is measured ink in the rebuilt PNG and the Figma PNG. The next three widths are Core Text glyph-path bounds in points, before rasterization. “Auto” uses the same revision’s variable font with optical size set to the text size, clamped to its supported 14–32 range. The last column uses a local Inter 3.015 (`git-7f5c04026`) comparison face at the same weight. That revision exposes weight and slant axes.

| Run | Size / weight | Capture / Figma ink | Bundled 18 | 4.001 auto | 3.015 |
|---|---|---:|---:|---:|---:|
| Connect another device | 16 / 600 | 181 / 185 | 181.18 | 182.43 | 184.35 |
| Sign in with Apple | 16 / 600 | 136 / 139 | 135.53 | 136.47 | 137.61 |
| Recommended for a 07:10 wake-up. | 11 / 400 | 182 / 186 | 182.26 | 185.50 | 185.33 |
| Notifications | 15 / 500 | 88 / 90 | 87.77 | 88.90 | 89.36 |
| Efficiency | 13 / 600 | 61 / 63 | 60.35 | 61.33 | 61.40 |
| Option title | 16 / 600 | 83 / 86 | 82.44 | 82.91 | 84.73 |
| Supporting line | 13 / 400 | 91 / 93 | 90.09 | 91.74 | 91.66 |

To distinguish face metrics from tracking, the same strings were rasterized with Core Text at 1× and 3×, aligned by translation and compared as foreground-coverage masks. The error is the RMS pixel difference divided by the RMS foreground coverage. Each model used the same search over subpixel origins and no horizontal stretching. Against Figma the seven errors range from **4.7–8.0% for Inter 3.015**, **14.8–53.7% for 4.001 with automatic optical size**, and **33.7–79.0% for the fixed 18 pt faces**. Even the best per-run tracking adjustments to the fixed face (+0.10 to +0.20 pt, tested in 0.05 pt increments) give 13.0–26.8%. For “Option title” specifically, the older face gives 4.7%, automatic optical size gives 45.1%, and adding 0.20 pt tracking gives 13.0%.

The review repeated the glyph-path measurement with Figma’s explicit tracking of 0 pt first, then positive tracking on the bundled 18 pt face. The 28 pt column uses the bundled face at the same text size and weight where available.

| Run | Tracking 0 | +0.10 pt | +0.15 pt | +0.20 pt | Bundled 28, tracking 0 |
|---|---:|---:|---:|---:|---:|
| Connect another device | 181.18 | 183.28 | 184.33 | 185.38 | 174.98 |
| Sign in with Apple | 135.53 | 137.23 | 138.08 | 138.93 | 130.85 |
| Recommended for a 07:10 wake-up. | 182.26 | 185.36 | 186.91 | 188.46 | — |
| Notifications | 87.77 | 88.97 | 89.57 | 90.17 | 84.00 |
| Efficiency | 60.35 | 61.25 | 61.70 | 62.15 | 57.95 |
| Option title | 82.44 | 83.54 | 84.09 | 84.64 | 80.07 |
| Supporting line | 90.09 | 91.49 | 92.19 | 92.89 | — |

**Text-width residuals: unexplained, accepted.** Individual tracking changes can reach individual widths. None of the tested bundled faces or tracking settings reproduces all seven runs. The older Inter comparison fits the outlines more closely, but the master PNG cannot establish the font revision. Automatic optical sizing explains 3.24 pt on the banner and only 0.47 pt on the select title. The implementation uses the D-L16 bundled faces and the read’s zero tracking. [Figma type table](figma/type.md) · [Typeface decision D-L16](decisions.md)

### Slug report

“Previous” records the preceding English bundle with the dominant-ink check. “Round 4” uses the lead’s fresh capture. Counts cover each entire slug, including every variant in a set. A dash means the Figma PNG is unread.

| Slug | Swift component | Previous | Round 4 | Remaining difference |
|---|---|---:|---:|---|
| tab-bar | `DirectionTabBar` | 59 | 56 | 17 geometry, 4 flat fills, 1 missing region and 34 extra regions. All 16 text runs pass. |
| circle-button | `DirectionCircleButton` | 16 | 16 | Lower disk at y 53 is 2–3 channel levels darker. Set corner now matches. Exact disk filter unavailable. |
| progress | `DirectionOnboardingProgress` | 0 | 0 | matches |
| toggle | `DirectionToggleStyle` | 6 | 6 | On differs by one level per channel at (55, 52). Off differs by one red and green level at (110, 49). Six geometry and missing-region diagnostics reflect the thumb shadows. |
| select-row | `DirectionSelectRow` | 12 | 12 | Title ink is 83 vs 86 pt and supporting ink is 91 vs 93 pt. Vertical edges are within 1 pt. Widths unexplained, accepted. |
| chip | `DirectionFilterChip` | 0 | 0 | matches |
| button-primary | `DirectionPrimaryButton` | 0 | 0 | matches |
| button-secondary | `DirectionSecondaryButton` | 1 | 1 | Centred label is 181 vs 185 pt wide. Width unexplained, accepted. |
| button-dark | `DirectionDarkButton` | 1 | 1 | Centred label is 136 vs 139 pt wide. Width unexplained, accepted. |
| button-quiet | `DirectionQuietButton` | 0 | 0 | matches |
| input-field | `DirectionLabeledField` | 0 | 0 | matches |
| segmented | `DirectionSegmentedSwitch` | 1 | 0 | matches. Cloud begins at x 167 in both. |
| card | `DirectionCard` | 0 | 0 | matches |
| banner | `DirectionBannerRow` | 1 | 1 | Subtitle is 182 vs 186 pt wide. Width unexplained, accepted. |
| list-row | `DirectionSettingsRow` | 1 | 1 | “Notifications” is 88 vs 90 pt wide. Width unexplained, accepted. |
| list-row-two-lines | `DirectionSettingsRow` | — | — | built; no reference PNG (2026-12-13 budget) |
| metric-tile | `DirectionMetricTile` | 3 | 3 | “Efficiency” is 61 vs 63 pt wide. Width unexplained, accepted. D-L6 adds a 6 pt Recovery dot at (95, 49) and specifies Carbon delta ink #151515 vs Figma Recovery #24A567. |
| stage-row | `DirectionStageRow` | — | — | built; no reference PNG (2026-12-13 budget) |
| macro-row | `DirectionMacroRow` | — | — | built; no reference PNG (2026-12-13 budget) |
| notification | `DirectionNotificationPreview` | — | — | built; no reference PNG (2026-12-13 budget) |
| ruler | `DirectionRulerGauge` | — | — | built; no reference PNG (2026-12-13 budget) |
| score-ring | `DirectionScoreRing` | 0 | 0 | matches |
| dial | `DirectionLoadDial` | 0 | 0 | matches |
| trend | `DirectionTrend` | — | — | built; no reference PNG (2026-12-13 budget) |
| bars | `DirectionBars` | — | — | built; no reference PNG (2026-12-13 budget) |
| week-day | `DirectionWeekDay` | — | — | built; no reference PNG (2026-12-13 budget) |
| sheet-header | `DirectionSheetHeader` | — | — | built; no reference PNG (2026-12-13 budget) |
| sleep-dial | `DirectionSleepDial` | 2 | 1 | Violet ends at y 134 in both. The sole diagnostic is the canvas contour at the Wake shadow, 2–3 pt apart locally. |
| empty-state | `DirectionEmptyState` | — | — | built; no reference PNG (2026-12-13 budget) |
| announcement-card | `DirectionAnnouncementCard` | — | — | built; no reference PNG (2026-12-13 budget) |
| feature-row | `DirectionFeatureRow` | — | — | built; no reference PNG (2026-12-13 budget) |
