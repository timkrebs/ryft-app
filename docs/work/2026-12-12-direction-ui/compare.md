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

The lead’s round 4 English capture (`build/scratch/shots-en.xcresult`, iPhone 15 Pro, iOS 27.2) contains all 31 component slugs. The strict test build succeeded and all 28 Direction tests passed. Nine of the 19 slugs with a reference pass comparison. The other ten have 98 diagnostics. Across the 56 variants, 16 match, 28 differ for the reasons recorded below, zero have an identified fixable difference and 12 lack a reference PNG. Those counts are historical. The variant table includes the slice 3 D-L33 results below. Coordinates and ink widths use the 1× comparison scale. Sample pairs give capture first and Figma second.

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
| select-row | Kind=Radio, Selected=No, Lines=1 | `131:732` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Radio, Selected=No, Lines=2 | `131:736` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Radio, Selected=Yes, Lines=1 | `131:741` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Radio, Selected=Yes, Lines=2 | `131:748` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Check, Selected=No, Lines=1 | `131:756` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Check, Selected=No, Lines=2 | `131:760` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Check, Selected=Yes, Lines=1 | `131:765` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| select-row | Kind=Check, Selected=Yes, Lines=2 | `131:772` | matches after D-L33. Title width is 85/86 pt and supporting text, where present, is 92/93 pt (capture/Figma). |
| chip | State=Default | `131:787` | matches |
| chip | State=Active | `131:790` | matches |
| chip | State=Dot | `131:793` | matches |
| button-primary | Standalone | `131:619` | matches |
| button-secondary | Standalone | `131:622` | matches after D-L33. Label width is 185 pt in both. |
| button-dark | Standalone | `131:625` | matches after D-L33. Label width is 139 pt in both. |
| button-quiet | Standalone | `131:628` | matches |
| input-field | Standalone | `131:782` | matches. “Value” starts at (18, 31) in both. |
| segmented | Standalone | `131:799` | matches. Cloud begins at x 167 in both images. Both text runs pass. |
| card | Standalone | `131:805` | matches |
| banner | Standalone | `131:807` | matches after D-L33. Subtitle width is 186 pt in both. |
| list-row | Standalone | `131:818` | matches after D-L33. Label width is 90 pt in both. |
| list-row-two-lines | Standalone | `131:829` | Accepted Inter outlines and Recovery tint compositing. Title and subtitle ink now start at y 14 and 35 in both panes. The tile samples #E0F2EA against #E0F2E9 at (19, 28). |
| metric-tile | Standalone | `131:841` | Differs. In the final capture “+2% vs. 7d” has the correct spacing. The % after 97 ends at x 49 (Figma 47), and the delta starts at x 106 (Figma 108). The remaining ink-width differences follow D-L33. D-L6 accounts for Carbon delta text and the 6 pt Recovery dot. |
| stage-row | Standalone | `131:851` | Duration/percent ink begins at x 245/305 against 246/305. Four clear native columns follow the complete percent glyph. Round 3 has five contour and glyph diagnostics, level with slice 3 round 5. [Figma pair](../../../build/scratch/s4-en-r3-compare/component-stage-row/side-by-side.png) |
| macro-row | Standalone | `131:858` | Accepted Inter outlines and ink width. The amount now starts at (274, 4) in both panes. It spans 52 pt against 54 pt. The track and fill align. |
| notification | Standalone | `131:863` | Accepted Float shadow and text rendering. With the shadow offset removed from the crop, the 36 pt icon starts at (12, 14) in both. The face is #FEFEFE against #FCFCFC and the body ink ends 2 pt farther right. The native Float masks the interior shadow. |
| ruler | Standalone | `131:871` | Accepted compositing. The band samples #F6C4B6 against #F6C4B7 on both sides of the needle. The code uses the specified 82/255 Strain opacity over Cloud. Geometry matches. |
| score-ring | Standalone | `131:876` | matches |
| dial | Standalone | `131:881` | matches |
| trend | Standalone | `131:887` | Matches. The straight trace and endpoint pass the contour check. |
| bars | Standalone | `131:891` | Matches. All bars, including the spacing, heights and Sleep fill, pass. |
| week-day | Standalone | `131:904` | Matches. The 8 pt activity dot now uses Volt #D1FA38 in both panes. |
| sheet-header | Standalone | `131:910` | Accepted Inter outline differences. The title ink begins at (23, 33) in both. Its right and bottom edges differ by 1 pt, but individual glyph contours exceed tolerance. The grabber and close button align. |
| sleep-dial | Standalone | `138:1857` | Accepted Wake shadow falloff. The canvas contour differs by 2 pt at (241, 169) and up to 3 pt at (247, 162). The violet fill ends at y 134 in both. All six text runs pass. |
| empty-state | Standalone | `144:3515` | Accepted Inter outlines on the title and two body lines. The info glyph now uses Muted #6C6C73 in both panes. The action label aligns. |
| announcement-card | Standalone | `157:1769` | Accepted paragraph and glyph rasterization. The second body line starts at y 72 against 74 with the specified 18 pt line height. Both panes wrap at the same word. Icon, close control and link retain their positions within 1 pt. |
| feature-row | Standalone | `157:1780` | Accepted Inter outline differences. The title ink begins at (66, 21) against (67, 21), and the detail at (67, 43) against (67, 44). The circle and text block align within 1 pt. Individual glyph contours differ. |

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

### Component slug report

Counts are diagnostics per complete slug. The first two numeric columns preserve the two historical Slice 2 runs. A dash means that the master was unavailable then. The last column describes the Slice 3 round 5 result.

| Slug | Swift component | Slice 2 previous | Slice 2 round 4 | Slice 3 round 5 | Current result |
|---|---|---:|---:|---:|---|
| tab-bar | `DirectionTabBar` | 59 | 56 | 56 | Accepted glass and shadow compositing across all four selected states. |
| circle-button | `DirectionCircleButton` | 16 | 16 | 16 | Accepted shadow beneath each translucent disk. |
| progress | `DirectionOnboardingProgress` | 0 | 0 | 0 | Matches. |
| toggle | `DirectionToggleStyle` | 6 | 6 | 6 | Accepted baked thumb-shadow approximation on both tracks. |
| select-row | `DirectionSelectRow` | 12 | 12 | 0 | Matches. |
| chip | `DirectionFilterChip` | 0 | 0 | 0 | Matches. |
| button-primary | `DirectionPrimaryButton` | 0 | 0 | 0 | Matches. |
| button-secondary | `DirectionSecondaryButton` | 1 | 1 | 0 | Matches. |
| button-dark | `DirectionDarkButton` | 1 | 1 | 0 | Matches. |
| button-quiet | `DirectionQuietButton` | 0 | 0 | 0 | Matches. |
| input-field | `DirectionLabeledField` | 0 | 0 | 0 | Matches. |
| segmented | `DirectionSegmentedSwitch` | 1 | 0 | 0 | Matches. |
| card | `DirectionCard` | 0 | 0 | 0 | Matches. |
| banner | `DirectionBannerRow` | 1 | 1 | 0 | Matches. |
| list-row | `DirectionSettingsRow` | 1 | 1 | 0 | Matches. |
| list-row-two-lines | `DirectionSettingsRow` | — | — | 16 | Accepted Inter outlines and Recovery tint compositing. |
| metric-tile | `DirectionMetricTile` | 3 | 3 | 4 | Accepted D-L6 Carbon delta and Recovery dot, plus D-L33 percent and delta text edges. |
| stage-row | `DirectionStageRow` | — | — | 5 | Slice 4 round 3 brings both text anchors within 1 pt. Five diagnostics remain and the percent fits. |
| macro-row | `DirectionMacroRow` | — | — | 11 | Accepted Inter outlines and ink width. The amount’s leading edge matches. |
| notification | `DirectionNotificationPreview` | — | — | 28 | Accepted Float shadow and text rendering. See the measured variant row above. |
| ruler | `DirectionRulerGauge` | — | — | 2 | Accepted compositing. See the measured variant row above. |
| score-ring | `DirectionScoreRing` | 0 | 0 | 0 | Matches. |
| dial | `DirectionLoadDial` | 0 | 0 | 0 | Matches. |
| trend | `DirectionTrend` | — | — | 0 | Matches. |
| bars | `DirectionBars` | — | — | 0 | Matches. All bars, including the spacing, heights and Sleep fill, pass. |
| week-day | `DirectionWeekDay` | — | — | 0 | Matches. |
| sheet-header | `DirectionSheetHeader` | — | — | 8 | Accepted Inter outline differences. See the measured variant row above. |
| sleep-dial | `DirectionSleepDial` | 2 | 1 | 1 | Accepted shadow falloff around the Wake handle. |
| empty-state | `DirectionEmptyState` | — | — | 25 | Accepted Inter outlines. The info glyph tint matches. |
| announcement-card | `DirectionAnnouncementCard` | — | — | 33 | Accepted paragraph and glyph rasterization. See the measured variant row above. |
| feature-row | `DirectionFeatureRow` | — | — | 11 | Accepted Inter outline differences. See the measured variant row above. |

## Slice 3 · Tabs

**4 of 22 screen captures match** the specified check, all four Specimen token strips. **0 of 10 default app screens** pass the Figma comparison. The other eight captures are AX3 tab views compared with their language’s default frame to assess reflow. Figma supplies no AX3 master. The final round 5 captures are from iPhone 15 Pro at 1179 × 2556 px. All 22 screen verdicts are unchanged from round 4. Each pair shows the reference on the left. The status bar and home indicator are masked. [English inventory and dimensions](../../../build/scratch/s3-en-5-compare/png-inventory.tsv) · [German inventory and dimensions](../../../build/scratch/s3-de-5-compare/png-inventory.tsv)

The tab and Quick Add rows link the 2026-12-13 fix round. Specimen, the earlier fit notes and the component summary record round 5. AX3 pairs use the same-language default frame to show reflow.

| Screen | Node | Default | AX3 |
|---|---|---|---|
| Today EN | `116:494` | Differs. Briefing and Recovery align at y 164 and 232. The Recovery glow, Focus state dot and dock retain the accepted D-L21/D-L6 differences. [default](../../../build/scratch/fixes-en-compare/today-en-default/side-by-side.png) | Differs. Stacked cards and a one-row dock follow the AX3 layout. [AX3](../../../build/scratch/fixes-en-compare/today-en-ax3/side-by-side.png) |
| Today DE | `148:1649` | Differs. Focus is white at (194,775) in both panes. The dock and Recovery glow differ under D-L21, the Focus delta under D-L6, and the percent spacing under D-L38. [default](../../../build/scratch/fixes-de-compare/today-de-default/side-by-side.png) | Differs. The briefing wraps, “Hoch” fits and the four dock labels fit in two rows (AX3). [AX3](../../../build/scratch/fixes-de-compare/today-de-ax3/side-by-side.png) |
| Train EN | `116:770` | Differs in dock glass and chart strokes. The fixture still renders “+12% vs. prior 7d” and all four caption ink edges are within 1 pt of the frame (D-L33). [default](../../../build/scratch/fixes-en-compare/train-en-default/side-by-side.png) | Differs. The goal cards stack above the one-row dock (AX3/D-L21). The performance card is below the viewport. [AX3](../../../build/scratch/fixes-en-compare/train-en-ax3/side-by-side.png) |
| Train DE | `148:1774` | Differs in dock glass, local number formatting (D-L38) and the finding 7 copy. “+12 % ggü. 7 T. davor” fits on one line with 115 pt to the card edge. The frame reads “+12 % ggü. Vorwoche”. [default](../../../build/scratch/fixes-de-compare/train-de-default/side-by-side.png) | Differs. Both goal percentages and all four dock labels fit (D-L38/AX3). The performance card is below the viewport. [AX3](../../../build/scratch/fixes-de-compare/train-de-ax3/side-by-side.png) |
| Fuel EN | `116:1024` | Differs in dock glass, icons and bar edges. The three macro fills match. The dock samples #F3F3F4 at (164,813) in both panes (D-L21). [default](../../../build/scratch/fixes-en-compare/fuel-en-default/side-by-side.png) | Differs. The balance totals stack and the dock samples the macro card behind it (AX3/D-L21). [AX3](../../../build/scratch/fixes-en-compare/fuel-en-ax3/side-by-side.png) |
| Fuel DE | `148:1864` | Differs in dock glass, icons, bar edges and German thousands separators (D-L21/D-L38). All meal labels and amounts fit. [default](../../../build/scratch/fixes-de-compare/fuel-de-default/side-by-side.png) | Differs. The balance totals stack, and “Ernährung” fits in the two-row dock (AX3/D-L21). [AX3](../../../build/scratch/fixes-de-compare/fuel-de-ax3/side-by-side.png) |
| Health EN | `116:1295` | Differs in dock glass and chart strokes. At (164,813) the glass samples #F6F6F6 against #F3F3F4 in the frame (D-L21). [default](../../../build/scratch/fixes-en-compare/health-en-default/side-by-side.png) | Differs. Focus chips reflow into two columns and the dock samples the metric card (AX3/D-L21). [AX3](../../../build/scratch/fixes-en-compare/health-en-ax3/side-by-side.png) |
| Health DE | `148:1958` | Differs in dock glass, chart strokes and German number formatting (D-L21/D-L38). The metric labels and values fit. [default](../../../build/scratch/fixes-de-compare/health-de-default/side-by-side.png) | Differs. The two-column chips and two-row dock fit (AX3/D-L21). Two native pixels on the HRV curve at y 659 pt also changed by one RGB level (chart antialiasing). [AX3](../../../build/scratch/fixes-de-compare/health-de-ax3/side-by-side.png) |
| Quick Add EN | `125:483` | Differs. Native sheet at (8,290), 377 × 554 pt, against (0,290), 393 × 562 pt. Dimming samples #CCCCCC against #ABABAB at (90,175) (accepted native sheet/D-L21). [default](../../../build/scratch/fixes-en-compare/quick-add-en-default/side-by-side.png) | Default capture only. |
| Quick Add DE | `148:2092` | Differs. The native sheet inset and material match the EN result. The Recent divider sits at y 732 against 751. All six actions and the placeholder, including its catalog ellipsis, fit (accepted native sheet/D-L21). [default](../../../build/scratch/fixes-de-compare/quick-add-de-default/side-by-side.png) | Default capture only. |
| Specimen EN | Token strip | Matches all ten samples. [specimen-en-default.png](../../../build/scratch/s3-en-5-compare/specimen-en-default/side-by-side.png) | Matches all ten samples. “Inter variable” wraps cleanly. [specimen-en-ax3.png](../../../build/scratch/s3-en-5-compare/specimen-en-ax3/side-by-side.png) |
| Specimen DE | Token strip | Matches all ten samples. [specimen-de-default.png](../../../build/scratch/s3-de-5-compare/specimen-de-default/side-by-side.png) | Matches all ten samples. The Debug caption wraps cleanly. [specimen-de-ax3.png](../../../build/scratch/s3-de-5-compare/specimen-de-ax3/side-by-side.png) |

### German and AX3 fit

All four AX3 tabs keep the initials inside the 38 pt avatar. A single dock shows four whole English labels in one row or four whole German labels in two rows. DirectionTabBar caps label type at xxxLarge. All eight AX3 tab attachments are byte-identical to round 4. The visible German default text fits, including the Sleep percent that was clipped in round 3. Scrolling content passes behind the pinned dock. These captures show the initial scroll position only. [English pairs and differences](../../../build/scratch/s3-en-5-compare) · [German pairs and differences](../../../build/scratch/s3-de-5-compare)

### Remaining screen differences

- **Today and Health fixes verified in EN and DE.** My Focus now paints in front of the dock. At (343, 780) both panes are white. The HRV and resting-heart-rate endpoint ink now begins at y 321 and 412 in both panes. The remaining endpoint and chevron outline differences follow the shared vector strokes.
- **Accepted · All tabs.** Inter glyph widths and antialiasing vary under D-L33. Local icon and chart strokes, bar edges, dock blur and shadows differ. The Figma device frame also rounds the lower screen corners. On Today, the range stroke matches #FFD4C7, but the blurred Recovery light at (140, 340) samples #6FD74B against #66CE4F. D-L6 specifies the Carbon delta and Recovery dot in My Focus. Fuel’s exact-colour kcal spans begin at x 267, 266 and 268 against 266, 265 and 267. Each top is within 1 pt. All three macro interiors match.
- **Accepted · Quick Add.** The native floating sheet occupies (8, 290, 377, 554) against (0, 290, 393, 562). The narrower sheet scales its contents. The Recent divider samples #E4E4E8 at y 732 against 751. Native dimming gives #CCCCCC against #ABABAB at (90, 175), and the sheet material gives #E5E5E7 against #EBEBEE at (180, 746).
- **Accepted · AX3.** Larger type, stacked cards, two-column chips and the taller German dock are intentional accessibility layouts. Each language uses its own default-size frame as the reference. [English measurements](../../../build/scratch/s3-en-5-compare/screen-samples.tsv) · [German measurements](../../../build/scratch/s3-de-5-compare/screen-samples.tsv)

### Text widths after D-L33

Ink widths in points, remeasured on the final 1× component pairs. The comparator tests each ink edge with a 1 pt tolerance.

| Run | Before · static 18 | After D-L33 · variable, opsz 14 | Figma |
|---|---:|---:|---:|
| Connect another device | 181 | 185 | 185 |
| Sign in with Apple | 136 | 139 | 139 |
| Recommended for a 07:10 wake-up. | 182 | 186 | 186 |
| Notifications | 88 | 90 | 90 |
| Efficiency | 61 | 61 | 63 |
| Option title | 83 | 85 | 86 |
| Supporting line | 91 | 92 | 93 |

### Component results

**17 of 31 component sets match.** All 31 have references. Of the 12 newer masters, Bars, Trend and Week Day pass. The 14 remaining sets have 222 diagnostics, all in the accepted classes recorded above. All 56 variants are represented. Every side-by-side was visually reviewed. The slug report gives the strict comparator count. On the newly available text-bearing masters the comparator pairs individual glyph regions, so a joined stroke can produce several diagnostics for one text run. Round 4 had 15 passing sets and 228 diagnostics. Every previous pass held. Macro Row alone increased from 9 to 11 diagnostics as the corrected leading anchor shifted the narrower glyph run 2 pt left. The two-line List Row fell from 21 to 16 and Stage Row from 6 to 5. Empty State’s icon tint is corrected despite the unchanged 25 text diagnostics. The Notification comparison uses the 329 × 64 pt node at (18, 12) within its 365 × 100 px shadow export. [Per-slug results](../../../build/direction-shots/components/summary.txt) · [Pairs, differences and diagnostic reports](../../../build/direction-shots/components)

### Codex fix round of slices 1-5 (2026-12-13)

Of 133 verified PNGs, 19 differed from files in the destination, 34 were identical and 80 had no previous file there. All 80 match the last complete export (Slice 6 round 2). Against that export, finding 6 changed dock glass on Train, Fuel and Health in both languages and sizes. Finding 7 also changed the visible German Train caption. The English caption kept its wording. Earlier Slice 4 changes account for Today’s dock and Focus compositing (D-L42), German number formatting (D-L38), the Quick Add sheet edge (three unmasked 1× pixels per language) and Stage Row’s percent fit. Stage Row has eight diagnostics with the current comparator. The three additional stroke-colour readings are on antialiased glyphs whose native inks match Carbon and Muted. All 18 screen pairs differ from their frames within the recorded classes or the approved Train copy. Visible German text fits throughout. [Inventory and both baselines](../../../build/scratch/fixes-audit/inventory.tsv) · [Changed native pixels and bounds](../../../build/scratch/fixes-audit/pixel-changes.tsv) · [German Train caption at 3×](../../../build/scratch/fixes-audit/train-de-performance.png) · [Stage Row pair](../../../build/scratch/fixes-en-compare/component-stage-row/side-by-side.png) · [Stage Row diagnostics](../../../build/scratch/fixes-en-compare/component-stage-row/report.txt)

## Slice 4

Round 3 contains 51 English and 20 German PNGs. Screens are 1179 × 2556 px. Each pair shows Figma on the left at 1 px per point. Positions below are capture vs Figma. The status and home bands are masked. Each paired page has a measurement table, a difference image and a report of individual colour and geometry differences. D-L6 governs state contrast, D-L21 glass and shadows, D-L33 Inter outlines and D-L38 localized numbers. [English PNGs and sizes](../../../build/scratch/s4-en-r3-compare/png-inventory.tsv) · [German PNGs and sizes](../../../build/scratch/s4-de-r3-compare/png-inventory.tsv) · [Offset checks and remaining differences](../../../build/scratch/s4-en-r3-compare/detail-findings.md)

| Page | Node and capture pair | Round 3 result |
|---|---|---|
| Recovery detail | [133:841](../../../build/scratch/s4-en-r3-compare/recovery-detail-en-default/side-by-side.png) | Score, change and period ink start at y 278/355/275 in both panes. All 14 bars end at y 362 exclusive. D-L33 date ink starts at x 23 vs 25. The 20 pt Recovery blur samples #71CB52 vs #6AC855 at (259,342). The sun tile and two driver tints differ by one RGB level. Stable and In range use D-L6. |
| Sleep detail | [125:761](../../../build/scratch/s5-en-compare/sleep-detail-en-default/side-by-side.png) | The four duration anchors are x 296/277/275/278 vs 296/278/276/278. EN percent anchors pass. Slice 5 puts all four 6 pt track tops at y 499/524/549/574 in both panes, exactly on the frame after a 1⅓ pt downward move. In DirectionMetricTile.swift the 6 pt change gap puts Efficiency/HRV/debt dots 4/4/3 pt left. The 76 pt debt tile fits. Stable uses D-L6. |
| Train · Load | [133:956 · round 4](../../../build/scratch/s4-en-r4-compare/train-load-en-default/side-by-side.png) | Freshness percentages match the 11 pt Regular read. Chest “100 %” ink is 30 × 8 pt at (156,729) vs 29 × 8 at (157,730). Lats “90 %” is 26 × 8 pt at (334,729) vs 24 × 8 at (336,730). Both German values fit. Chest/Lats labels sit 2 pt high. Both dial captions start at y 309 and “7 days” uses Muted #6C6C73. The two dial state dots sit 2 pt high and their labels 2 pt right. Four metric dots sit 3–4 pt left. Dial bands differ by one RGB level and numeral widths by 2 pt under D-L33. |
| Muscle groups | [133:1101](../../../build/scratch/s4-en-r3-compare/muscle-groups-en-default/side-by-side.png) | Both silhouettes, all three state colours and gauge lengths match. Fifteen of 23 group fills differ by at most one RGB level per channel, accepted compositing of the specified paints. List dots are 6 vs 12 pt under D-L6. “Abs” ink starts at y 786 vs 784 in its 60 pt row. [All 23 paints](../../../build/scratch/s4-en-r3-compare/muscle-groups-en-default/group-paints.tsv) |
| Select activity | [133:1278](../../../build/scratch/s4-en-r3-compare/select-activity-en-default/side-by-side.png) | Search glyph matches at (37,791), 14 × 14 pt, and the label starts at x 65. Walking rows align. The 72% white search glass samples #FFFFFF vs #F8F8F9 (D-L21). Recovery tiles sample #E0F2EA vs #E0F2E9 at 36/255 opacity. |
| Effort | [133:1415](../../../build/scratch/s4-en-r3-compare/effort-en-default/side-by-side.png) | Ruler, selection and actions align. Question ink starts at y 135 vs 133 with the 28/34 pt title (D-L33). Steps 2–6 differ by one RGB level per channel at the specified alpha values in DirectionCoverMetrics.swift. |
| Nutrition score | [134:914](../../../build/scratch/s4-en-r3-compare/nutrition-score-en-default/side-by-side.png) | The 78 starts at y 222 in both. Good starts at 260 vs 259, glucose label/track at 253/275 in both, energy value/note at 574/579 vs 575/579. The 110 pt ring’s state dot shifts Good text 5 pt right (D-L6). Fat is #C9C9CF. The energy note’s ink height is 9 vs 11 pt (D-L33). |
| Nutrition · Quality | [134:1024](../../../build/scratch/s4-en-r3-compare/nutrition-quality-en-default/side-by-side.png) | Heading ink starts at y 116 in both, timeline card at 686. The two trend delta dots sit 2/4 pt left with DirectionMetricTile.swift’s 6 pt gap. Protein value/unit ink is 58 vs 60 pt wide. Five contributor dots and Deficit follow D-L6, zero has no dot. |
| RYFT Age | [134:1165](../../../build/scratch/s4-en-r3-compare/ryft-age-en-default/side-by-side.png) | Score and pill start at x 32/53 in both. Years starts at (147,216) vs (146,216), and all four value right edges are within 1 pt. Sleep and Activity factor dots start at x 315 vs 317 with the 6 pt default gap (frame 4). The score ink spans 106 vs 104 pt (D-L33). VO₂ follows D-L6. Recovery tint is #E0F2EA vs #E0F2E9. |

**German pairs.** Erholung matches the English score geometry, including all 14 bars. Only the right edge of the green score card changes in slice 5 (346 native pixels). Its white change caption begins at (31,355). Schlaf track tops now match at y 499/524/549/574. Durations are within 1 pt. The four percent runs start 4 pt left with the German space (D-L38), and the Efficiency/HRV/debt dots sit 7/7/3 pt left. All values and the one-line debt tile fit. [Erholung 148:2495](../../../build/scratch/s5-de-compare/recovery-detail-de-default/side-by-side.png) · [Schlaf 148:2353](../../../build/scratch/s5-de-compare/sleep-detail-de-default/side-by-side.png)

**German fit.** Load, Muscle groups, Select activity, Effort, Nutrition score, Quality and Age fit at default size. The activity filters scroll horizontally, the search control overlays the next Walking row, and the dock overlays lower content on Load and Quality. Age and Nutrition have zero differing native pixels in the upper-right header crop against the clean Sleep header in either language. [Load through Effort](../../../build/scratch/s4-de-r3-compare/fit/de-fit-0.png) · [Nutrition through Age](../../../build/scratch/s4-de-r3-compare/fit/de-fit-4.png)

**Regressions against slice 3 round 5.** By mean absolute RGB error, Today EN and DE default moved away from Figma. The Focus sample is white again in both. The remaining EN change is dock glass, with 9,652 changed 1× pixels. DE Today also changes localized numbers. Train, Fuel and Health EN are byte-identical at both sizes. All three DE defaults moved away with D-L38 formatting. Against the default-frame proxy, Today EN and Health DE AX3 moved away, while Today, Train and Fuel DE AX3 moved closer. Figma supplies no AX3 master. Both default Quick Add captures moved marginally closer (three unmasked pixels each at 1×). All four Specimens are byte-identical. The Today score region matches round 5 at both sizes in both languages, as do the default Sleep cards. Of 31 components, 30 are byte-identical, including score-ring and list-row, which still pass Figma. Only stage-row moved. Its anchors and clipping improved from round 2, but the tighter percent slightly increases error against Figma relative to round 5 (6.456 → 6.609), with five diagnostics in both. The component gate passes 17/31 with 222 diagnostics. All seven text widths hold. The screenshots cover resting destinations only. [EN native changes](../../../build/scratch/s4-en-r3-compare/regressions.tsv) · [DE native changes](../../../build/scratch/s4-de-r3-compare/regressions.tsv) · [EN direction by capture](../../../build/scratch/s4-en-r3-compare/frame-error.tsv) · [DE direction by capture](../../../build/scratch/s4-de-r3-compare/frame-error.tsv) · [EN score and Sleep](../../../build/scratch/s4-en-r3-compare/today-regions.tsv) · [DE score and Sleep](../../../build/scratch/s4-de-r3-compare/today-regions.tsv) · [All component verdicts](../../../build/scratch/s4-en-r3-compare/component-results.tsv) · [Seven widths](../../../build/scratch/s4-en-r3-compare/text-widths.tsv)

## Slice 5 · Profile

Round 2 confirms every requested visual fix. All nineteen pages were checked against their English frames and for German fit. Each language has 39 screen captures at 1179 × 2556 px. English also has 31 native-size component captures. Frame pairs show Figma on the left. Fit pairs show English on the left and German on the right. PNG sizes and measurements are indexed below.

[EN inventory](../../../build/scratch/s5-en-r2-compare/png-inventory.tsv) | [DE inventory](../../../build/scratch/s5-de-r2-compare/png-inventory.tsv) | [Per-page evidence](../../../build/scratch/s5-en-r2-compare/page-index.tsv) | [EN fix measurements](../../../build/scratch/s5-en-r2-compare/fix-measurements.tsv) | [DE fix measurements](../../../build/scratch/s5-de-r2-compare/fix-measurements.tsv)

| Page | Figma node and EN pair | DE fit | Round 2 result | Accepted differences |
|---|---|---|---|---|
| Profile | [134:1268](../../../build/scratch/s5-en-r2-compare/profile-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/profile-de-default/fit-side-by-side.png) | Fixed. Name and sync ink start at y 127 and 153. The 24 pt circular banner starts at x 33 on row 198. | D-L6 sync and On states. Banner title ink ends 2 pt lower (D-L33). Caption peaks at #B9B9B9 vs #B8B8B8 with the specified 179/255 white. |
| Profile · More | [134:1384](../../../build/scratch/s5-en-r2-compare/profile-more-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/profile-more-de-default/fit-side-by-side.png) | Fixed in EN and DE. Data starts at y 104. Data, Resources and Legal cards start at 128, 334 and 584. Log out starts at 758. | D-L44 pinned header. Connected gains the D-L6 dot and Carbon ink. Devices tile differs by one blue level. |
| RYFT Plus | [134:1505](../../../build/scratch/s5-en-r2-compare/ryft-plus-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/ryft-plus-de-default/fit-side-by-side.png) | Matches. Feature card, plans, Continue and Restore start at y 284, 536, 714 and 774. | Plan marks within 1 pt. |
| Body and baselines | [138:1122](../../../build/scratch/s5-en-r2-compare/body-baselines-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/body-baselines-de-default/fit-side-by-side.png) | Matches. Both cards and five values align within 1 pt. | Header ink ends 2 pt lower (D-L33). |
| Goal | [138:1175](../../../build/scratch/s5-en-r2-compare/goal-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/goal-de-default/fit-side-by-side.png) | Matches. Five 56 pt rows and selection marks align. | Get fitter spans 67 vs 69 pt (D-L33). |
| Account | [138:1217](../../../build/scratch/s5-en-r2-compare/account-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/account-de-default/fit-side-by-side.png) | Fixed. Email ink is Muted #6C6C73 in both languages. | Row geometry and chevrons align. |
| Notifications | [138:1261](../../../build/scratch/s5-en-r2-compare/notifications-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/notifications-de-default/fit-side-by-side.png) | Matches. All four switches align. | Thumb shadows (D-L21). Morning summary caption spans 160 vs 158 pt (D-L33). |
| Units and display | [138:1306](../../../build/scratch/s5-en-r2-compare/units-display-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/units-display-de-default/fit-side-by-side.png) | Matches. Both readouts align. | Thumb shadow (D-L21). Header ink ends 2 pt lower (D-L33). |
| Training | [138:1338](../../../build/scratch/s5-en-r2-compare/training-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/training-de-default/fit-side-by-side.png) | Matches. All three rows align. | Thumb shadows (D-L21). Auto-advance caption spans 204 vs 206 pt (D-L33). |
| Journal | [138:1374](../../../build/scratch/s5-en-r2-compare/journal-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/journal-de-default/fit-side-by-side.png) | Matches. All five switches and the 21:30 readout align. | Thumb shadows (D-L21). |
| Bedtime and wake | [138:1425](../../../build/scratch/s5-en-r2-compare/bedtime-wake-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/bedtime-wake-de-default/fit-side-by-side.png) | Fixed. Line one ends with “change” and spans 347 pt in both images. Only “them.” wraps. | Wake shadow is #E5E5E7 vs #E1E1E4 at (300,303), D-L21. |
| Devices and sync | [138:1508](../../../build/scratch/s5-en-r2-compare/devices-sync-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/devices-sync-de-default/fit-side-by-side.png) | Matches. Both cards align. | All synced uses a 6 pt dot vs 8. Connected gains a dot and Carbon ink (D-L6). Garmin tile differs by one blue level. Header ink ends 2 pt lower (D-L33). |
| Advanced | [144:3458](../../../build/scratch/s5-en-r2-compare/advanced-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/advanced-de-default/fit-side-by-side.png) | Fixed. The 1 pt dividers start at y 506 and 558 in #E4E4E8 in both languages. | Explanatory note spans 319 vs 321 pt (D-L33). Thumb shadow (D-L21). |
| Apple Health | [138:1576](../../../build/scratch/s5-en-r2-compare/apple-health-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/apple-health-de-default/fit-side-by-side.png) | Matches. Open Health starts at y 758. | Six readouts use Carbon ink and 6 pt dots (D-L6). Thumb shadow (D-L21). Header ink ends 2 pt lower (D-L33). |
| Privacy and data | [138:1623](../../../build/scratch/s5-en-r2-compare/privacy-data-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/privacy-data-de-default/fit-side-by-side.png) | Fixed. The 1 pt Your data divider starts at y 358 in #E4E4E8 in both languages. | Granted gains a dot and Carbon ink (D-L6). Thumb shadow (D-L21). Header ink ends 2 pt lower (D-L33). |
| What’s new | [138:1667](../../../build/scratch/s5-en-r2-compare/whats-new-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/whats-new-de-default/fit-side-by-side.png) | Matches. Release card, title and three rows align within 1 pt. | Inter outlines (D-L33). |
| How RYFT scores | [138:1698](../../../build/scratch/s5-en-r2-compare/how-ryft-scores-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/how-ryft-scores-de-default/fit-side-by-side.png) | Fixed. Line one ends with “own” and spans 327 vs 326 pt. Only “data.” wraps. | Recovery tile differs by one blue level. Sleep and Strain fills match. |
| Help and feedback | [138:1769](../../../build/scratch/s5-en-r2-compare/help-feedback-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/help-feedback-de-default/fit-side-by-side.png) | Fixed. Support email ink is Muted #6C6C73 in both languages. | Header ink ends 2 pt lower (D-L33). The request ID includes the fixture ellipsis. |
| Legal text | [138:1827](../../../build/scratch/s5-en-r2-compare/legal-text-en-default/side-by-side.png) | [DE](../../../build/scratch/s5-de-r2-compare/legal-text-de-default/fit-side-by-side.png) | Matches within accepted type differences. All four paragraph headings align within 1 pt. | In “2. Why”, “RYFT” starts line two. The reference line measures 329.7 pt in Inter for a 329 pt text box (D-L33). Header ink ends 2 pt lower. |

**Accepted across pages.** System chrome and the rounded device mask are excluded. Cover glow, glass and shadows follow D-L21. At (37,87) the lower disk is #F4F4F5 vs #F6F6F7. Inter outlines follow D-L33. The green icon tiles use the specified 36/255 Recovery overlay and render #E0F2EA vs #E0F2E9.

**German fit.** All nineteen pages fit. On Profile · More, Daten, Ressourcen, Rechtliches, all ten rows and Abmelden are fully visible. Verbunden and 1,0 stay on one line. The initial D in Data and Daten starts at y 107, 3 pt below the frame’s text-box origin at 104. On Profile, “Bettzeit und Aufwachen” wraps to two complete lines and its time range stays on one. [Profile · More fit pair](../../../build/scratch/s5-de-r2-compare/profile-more-de-default/fit-side-by-side.png)

**Sleep detail.** Awake, REM, Light and Deep start at y 499, 524, 549 and 574 in both languages. All eight native measurements match their frame. [EN tracks](../../../build/scratch/s5-en-r2-compare/sleep-detail-en-default/tracks.tsv) · [DE tracks](../../../build/scratch/s5-de-r2-compare/sleep-detail-de-default/tracks.tsv)

**Regressions against slice 5 round 1.** 95 of 109 PNGs are byte-identical (62/70 EN, 33/39 DE), including all 71 captures outside the nineteen pages. Six pages changed in both languages. Profile’s identity and banner moved, Profile · More scrolled to Data, Account and Help changed email ink, and Advanced and Privacy aligned their sections. Bedtime and wake and How RYFT scores changed only in their English note text. Both German counterparts are byte-identical. The inventories give the changed pixel count and bounding box of each contiguous band at 3×. The component comparator again passes 17/31 sets. All seven measured text widths hold. [EN changed regions](../../../build/scratch/s5-en-r2-compare/regressions.tsv) · [DE changed regions](../../../build/scratch/s5-de-r2-compare/regressions.tsv) · [Component verdicts](../../../build/scratch/s5-en-r2-compare/component-results.tsv) · [Seven widths](../../../build/scratch/s5-en-r2-compare/text-widths.tsv)

## Slice 6

**Round 2.** All round 1 fixes pass for layout and solid colours. The English line breaks match all six frames. The remaining ink differences use the shared Inter outlines, including the 2 pt heading offsets on Goal and No device. Coordinates below are in points, Figma → capture.

| Screen and node | Captures | Comparisons | Round 2 check | Accepted differences |
|---|---|---|---|---|
| Welcome (132:591) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-welcome-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-welcome-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-welcome-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-welcome-de-default/fit-side-by-side.png) | White % ink starts at y 205 → 206. The circular Recovery, Sleep/Strain and summary card edges start at x 63 → 63, 221 → 222 and 57 → 57, with exact fills. | D-L6 moves the state text 12 pt for its dot. The sun tile is #E7FC9B → #E8FD9B at 128/255 Volt. Inter shifts the intro ink by up to 2 pt and shortens the summary caption by 3 pt. The D-A6 wordmark bounds match. |
| Account (132:653) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-account-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-account-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-account-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-account-de-default/fit-side-by-side.png) | The 313 pt legal caption ends with “Policy.” alone, with Muted ink and both lines within 1 pt. The white shield tile’s top edge starts at x 182 → 183. | Inter shortens the first row caption and third row title by 2 pt. The shield uses the shared stroke. |
| Consent (132:749) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-consent-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-consent-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-consent-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-consent-de-default/fit-side-by-side.png) | Matches. “consent” occupies line two. Both lines are Carbon and their ink bounds agree within 1 pt. | Shared Inter and Back glass only. |
| Goal (132:795) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-goal-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-goal-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-goal-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-goal-de-default/fit-side-by-side.png) | “for?” occupies line two. Both Carbon lines match the frame horizontally. | Inter ink starts at y 121/155 → 123/157 with the specified 34 pt leading. “Get fitter” is 69 → 67 pt wide. |
| About you (132:850) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-about-you-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-about-you-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-about-you-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-about-you-de-default/fit-side-by-side.png) | “Age.” occupies line two in Muted. All four Carbon readouts use the 28 pt inset and their ink bounds agree within 1 pt. Weight ends at y 415 and Units starts at y 469 in both. | Inter shortens the estimate by 2 pt. |
| What do you wear (132:898) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-wear-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-wear-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-wear-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-wear-de-default/fit-side-by-side.png) | Matches the approved state treatment. Apple Watch and Garmin are selected. | D-L6 adds a 6 pt Recovery dot and changes both availability captions from Muted to Carbon. Text starts at x 35 → 47. |
| 7a · Direct connection (132:962) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-direct-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-direct-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-direct-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-direct-de-default/fit-side-by-side.png) | The 32 pt link badge has a 26 pt Volt centre (#D1FA38) and a 3 pt Cloud rim (#F2F2F4). The white and Carbon tiles’ top edges match at x 137 and 225. | The shared watch stroke is heavier. Inter puts heading ink 2 pt lower and shortens the last two row captions by 3 pt. The badge fringe differs at x 183 from antialiasing. |
| 7b · No device (132:1028) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-no-device-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-no-device-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-no-device-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-no-device-de-default/fit-side-by-side.png) | “device” occupies line two. Both lines are Carbon and their horizontal bounds agree within 1 pt. | Inter puts second-line ink at y 155 → 157 and shortens row captions one and four by 4 pt. The Morning check-in tint is #E0F2E9 → #E0F2EA at 36/255 Recovery. |
| Apple Health (132:1088) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-apple-health-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-apple-health-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-apple-health-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-apple-health-de-default/fit-side-by-side.png) | “Health” occupies line two, in Carbon and within 1 pt. The white heart tile starts at x 182 → 183. The sheet corner starts at x 69 in both. The 14 pt shadow falls outside the sheet. Both former bleed points, (215,451) and (305,505), are #FFFFFF. | Inter ends the subtitle 2 pt higher. D-L21 accounts for outer shadow and switch rendering. The four hairlines are 1 pt high. |
| Connected (132:1154) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-connected-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-connected-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-connected-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-connected-de-default/fit-side-by-side.png) | Matches for all three counts (42, 118 and 90), within 1 pt. | Shared check ink measures 25 × 20 → 24 × 18 pt. The heart tint is #E0F2E9 → #E0F2EA at 36/255 Recovery. |
| Notifications (132:1212) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-notifications-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-notifications-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-notifications-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-notifications-de-default/fit-side-by-side.png) | Both Volt R marks start within 1 pt, y 325/401 → 326/402, on Carbon tiles. The white bell tile’s top edge starts at x 182 → 183. | Inter puts heading ink 2 pt lower and moves message ends by +2/−3 pt. The shared bell stroke and D-L21 float material remain visible. At (320,340) the material is #FBFBFC → #FEFEFE. |
| All set (132:1262) | [EN](../../../build/scratch/s6-en-r2-images/onboarding-all-set-en-default.png) · [DE](../../../build/scratch/s6-de-r2-images/onboarding-all-set-de-default.png) | [Frame / EN](../../../build/scratch/s6-en-r2-compare/onboarding-all-set-en-default/side-by-side.png) · [EN / DE](../../../build/scratch/s6-de-r2-compare/onboarding-all-set-de-default/fit-side-by-side.png) | Matches for all timeline dots, connectors, rows and Open Today. | Inter heading width is 162 → 166 pt. The shared completion check has the same 25 × 20 → 24 × 18 pt ink as Connected. |

**Shared rendering.** D-L33 sets Inter optical size to 14 in `DirectionInterVariable.swift`. The Goal and No device titles use the frame’s 329 pt box at y 116 and 28 pt type. Shared glyphs use `DirectionIcon.swift`’s stroke of 1.6 × size / 20. System chrome explains the status and home bands and device mask. D-L21 covers the top glow and Back glass (#F6F6F7 → #F4F4F5). The translucent tile colours above use the frame opacities in `DirectionOnboardingMetrics.swift`. Each English comparison directory includes the pixel difference, comparator report and measured ink bounds.

**German fit.** All twelve default captures fit. All text is visible, button labels stay inside their controls, and German adds no line relative to English. Account reads “Mit der Anmeldung stimmst du den Bedingungen und der Datenschutzerklärung zu.” on two lines. About you reads “Max. Puls 188 bpm · Schlafbedarf 7 h 45” on one. The one-line Goal heading moves the first option from y 262 to 228. The two-line 7a subtitle moves the card from y 314 to 292. Both previously empty lines are gone.

**Regressions.** All 109 non-onboarding PNGs are byte-identical to slice 6 round 1 and therefore to slice 5 (70 EN, 39 DE). This includes tabs and Specimen at default and AX3, Quick Add, every detail and Profile page, and all 31 component sets. The strict Figma comparison still passes 17/31 component sets. All seven measured text widths repeat round 1. [EN](../../../build/scratch/s6-en-r2-compare/regressions.tsv) · [DE](../../../build/scratch/s6-de-r2-compare/regressions.tsv) · [Component verdicts](../../../build/scratch/s6-en-r2-compare/component-results.tsv) · [Seven ink widths](../../../build/scratch/s6-en-r2-compare/text-widths.tsv)

**Inventory.** Both exports match every expected name and dimension in `scripts/direction-shots.sh`. Each language has 51 screen PNGs at 1179 × 2556 px. English also has 31 component PNGs at their recorded sizes. [EN](../../../build/scratch/s6-en-r2-compare/png-inventory.tsv) · [DE](../../../build/scratch/s6-de-r2-compare/png-inventory.tsv)

## Slice 7 · No device

Round 2 on iPhone 15 Pro, iOS 27.2. The export and published inventory agree on 60 screen PNGs per language at 1179 × 2556 px and 31 components at their expected sizes. All 51 earlier English screens, 51 earlier German screens and 31 components match the baseline byte for byte. [Inventory](../../../build/scratch/s7-compare-r2/inventory.tsv) · [Baseline comparisons](../../../build/scratch/s7-compare-r2/regressions.tsv)

| Frame | English default capture | Strict verdict | Round-2 frame comparison (y in pt, frame → capture) |
|---|---|---|---|
| 139:1231 | no-device-morning | [FAIL · 366 findings](../../../build/scratch/s7-compare-r2/no-device-morning/report.txt) | Readiness 248 → 248. Strain 553 → 552, with the same ink bottom. Both Sleep lines match at 461 and 483. D-L59 keeps the 334 pt Readiness explanation on two lines within 329 pt. D-L6 adds dots to Estimate and Moderate to high. The morning icon fill rounds from `#E7FC9B` to `#E8FD9B`. |
| 139:1318 | morning-check-in | [FAIL · 100 findings](../../../build/scratch/s7-compare-r2/morning-check-in/report.txt) | UV-b retains native wrapping in the 349 pt subtitle. The frame ends line one with “a” (330 pt of ink). SwiftUI keeps “a range.” together on line two (318 pt on line one). A forced English break would carry over to other widths and type sizes. The scores, chips and actions align. |
| 139:1376 | add-sleep | [FAIL · 90 findings](../../../build/scratch/s7-compare-r2/add-sleep/report.txt) | Quality (“How was it?”) matches at 522. The dial, handles, time tiles, chips and Save action align visually. Remaining flags include text rasterization and the native sheet corners. |
| 139:1468 | no-device-checked-in | [FAIL · 263 findings](../../../build/scratch/s7-compare-r2/no-device-checked-in/report.txt) | Readiness 248 → 248, Sleep 431 → 430 and Strain 553 → 552. Each 1 pt difference is at the top ink edge only. D-L6 adds the saved-state and Estimate dots. The saved icon fill rounds from `#DCF0E6` to `#DCF1E7`. |
| 139:1547 | entered-sleep | [FAIL · 179 findings](../../../build/scratch/s7-compare-r2/entered-sleep/report.txt) | Consistency matches at 472. Time asleep 181 → 180 has the same ink bottom. D-L6 adds dots to Estimated, In range and Needs a device. The pale bars round from `#D7D0F9` to `#D6D0F8`. |
| 139:1636 | no-device-health | [FAIL · 209 findings](../../../build/scratch/s7-compare-r2/no-device-health/report.txt) | Values and charts align visually at default size. D-L6 adds the Needs a device dot and moves its label 12 pt right. Remaining flags include glyph edges and the native tab-bar glass. |

The strict reports include glyph contours, native glass and region pairings at different coordinates. The one-unit colour-management differences above compare flat fills at the same coordinates. [Measured English ink bounds](../../../build/scratch/s7-compare-r2/measurements.tsv)

All six German default screens fit without visible truncation, overlap or overflow. “Schlaf eintragen” has 42 px (14 pt) of white padding beneath the stacked button. On both AX3 Today screens, “Bereitschaft” and “Schätzung” each occupy a full line. The saved dot aligns with the first line of “Check-in gespeichert”. On AX3 Health, 16 pt separate “68” from its sparkline and 14 pt separate “7h 40m” from its bars. Default Health reads “Schaltet alles oben frei”. [German defaults 1–3](../../../build/scratch/s7-compare-r2/de1.png) · [German defaults 4–6](../../../build/scratch/s7-compare-r2/de2.png) · [German AX3](../../../build/scratch/s7-compare-r2/de3.png)

## Slice 8 · States

Round 5 on iPhone 15 Pro, iOS 27.2. The two result bundles yielded 96 English and 96 German screen PNGs at 1179 × 2556 px, plus 31 English components at the script’s expected sizes. The published set contains all 223 attachments. All 13 loading frames hold their placeholders. Busy shows 30 seconds and its request ID. The lead’s strict build and both 96-case screenshot runs passed. [Published inventory](../../../build/scratch/s8-compare-r5/inventory.tsv) · [Measured edges and fills at 1×](../../../build/scratch/s8-compare-r2/anchors.tsv)

| Frame | English default capture | Strict verdict | Frame → capture, in points | German fit |
|---|---|---|---|---|
| [137:1033](figma/frames/137-1033.tsx) | [loading-today](../../../build/direction-shots/loading-today-en-default.png) | [FAIL · 61 findings](../../../build/scratch/s8-compare-r2/loading-today/report.txt) | Briefing, scores and Sleep start at 164, 232 and 422 in both panes. The Cloud plot at x 75 spans 332–381 in both. | Default and AX3 fit. The AX3 update wraps to two lines. [Images](../../../build/scratch/s8-compare-r2/loading-today/review.png) |
| [137:1205](figma/frames/137-1205.tsx) | [loading-train](../../../build/direction-shots/loading-train-en-default.png) | [FAIL · 101 findings](../../../build/scratch/s8-compare-r2/loading-train/report.txt) | Today and Strain performance start at 350 and 532 in both. The activity placeholder at x 185 spans 404–413. | Default and AX3 fit, including Training and all dock labels. [Images](../../../build/scratch/s8-compare-r2/loading-train/review.png) |
| [137:1342](figma/frames/137-1342.tsx) | [loading-fuel](../../../build/direction-shots/loading-fuel-en-default.png) | [FAIL · 51 findings](../../../build/scratch/s8-compare-r2/loading-fuel/report.txt) | Daily balance spans 164–367 and Meals starts at 378 in both. The two 1 × 40 pt dividers at x 138 and 262 now sample Cloud at y 226 in both panes. | Default and AX3 fit, including Ernährung. [Images](../../../build/scratch/s8-compare-r2/loading-fuel/review.png) |
| [137:1501](figma/frames/137-1501.tsx) | [loading-health](../../../build/direction-shots/loading-health-en-default.png) | [FAIL · 54 findings](../../../build/scratch/s8-compare-r2/loading-health/report.txt) | My Focus spans 164–279. Its 48 pt Cloud blocks begin at 222, and the next white card begins at 290 in both. | Default and AX3 fit, including the two-line update. [Images](../../../build/scratch/s8-compare-r2/loading-health/review.png) |
| [137:1701](figma/frames/137-1701.tsx) | [calibrating-today](../../../build/direction-shots/calibrating-today-en-default.png) | [FAIL · 294 findings](../../../build/scratch/s8-compare-r5/calibrating-today/report.txt) | Night count ink begins at (31,279) → (31,280) with the same bottom edge. The unit begins at (69,305) in both. All seven bar slots now align at a 21 pt pitch. D-L6 adds the Calibrating dot. | Both defaults match round 3 byte for byte. At AX3 the English bars clear the count by 25⅓ pt and the German bars by 31 pt. Caption ink clears the card bottom by 19 pt in English and 25 pt in German. [Native pixel measurements](../../../build/scratch/s8-compare-r5/ax3-spacing.tsv) · [English AX3](../../../build/scratch/s8-compare-r5/calibrating-today-en-ax3.png) · [German AX3](../../../build/scratch/s8-compare-r5/calibrating-today-de-ax3.png) |
| [137:1857](figma/frames/137-1857.tsx) | [offline-today](../../../build/direction-shots/offline-today-en-default.png) | [FAIL · 283 findings](../../../build/scratch/s8-compare-r2/offline-today/report.txt) | The 16 × 16 pt Info glyph now has the frame’s Muted interior (#6C6C73) at the same bounds. D-L6 adds the banner dot. The Recovery glow uses the shared native blur. | Default and AX3 fit. The offline explanation wraps inside its card. The full “+9 % ggü. 7 T.” fits on one line at both sizes. [Default](../../../build/scratch/s8-compare-r3/offline-today-de-default-hrv.png) · [AX3](../../../build/scratch/s8-compare-r3/offline-today-de-ax3-hrv.png) |
| [144:1322](figma/frames/144-1322.tsx) | [loading-recovery](../../../build/direction-shots/loading-recovery-en-default.png) | [FAIL · 49 findings](../../../build/scratch/s8-compare-r2/loading-recovery/report.txt) | Briefing starts at 164, Score at 232 and What moved it at 392 in both. The two briefing marks at x 125 start at 178 and 198. | Default fits, including the complete update time. [Images](../../../build/scratch/s8-compare-r2/loading-recovery/review.png) |
| [144:1480](figma/frames/144-1480.tsx) | [loading-sleep](../../../build/direction-shots/loading-sleep-en-default.png) | [FAIL · 83 findings](../../../build/scratch/s8-compare-r2/loading-sleep/report.txt) | The 90 pt plot starts at 326. All four 6 pt stage tracks start at 499, 524, 549 and 574 in both. | Default fits. Schlaf and the update are fully visible. [Images](../../../build/scratch/s8-compare-r2/loading-sleep/review.png) |
| [144:1690](figma/frames/144-1690.tsx) | [loading-train-load](../../../build/direction-shots/loading-train-load-en-default.png) | [FAIL · 96 findings](../../../build/scratch/s8-compare-r2/loading-train-load/report.txt) | The cards start at 146 and the first plot spans 208–327 in both. Cardio ink starts at 355 → 356 with the same bottom edge. | Default fits, including Trainingsbelastung and both Bearbeiten labels. [Images](../../../build/scratch/s8-compare-r2/loading-train-load/review.png) |
| [144:1901](figma/frames/144-1901.tsx) | [loading-nutrition](../../../build/direction-shots/loading-nutrition-en-default.png) | [FAIL · 100 findings](../../../build/scratch/s8-compare-r2/loading-nutrition/report.txt) | The first card spans 164–313, Targets begins at 324 and its main bar spans 368–387 in both. | Default fits. Ernährung and the German update are complete. [Images](../../../build/scratch/s8-compare-r2/loading-nutrition/review.png) |
| [144:2054](figma/frames/144-2054.tsx) | [loading-age](../../../build/direction-shots/loading-age-en-default.png) | [FAIL · 158 findings](../../../build/scratch/s8-compare-r2/loading-age/report.txt) | The first card ends at 350 exclusive and the factor card starts at 388 in both. Next-update ink at x 196 ends 1 pt higher in the capture. | Default fits, including the update and estimate note. [Images](../../../build/scratch/s8-compare-r2/loading-age/review.png) |
| [144:2197](figma/frames/144-2197.tsx) | [loading-activity](../../../build/direction-shots/loading-activity-en-default.png) | [FAIL · 36 findings](../../../build/scratch/s8-compare-r2/loading-activity/report.txt) | Most frequent spans 182–337 and Running begins at 382 in both. The search glyph and text placeholder sample Cloud at (40,791) and (79,797) in both. | Default fits. All four group headings are readable. [Images](../../../build/scratch/s8-compare-r2/loading-activity/review.png) |
| [144:2372](figma/frames/144-2372.tsx) | [loading-muscles](../../../build/direction-shots/loading-muscles-en-default.png) | [FAIL · 34 findings](../../../build/scratch/s8-compare-r2/loading-muscles/report.txt) | Segment ink begins at y 117 in both panes. The calendar’s horizontal Carbon run is x 314–323 at y 580 in both. Both chevrons align horizontally. Remaining glyph edges vary by rasterisation. | Default fits, including both segment names. Round 5 matches round 2 byte for byte. Two pixels on the German header controls changed by one level from round 3. [Round 3 and 5 detail](../../../build/scratch/s8-compare-r5/loading-muscles-de-default-pair.png) |
| [144:2569](figma/frames/144-2569.tsx) | [loading-profile](../../../build/direction-shots/loading-profile-en-default.png) | [FAIL · 13 findings](../../../build/scratch/s8-compare-r2/loading-profile/report.txt) | Identity and Plus start at 104 and 198. The Identity caption placeholder at x 196 spans 153–161 in both. The full-width placeholders cover the lower rows in the frame and capture. | Default fits. Profil, Du and Allgemein are visible. [Images](../../../build/scratch/s8-compare-r2/loading-profile/review.png) |
| [144:2739](figma/frames/144-2739.tsx) | [loading-plus](../../../build/direction-shots/loading-plus-en-default.png) | [FAIL · 241 findings](../../../build/scratch/s8-compare-r2/loading-plus/report.txt) | Plan cards start at 536 and the action spans 714–769 in both. Both panes now have #E2F696 fill, #848485 text interiors and #E4E4E8 plan borders. The two plans remain placeholders. | Default fits. Preise werden geladen… is the full localized label. [Images](../../../build/scratch/s8-compare-r2/loading-plus/review.png) |
| [144:2815](figma/frames/144-2815.tsx) | [empty-train](../../../build/direction-shots/empty-train-en-default.png) | [FAIL · 142 findings](../../../build/scratch/s8-compare-r2/empty-train/report.txt) | The empty card spans 250–511 and the trend starts at 522 in both. The metric values are zero and the action and 56 pt disc align. | Default and AX3 fit. The lower AX3 content scrolls behind the dock. [Images](../../../build/scratch/s8-compare-r2/empty-train/review.png) |
| [144:2882](figma/frames/144-2882.tsx) | [empty-fuel](../../../build/direction-shots/empty-fuel-en-default.png) | [FAIL · 94 findings](../../../build/scratch/s8-compare-r2/empty-fuel/report.txt) | Daily balance spans 164–419 in both and the default capture is byte-identical to round 1. The first meal ink starts at 449 → 450. | Default fits. AX3 now shows Frühstück and Hinzufügen on separate, unbroken lines. [AX3 comparison](../../../build/scratch/s8-compare-r2/empty-fuel-de-ax3/report.txt). [Images](../../../build/scratch/s8-compare-r2/empty-fuel/review.png) |
| [144:2950](figma/frames/144-2950.tsx) | [empty-sleep](../../../build/direction-shots/empty-sleep-en-default.png) | [FAIL · 126 findings](../../../build/scratch/s8-compare-r2/empty-sleep/report.txt) | The Carbon Add sleep by hand label now has identical ink bounds (139,383)–(254,396), exclusive. The main and last-night cards still begin at 164 and 498. | Default fits, including Schlaf von Hand eintragen. [Images](../../../build/scratch/s8-compare-r2/empty-sleep/review.png) |
| [144:3009](figma/frames/144-3009.tsx) | [empty-activity](../../../build/direction-shots/empty-activity-en-default.png) | [FAIL · 83 findings](../../../build/scratch/s8-compare-r2/empty-activity/report.txt) | The search glyph now samples Carbon (#151515) at (40,792). The clear glyph occupies (345,792)–(357,804), exclusive, in both panes. | Default fits. The horizontal chip strip scrolls, and the full query is visible. [Images](../../../build/scratch/s8-compare-r2/empty-activity/review.png) |
| [144:3057](figma/frames/144-3057.tsx) | [empty-health](../../../build/direction-shots/empty-health-en-default.png) | [FAIL · 114 findings](../../../build/scratch/s8-compare-r2/empty-health/report.txt) | The card spans 164–443. Heading ink starts at 273 → 272. Check devices ink starts at 363 in both. | Default and AX3 fit, including the full two-line AX3 title and Geräte prüfen. [Images](../../../build/scratch/s8-compare-r2/empty-health/review.png) |
| [144:3102](figma/frames/144-3102.tsx) | [sync-error](../../../build/direction-shots/sync-error-en-default.png) | [FAIL · 277 findings](../../../build/scratch/s8-compare-r2/sync-error/report.txt) | The banner spans 164–221 and the scores start at 232 in both. The Info glyph spans (35,185)–(51,201) exclusive in both. D-L6 adds the error and HRV dots. The Recovery glow uses the shared Today blur. | Default and AX3 fit. The retry instruction wraps within the banner. The full “+9 % ggü. 7 T.” fits on one line at both sizes. [Default](../../../build/scratch/s8-compare-r3/sync-error-de-default-hrv.png) · [AX3](../../../build/scratch/s8-compare-r3/sync-error-de-ax3-hrv.png) |
| [144:3250](figma/frames/144-3250.tsx) | [page-error](../../../build/direction-shots/page-error-en-default.png) | [FAIL · 110 findings](../../../build/scratch/s8-compare-r2/page-error/report.txt) | The error and Details cards start at 164 and 424. Their 10 pt gap and the divider at 475 match. Request ID ink starts at (308,445) in both. | Default fits. Request-ID, its value and Details kopieren are visible. [Images](../../../build/scratch/s8-compare-r2/page-error/review.png) |
| [144:3306](figma/frames/144-3306.tsx) | [busy](../../../build/direction-shots/busy-en-default.png) | [FAIL · 102 findings](../../../build/scratch/s8-compare-r2/busy/report.txt) | Both show 30 seconds, an 84 pt fill on a 240 pt track at y 351, and Details at 424. Line one ends with “signed” in both. The second line’s ink starts at (190,315) → (190,313) with a 1 pt difference at its bottom edge (text rasterisation). | Default and AX3 fit. The AX3 countdown takes three lines and the ID fits on one. [Images](../../../build/scratch/s8-compare-r2/busy/review.png) |
| [144:3361](figma/frames/144-3361.tsx) | [signed-out](../../../build/direction-shots/signed-out-en-default.png) | [FAIL · 80 findings](../../../build/scratch/s8-compare-r2/signed-out/report.txt) | The lock tile begins at 104. Apple spans 630–685 and Google spans 694–749 in both. Title ink starts at 181 → 182. | Default fits. Both providers, the session message and the ID are visible. [Images](../../../build/scratch/s8-compare-r2/signed-out/review.png) |
| [144:3388](figma/frames/144-3388.tsx) | [sign-in-error](../../../build/direction-shots/sign-in-error-en-default.png) | [FAIL · 266 findings](../../../build/scratch/s8-compare-r5/sign-in-error/report.txt) | The banner spans 556–613 and Apple starts at 630 in both. D-L6 moves title ink from x 76 to 89. The second line starts at (77,590) in both. The round-5 English header changes by one level at native (123,270). [Header detail](../../../build/scratch/s8-compare-r5/sign-in-error-en-default-pair.png) | Default fits. The banner and both complete lines of legal copy are visible. [Images](../../../build/scratch/s8-compare-r2/sign-in-error/review.png) |

Each image strip shows Figma, the English default, the German default and, where captured, German AX3. The strict reports include glyph contours, native glass and shadows, the image mask and region pairings. D-L6 gives the state/date line Carbon text and a 6 pt dot. The shared Today Recovery gradient retains the native blur measured in slice 3. All nine round-1 corrections are visible in the round-2 captures. Every German default and AX3 capture outside the requested fixes and the Recovery diagnostic matched its previously inspected PNG byte for byte.

**Earlier captures.** All 60 English screens, 60 German screens and 31 components match the slices 1–7 baseline byte for byte, including all 16 Today and no-device variants. [151 round-5 byte comparisons](../../../build/scratch/s8-compare-r5/regressions.tsv)

**Round 2 to round 3.** Of 72 captures across 25 state frames, 65 match exactly. Six expected changes cover Calibrating AX3 in both languages and German Offline Today and Sync Error at both sizes. The seventh is German Loading Muscles at default size. At native (1043,224) its header changes from #F6F6F6 to #F5F5F6 and at (123,270) from #F4F4F5 to #F5F5F5. Those are its only changed pixels. The English default Calibrating comparison reproduces the round-2 report byte for byte. [Round-to-round hashes](../../../build/scratch/s8-compare-r3/r2-r3.tsv)

**Round 3 to round 5.** Across 25 state frames, 69 of 72 PNGs match exactly. English Calibrating AX3 resolves the overlap. German Calibrating AX3 and both defaults retain their original bytes. The two additional differences are confined to native header controls. German Loading Muscles reverts to round 2 at two pixels. English Sign-in Error changes by one level at one pixel. [Round-to-round hashes](../../../build/scratch/s8-compare-r5/r3-r5.tsv) · [Changed header pixels](../../../build/scratch/s8-compare-r5/other-differences.tsv)

**Capture impact of the round-2 code changes.** Busy now retries at zero. Re-selecting Today and replacing an in-flight timer also affect interactive journeys. The 96-shot matrix in each language holds the clock and captures each page on arrival. These changes do not alter any drawn initial state. No additional still captures are required for these findings. The lead verified the strict round-3 build. The combined hosted run is tracked separately.

## Slice 9 · Announcements

Both final bundles passed. All 210 screen PNGs are 1179 × 2556. All 31 component PNGs passed their individual 3× dimension checks. The strict comparator returned FAIL on every mapped comparison. Each report lists its individual colour and geometry findings, including native text rasterization, rounded display corners and region pairings. Coordinates below are in points unless marked native pixels.


| Surface | Measured result | Strict report |
|---|---|---|
| Announcement | EN and DE match the white card at (14,232), 365 × 130 pt, with a 10 pt gap before the scores. Both descriptions wrap to two lines. Residuals include Inter contours and the existing Today Recovery gradient (#106B3C → #0E6638 at 116,376 in EN). | [EN](../../../build/scratch/s9-shots/compare/announcement-en-default/report.txt) · [DE](../../../build/scratch/s9-shots/compare/announcement-de-default/report.txt) |
| What’s new | EN and DE sheet tops match y 418. Native floating chrome insets each side 8 pt. The feature group measures (23,510,347,219) against (16,514,361,228), and Continue measures (23,748,347,54) against (16,762,361,56). Ground dimming matches #ABABAB at (90,175). Sheet material samples #E5E5E7 against #EBEBED at (20,500). The system-sheet scaling follows D-L34. All German descriptions fit. | [EN](../../../build/scratch/s9-shots/compare/whats-new-sheet-en-default/report.txt) · [DE](../../../build/scratch/s9-shots/compare/whats-new-sheet-de-default/report.txt) |

## Owner follow-up · 2026-12-13

| Surface | Measured result | Strict report |
|---|---|---|
| Welcome · Recovery | The EN active indicator matches at y 620. D-L6 adds a 6 pt status dot and shifts the summary title 12 pt. The sun tile rounds #E7FC9B → #E8FD9B. The native subtitle wraps differently from the drawing. German fits in three lines. | [EN](../../../build/scratch/s9-shots/compare/onboarding-welcome-en-default/report.txt) |
| Welcome · Sleep | The violet score tile, both compact tiles, buttons and second indicator align. The white % ink starts at (112,206) against (116,205). DirectionWelcomePicture.swift positions it after the variable-width numeral; the Sleep-only 4 pt correction moves it to x116 (**fixed, re-capture pending (lead)**). German headline and subtitle fit on two and three lines. | [EN](../../../build/scratch/s9-shots/compare/onboarding-welcome-sleep-en-default/report.txt) |
| Welcome · Strain | The orange tile and the third indicator align. In the score the EN “12.4” uses native Inter glyph contours (e.g. the upper glyph region starts at x123 against 124). The German headline and subtitle each use three lines and remain separate. | [EN](../../../build/scratch/s9-shots/compare/onboarding-welcome-strain-en-default/report.txt) |
| Launch · Start | Cloud #F2F2F4 fills the field and the initial tile is invisible. The native blurred highlight contour measures (108,48,285,86) against (98,48,295,95); at (190,90) #F7F7F8 becomes #F6F6F8. | [EN](../../../build/scratch/s9-shots/compare/launch-start-en-default/report.txt) |
| Launch · Mark | The centered 112 pt tile matches; the solid Volt sample spans (141,370,111,112) in both images. Solid Carbon wordmark ink is 74 × 16 pt against 73 × 16. The ground retains the Start blur difference. | [EN](../../../build/scratch/s9-shots/compare/launch-mark-en-default/report.txt) |
| Launch · Handoff | The Volt Quick Add disk lands at x321, width 56; full Volt ink begins at y780 against 779. The visible Today retains its gradient and dock-shadow differences; the bright dock edge reaches y770 against 774. | [EN](../../../build/scratch/s9-shots/compare/launch-handoff-en-default/report.txt) |
| Profile · App icon | EN and DE fit, including the German caption on one line. Against Goal, the same Select row has 56 pt height, 8 pt gaps, a 24 pt radio and the Button text style. The selected radio occupies the same x position and differs by 160 pt vertically between the first App icon and third Goal row. Each icon preview is 40 pt. Carbon #151515, Pure #FFFFFF, Cloud #F2F2F4, Muted #6C6C73 and inactive #C9C9CF occur in both captures. | [EN](../../../build/direction-shots/app-icon-en-default.png) · [DE](../../../build/direction-shots/app-icon-de-default.png) · [Goal](../../../build/direction-shots/goal-en-default.png) |

All three German Welcome pages show their complete heading, illustration labels, subtitle and both buttons, with no visible ellipsis or overflow. German uses the tallest page to position the common indicator. The English frames are the geometry references for Welcome.

### Earlier captures

SHA-256 matched 183 of 192 earlier screens and all 31 components (214/223). Quick Add and the ordinary Today captures retained their bytes. The table lists every changed earlier PNG. For German changes without a German frame, the linked report uses the corresponding English layout; translated glyph widths contribute to its findings. [Complete hashes](../../../build/scratch/s9-shots/hashes.tsv) · [Native changed-pixel bounds and maximum channel deltas](../../../build/scratch/s9-shots/deltas.txt)

| Earlier PNG | Difference from slice 8 | Reference comparison |
|---|---|---|
| `loading-muscles-de-default.png` | 2 native pixels at (123,270) and (1043,224) changed by one channel level. No measurable movement. Consistent with native header-control rasterization; the images cannot attribute this to a particular modifier. | [DE](../../../build/scratch/s9-shots/compare/loading-muscles-de-default/report.txt) |
| `loading-muscles-en-default.png` | 2 native pixels at (123,270) and (1043,224) changed by one channel level. No measurable movement. Consistent with native header-control rasterization; the images cannot attribute this to a particular modifier. | [EN](../../../build/scratch/s9-shots/compare/loading-muscles-en-default/report.txt) |
| `onboarding-welcome-de-default.png` | Carousel copy layout and indicator spacing changed. Subtitle ink still occupies three lines at y510–567. The indicator sample moved from y620 to 649 to accommodate the tallest German page. | [DE](../../../build/scratch/s9-shots/compare/onboarding-welcome-de-default/report.txt) |
| `onboarding-welcome-en-default.png` | Carousel copy layout and indicator spacing changed. Subtitle ink still occupies three lines at y510–567. The selected indicator still begins at y620; the change is horizontal spacing and subtitle wrapping. | [EN](../../../build/scratch/s9-shots/compare/onboarding-welcome-en-default/report.txt) |
| `select-activity-de-default.png` | 1 native pixel at (123,270) changed by one channel level. No measurable movement. Consistent with native header-control rasterization; the images cannot attribute this to a particular modifier. | [DE](../../../build/scratch/s9-shots/compare/select-activity-de-default/report.txt) |
| `select-activity-en-default.png` | 1 native pixel at (123,270) changed by one channel level. No measurable movement. Consistent with native header-control rasterization; the images cannot attribute this to a particular modifier. | [EN](../../../build/scratch/s9-shots/compare/select-activity-en-default/report.txt) |
| `sign-in-error-en-default.png` | 1 native pixel at (123,270) changed by one channel level. No measurable movement. Consistent with native header-control rasterization; the images cannot attribute this to a particular modifier. | [EN](../../../build/scratch/s9-shots/compare/sign-in-error-en-default/report.txt) |
| `units-display-de-default.png` | The new App icon row and divider extend the Display group by one 52 pt row. Changes occupy native rows 941–1163; the upper settings retain their positions. | [DE](../../../build/scratch/s9-shots/compare/units-display-de-default/report.txt) |
| `units-display-en-default.png` | The new App icon row and divider extend the Display group by one 52 pt row. Changes occupy native rows 941–1163; the upper settings retain their positions. | [EN](../../../build/scratch/s9-shots/compare/units-display-en-default/report.txt) |

### Review against the app CI brief

| Review class | Disposition for this follow-up |
|---|---|
| Consent and withdrawal | Not applicable. The pictures use existing local fixtures. |
| Stale state | Tested. A second playback request during the first leaves the active clock registration intact. The icon picker reads iOS after selection and on foregrounding. |
| Account switch | Not applicable. The follow-up introduces no account-scoped data. |
| Once only | Tested. A second playback request after completion also leaves the clock registration count intact. Repeated taps during an icon change issue one request. |
| Offline queue | Not applicable. The follow-up queues no network operations. |
| Failure paths | Tested. Cancelling the owning task leaves a recreated root immediately visible. A fake icon refusal preserves the choice reported by the OS and releases the picker for another selection. |
| Flags, rollouts and config | The App icon entry follows iOS alternate-icon support. The hosted navigation test covers both capabilities. Building both alternate sets requires the owner’s Xcode setting. |
| Secrets and logs | Tested. The existing Direction isolation scan passed against the changed sources. |
| Version numbers | Not applicable. The follow-up defines no migration, model or policy version. |
| What the user reads | Catalog coverage and the four English frame strings checked. Hosted tests cover both buttons on every page, the adjustable value, its fixed position and the 44 pt hit area. The icon navigation test checks the active choice, selected trait and row height. The five icon strings use the owner’s English and German. Both language captures succeeded; the measured visual review is above. |

## Slice 10 · The full set (2026-12-13)

**83 screens compared** (11 matching, 72 with remaining differences, 0 not compared). **9 German example frames compared**
(0 matching, 9 with remaining differences, 0 not compared). **1 additional App icon page** is undrawn and was checked
against the components. The three icon export frames supply the artwork for that page.

The table carries forward the screen-level judgments from the earlier sections. Matching includes explicit matches
with accepted rendering notes. The reason shown first is the main one for the screen count.

| Primary reason | Screens | German examples |
|---|---:|---:|
| Text, glyphs and local number formatting | 30 | 2 |
| Glass, shadows and colour blends | 17 | 5 |
| State treatment (D-L6) | 17 | 0 |
| Native sheet presentation | 3 | 2 |
| Layout or added control | 2 | 0 |
| Launch still details | 3 | 0 |

| Screen | Node | Capture name | Result | Where |
|---|---|---|---|---|
| 1 · Welcome (1 of 3) | `132:591` | `onboarding-welcome-en-default.png` | State treatment · D-L6 dot, tint and text wrapping | [Owner follow-up](#owner-follow-up--2026-12-13) |
| 1 · Welcome (2 of 3) | `167:1873` | `onboarding-welcome-sleep-en-default.png` | Text and glyphs · Inter contours and icon tint. Percent ink now starts at the frame’s x116. | [Owner follow-up](#owner-follow-up--2026-12-13) · [Slice 10 report](../../../build/scratch/s10-shots/compare/onboarding-welcome-sleep-en-default/report.txt) |
| 1 · Welcome (3 of 3) | `167:1947` | `onboarding-welcome-strain-en-default.png` | Text and glyphs · native Inter score contours | [Owner follow-up](#owner-follow-up--2026-12-13) |
| 2 · Account | `132:653` | `onboarding-account-en-default.png` | Text and glyphs · 2 pt shorter captions and shared shield stroke | [Slice 6](#slice-6) |
| 3 · Consent | `132:749` | `onboarding-consent-en-default.png` | matching | [Slice 6](#slice-6) |
| 4 · Goal | `132:795` | `onboarding-goal-en-default.png` | Text and glyphs · D-L33 heading ink sits 2 pt lower | [Slice 6](#slice-6) |
| 5 · About you | `132:850` | `onboarding-about-you-en-default.png` | Text and glyphs · Inter estimate ends 2 pt earlier | [Slice 6](#slice-6) |
| 6 · What do you wear | `132:898` | `onboarding-wear-en-default.png` | State treatment · D-L6 Carbon captions and 6 pt dots | [Slice 6](#slice-6) |
| 7a · Direct connection | `132:962` | `onboarding-direct-en-default.png` | Text and glyphs · heavier shared watch stroke and Inter captions | [Slice 6](#slice-6) |
| 7b · No device | `132:1028` | `onboarding-no-device-en-default.png` | Text and glyphs · Inter heading and captions, plus icon tint | [Slice 6](#slice-6) |
| 8 · Apple Health | `132:1088` | `onboarding-apple-health-en-default.png` | Glass and shadows · D-L21 outer shadow and switches, plus subtitle ink | [Slice 6](#slice-6) |
| 9 · Connected | `132:1154` | `onboarding-connected-en-default.png` | Text and glyphs · shared check stroke and heart tint | [Slice 6](#slice-6) |
| 10 · Notifications | `132:1212` | `onboarding-notifications-en-default.png` | Glass and shadows · D-L21 float material, plus bell and Inter outlines | [Slice 6](#slice-6) |
| 11 · All set | `132:1262` | `onboarding-all-set-en-default.png` | Text and glyphs · Inter heading width and shared completion check | [Slice 6](#slice-6) |
| Today | `116:494` | `today-en-default.png` | Glass and shadows · D-L21 Recovery glow and dock, plus D-L6 Focus dot | [Slice 3](#slice-3--tabs) |
| Recovery detail | `133:841` | `recovery-detail-en-default.png` | Glass and shadows · Recovery blur and tints, plus D-L6 states and D-L33 date ink | [Slice 4](#slice-4) |
| Sleep detail | `125:761` | `sleep-detail-en-default.png` | State treatment · Stable uses D-L6. The change gap shifts the dots. | [Slice 4](#slice-4) · [Slice 5](#slice-5--profile) |
| Quick Add | `125:483` | `quick-add-en-default.png` | Native sheet · D-L34 inset and dimming, D-L21 material | [Slice 3](#slice-3--tabs) |
| Train | `116:770` | `train-en-default.png` | Glass and shadows · D-L21 dock and chart strokes | [Slice 3](#slice-3--tabs) |
| Train · Load | `133:956` | `train-load-en-default.png` | Text and glyphs · dial captions and numeral widths (D-L33), plus state-dot offsets | [Slice 4](#slice-4) |
| Muscle groups | `133:1101` | `muscle-groups-en-default.png` | State treatment · D-L6 smaller list dots, plus composited tints | [Slice 4](#slice-4) |
| Select activity | `133:1278` | `select-activity-en-default.png` | Glass and shadows · D-L21 search glass and Recovery tint | [Slice 4](#slice-4) |
| Effort | `133:1415` | `effort-en-default.png` | Text and glyphs · D-L33 question ink and small ruler tint differences | [Slice 4](#slice-4) |
| Fuel | `116:1024` | `fuel-en-default.png` | Glass and shadows · D-L21 dock and native icon and bar edges | [Slice 3](#slice-3--tabs) |
| Nutrition score | `134:914` | `nutrition-score-en-default.png` | State treatment · D-L6 Good dot and D-L33 energy-note ink | [Slice 4](#slice-4) |
| Nutrition · Quality | `134:1024` | `nutrition-quality-en-default.png` | State treatment · D-L6 contributor and Deficit dots, plus trend-dot spacing | [Slice 4](#slice-4) |
| Health | `116:1295` | `health-en-default.png` | Glass and shadows · D-L21 dock and native chart strokes | [Slice 3](#slice-3--tabs) |
| RYFT Age | `134:1165` | `ryft-age-en-default.png` | State treatment · D-L6 VO₂ dot, plus factor spacing and D-L33 score ink | [Slice 4](#slice-4) |
| Profile | `134:1268` | `profile-en-default.png` | State treatment · D-L6 sync and On, plus D-L33 banner ink | [Slice 5](#slice-5--profile) |
| Profile · More | `134:1384` | `profile-more-en-default.png` | Layout · D-L44 pinned header, plus the D-L6 Connected dot | [Slice 5](#slice-5--profile) |
| RYFT Plus | `134:1505` | `ryft-plus-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Body and baselines | `138:1122` | `body-baselines-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Goal | `138:1175` | `goal-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Account | `138:1217` | `account-en-default.png` | Glass and shadows · shared cover glass and type after the email ink fix | [Slice 5](#slice-5--profile) |
| Notifications | `138:1261` | `notifications-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Units and display | `138:1306` | `units-display-en-default.png` | Added control · owner follow-up adds the App icon row and divider | [Owner follow-up](#owner-follow-up--2026-12-13) |
| Training | `138:1338` | `training-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Journal | `138:1374` | `journal-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Bedtime and wake (Sleep dial) | `138:1425` | `bedtime-wake-en-default.png` | Glass and shadows · D-L21 Wake handle shadow | [Slice 5](#slice-5--profile) |
| Devices and sync | `138:1508` | `devices-sync-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Advanced | `144:3458` | `advanced-en-default.png` | Text and glyphs · D-L33 note width and D-L21 thumb shadow | [Slice 5](#slice-5--profile) |
| Apple Health | `138:1576` | `apple-health-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| Privacy and data | `138:1623` | `privacy-data-en-default.png` | State treatment · D-L6 Granted dot and Carbon ink | [Slice 5](#slice-5--profile) |
| What’s new | `138:1667` | `whats-new-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| How RYFT scores | `138:1698` | `how-ryft-scores-en-default.png` | Glass and shadows · Recovery tint differs by one blue level | [Slice 5](#slice-5--profile) |
| Help and feedback | `138:1769` | `help-feedback-en-default.png` | Text and glyphs · D-L33 header ink and fixture request ID | [Slice 5](#slice-5--profile) |
| Legal text | `138:1827` | `legal-text-en-default.png` | matching | [Slice 5](#slice-5--profile) |
| No device · Today (morning) | `139:1231` | `no-device-morning-en-default.png` | State treatment · D-L6 dots, D-L59 two-line copy and composited icon tint | [Slice 7](#slice-7--no-device) |
| No device · Morning check-in | `139:1318` | `morning-check-in-en-default.png` | Text and glyphs · native subtitle wrapping keeps “a range.” together | [Slice 7](#slice-7--no-device) |
| No device · Add sleep | `139:1376` | `add-sleep-en-default.png` | Native sheet · corners and text rasterization | [Slice 7](#slice-7--no-device) |
| No device · Today (checked in) | `139:1468` | `no-device-checked-in-en-default.png` | State treatment · D-L6 saved-state and Estimate dots, plus saved icon tint | [Slice 7](#slice-7--no-device) |
| No device · Sleep detail | `139:1547` | `entered-sleep-en-default.png` | State treatment · D-L6 dots and translucent bar tint | [Slice 7](#slice-7--no-device) |
| No device · Health | `139:1636` | `no-device-health-en-default.png` | State treatment · D-L6 Needs a device dot, plus glass and glyph edges | [Slice 7](#slice-7--no-device) |
| Today · Loading | `137:1033` | `loading-today-en-default.png` | Glass and shadows · native glass and glyph edges, with card anchors aligned | [Slice 8](#slice-8--states) |
| Train · Loading | `137:1205` | `loading-train-en-default.png` | Glass and shadows · native glass and glyph edges, with activity placeholders held | [Slice 8](#slice-8--states) |
| Fuel · Loading | `137:1342` | `loading-fuel-en-default.png` | Glass and shadows · native glass and glyph edges, with balance and dividers aligned | [Slice 8](#slice-8--states) |
| Health · Loading | `137:1501` | `loading-health-en-default.png` | Glass and shadows · native glass and glyph edges, with Focus placeholders aligned | [Slice 8](#slice-8--states) |
| Recovery detail · Loading | `144:1322` | `loading-recovery-en-default.png` | Text and glyphs · shared glyph and region pairing differences | [Slice 8](#slice-8--states) |
| Sleep detail · Loading | `144:1480` | `loading-sleep-en-default.png` | Text and glyphs · native contours, with all four stage tracks aligned | [Slice 8](#slice-8--states) |
| Train · Load · Loading | `144:1690` | `loading-train-load-en-default.png` | Text and glyphs · Cardio ink starts 1 pt lower | [Slice 8](#slice-8--states) |
| Nutrition score · Loading | `144:1901` | `loading-nutrition-en-default.png` | Text and glyphs · native contours and region pairings, with target anchors aligned | [Slice 8](#slice-8--states) |
| RYFT Age · Loading | `144:2054` | `loading-age-en-default.png` | Text and glyphs · update ink ends 1 pt higher | [Slice 8](#slice-8--states) |
| Select activity · Loading | `144:2197` | `loading-activity-en-default.png` | Text and glyphs · native glyph contours and region pairings | [Slice 8](#slice-8--states) |
| Muscle groups · Loading | `144:2372` | `loading-muscles-en-default.png` | Text and glyphs · native header and segment glyph rasterization | [Slice 8](#slice-8--states) |
| Profile · Loading | `144:2569` | `loading-profile-en-default.png` | Text and glyphs · native contours and region pairings, with identity and Plus aligned | [Slice 8](#slice-8--states) |
| RYFT Plus · Loading (prices) | `144:2739` | `loading-plus-en-default.png` | Text and glyphs · native contours, with plan borders and placeholder action fill aligned | [Slice 8](#slice-8--states) |
| Today · Calibrating | `137:1701` | `calibrating-today-en-default.png` | State treatment · D-L6 Calibrating dot and count ink edge | [Slice 8](#slice-8--states) |
| Today · Offline | `137:1857` | `offline-today-en-default.png` | State treatment · D-L6 banner dot and shared Recovery glow | [Slice 8](#slice-8--states) |
| Train · Empty | `144:2815` | `empty-train-en-default.png` | Glass and shadows · native dock and glyph edges, with card and action aligned | [Slice 8](#slice-8--states) |
| Fuel · Empty | `144:2882` | `empty-fuel-en-default.png` | Text and glyphs · first meal ink starts 1 pt lower | [Slice 8](#slice-8--states) |
| Sleep detail · No data | `144:2950` | `empty-sleep-en-default.png` | Text and glyphs · shared contour and region differences, with action ink aligned | [Slice 8](#slice-8--states) |
| Select activity · No results | `144:3009` | `empty-activity-en-default.png` | Text and glyphs · native contours, with search and clear glyph anchors checked | [Slice 8](#slice-8--states) |
| Health · Empty | `144:3057` | `empty-health-en-default.png` | Text and glyphs · heading ink starts 1 pt higher | [Slice 8](#slice-8--states) |
| Today · Sync error | `144:3102` | `sync-error-en-default.png` | State treatment · D-L6 error and HRV dots, plus shared Recovery glow | [Slice 8](#slice-8--states) |
| Recovery detail · Error | `144:3250` | `page-error-en-default.png` | Text and glyphs · native contours, with both cards and request ID anchor aligned | [Slice 8](#slice-8--states) |
| Error · Busy | `144:3306` | `busy-en-default.png` | Text and glyphs · second line’s ink starts 2 pt higher | [Slice 8](#slice-8--states) |
| Error · Signed out | `144:3361` | `signed-out-en-default.png` | Text and glyphs · title ink starts 1 pt lower | [Slice 8](#slice-8--states) |
| Onboarding 2 · Sign-in error | `144:3388` | `sign-in-error-en-default.png` | State treatment · D-L6 dot moves the title ink right | [Slice 8](#slice-8--states) |
| Today · Announcement | `157:1782` | `announcement-en-default.png` | Glass and shadows · Today Recovery gradient and native Inter outlines | [Slice 9](#slice-9--announcements) |
| Today · What’s new | `157:1948` | `whats-new-sheet-en-default.png` | Native sheet · D-L34 8 pt side insets, content scaling and material | [Slice 9](#slice-9--announcements) |
| Launch 1 · System launch screen | `168:1878` | `launch-start-en-default.png` | Launch still · Cloud with tile invisible. Highlight differs. Check the system colour and motion on device. | [Owner follow-up](#owner-follow-up--2026-12-13) · [Slice 10 report](../../../build/scratch/s10-shots/compare/launch-start-en-default/report.txt) |
| Launch 2 · Mark | `168:2026` | `launch-mark-en-default.png` | Launch still · centred 112 pt Volt tile. Wordmark ink and highlight differ. Check the motion on device. | [Owner follow-up](#owner-follow-up--2026-12-13) · [Slice 10 report](../../../build/scratch/s10-shots/compare/launch-mark-en-default/report.txt) |
| Launch 3 · Hand-off to Today | `168:2174` | `launch-handoff-en-default.png` | Launch still · 56 pt Quick Add disk and plus on Today. Volt starts 1 pt lower and the dock shadow differs. Check the motion on device. | [Owner follow-up](#owner-follow-up--2026-12-13) · [Slice 10 report](../../../build/scratch/s10-shots/compare/launch-handoff-en-default/report.txt) |
| Today (DE) | `148:1649` | `today-de-default.png` | Glass and shadows · D-L21 dock and Recovery glow, D-L6 Focus and D-L38 percent spacing | [Slice 3](#slice-3--tabs) |
| Train (DE) | `148:1774` | `train-de-default.png` | Text and glyphs · D-L38 formatting and approved Train copy, plus dock glass | [Slice 3](#slice-3--tabs) |
| Fuel (DE) | `148:1864` | `fuel-de-default.png` | Glass and shadows · D-L21 dock and chart edges, plus D-L38 separators | [Slice 3](#slice-3--tabs) |
| Health (DE) | `148:1958` | `health-de-default.png` | Glass and shadows · D-L21 dock and chart strokes, plus D-L38 numbers | [Slice 3](#slice-3--tabs) |
| Quick Add (DE) | `148:2092` | `quick-add-de-default.png` | Native sheet · D-L34 insets and Recent divider, D-L21 material | [Slice 3](#slice-3--tabs) |
| Sleep detail (DE) | `148:2353` | `sleep-detail-de-default.png` | Text and glyphs · D-L38 percent spaces and change-dot offsets, with stage tracks aligned | [Slice 4](#slice-4) · [Slice 5](#slice-5--profile) |
| Recovery detail (DE) | `148:2495` | `recovery-detail-de-default.png` | Glass and shadows · green score-card edge, with the fourteen bars aligned | [Slice 4](#slice-4) |
| Today · Announcement (DE) | `157:2137` | `announcement-de-default.png` | Glass and shadows · Today Recovery gradient and native Inter outlines | [Slice 9](#slice-9--announcements) |
| Today · What’s new (DE) | `157:2265` | `whats-new-sheet-de-default.png` | Native sheet · D-L34 side insets, content scaling and material | [Slice 9](#slice-9--announcements) |
| Profile · App icon | — | `app-icon-{en,de}-default.png` | undrawn, checked against the components (owner follow-up) | [Owner follow-up](#owner-follow-up--2026-12-13) |

### Components

All 31 indexed sets and masters have PNGs in [the component reference folder](figma/components/). The
[component slug report](#component-slug-report) records a comparison for each, and
[Slice 3](#component-results) records 17 matching sets and 14 with accepted differences. The six sets in
[the index](figma/components.md) cover 31 variants, and the 25 standalone masters bring the total to 56.
The 12 references missing at Slice 2 were compared by Slice 3. **Zero remain not compared (Figma budget).**

### This session’s captures

The 241 PNGs include 210 screen captures and 31 component captures. Compared with the pre-session baseline,
236 are byte-identical, five changed, none are new and none are missing. All components and all six launch stills
are byte-identical. The German indicator moved up 85 native pixels on every Welcome page. The three pages share
one height set by the tallest page’s copy. The shorter Train and Fuel headline went from three lines to two.

| Changed PNG | What changed |
|---|---|
| `loading-muscles-de-default.png` | Two header pixels changed by one RGB level. Rendering noise. |
| `onboarding-welcome-de-default.png` | Shared indicator moved up. The copy stayed in place. |
| `onboarding-welcome-sleep-de-default.png` | The percent sign moved 4 pt right, the subtitle uses the owner’s shorter German copy, and the shared indicator moved up. |
| `onboarding-welcome-sleep-en-default.png` | Only the percent-sign pixels changed. The left edge moves from x112 to x116, matching the Figma x-position. |
| `onboarding-welcome-strain-de-default.png` | The new German headline takes two lines, its subtitle was reworded, and the shared indicator moved up. |

All three German Welcome pages have two headline lines and three subtitle lines. The copy, illustration labels
and buttons fit without clipping. [Slice 10 measurements, reports and pair folder](../../../build/scratch/s10-shots/results.md)

Code review found no blocking issues. Finding 1 was fixed with a `DirectionSources` check for both overlay
call sites. The phase now owns its duration, and the redundant test expectations were removed.

ui-validator (slice 10, changed captures only): no blocking findings. Nits: the German Sleep subtitle ends with a one-word line (solltest.), the owner's wording, kept; the English Sleep percent ink is 12 × 11 against 10 × 11 pt, Inter antialiasing at 15 pt, kept. Confirmed: German fit on all three Welcome pages; wordmark, dots and buttons share one position per language; the German dots moved up 85 px native to the English position; loading-muscles-de's two pixels are corner antialiasing.

Slice 10 cleanup removed earlier evidence under `build/scratch/`. The older links above remain as a record of where it was captured.
