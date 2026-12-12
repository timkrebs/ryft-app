# Component tokens

## Colours

Values come from visible code literals, variable fallbacks and the saved tab-bar variables. Eight-digit hex is RRGGBBAA. SVG-only paints have no inspectable value in the saved code. Component slugs link to their raw reads in the [index](components.md).

| Name or use | Observed hex | Opacity | Components | Handover §1 |
|---|---|---|---|---|
| Shadow ink | `#14141F1A` | 10.2% | notification, segmented | §1 specifies shadow opacity only. See [effects](effects.md). |
| Shadow ink | `#14141F24` | 14.12% | tab-bar | §1 specifies shadow opacity only. See [effects](effects.md). |
| Inactive grey | `#C9C9CF` | 100% | select-row | Matches the unbound grey in §1. |
| Active tab fill | `#E9E9ED` | 100% | tab-bar | Additional fill, absent from §1. |
| carbon | `#151515` | 100% | announcement-card, banner, button-dark, button-primary, button-secondary, chip, dial, empty-state, feature-row, input-field, list-row, list-row-two-lines, macro-row, metric-tile, notification, progress, ruler, score-ring, segmented, select-row, sheet-header, sleep-dial, stage-row, tab-bar, week-day | Matches §1. |
| carbon | `#1515152E` | 18.04% | sheet-header | Matches base RGB. §1 gives no alpha for this tint. |
| cloud | `#F2F2F4` | 100% | feature-row, list-row, macro-row, ruler, segmented, stage-row | Matches §1. |
| hairline | `#E4E4E8` | 100% | button-secondary, chip, input-field, progress, select-row | Matches §1. |
| muted | `#6C6C73` | 100% | announcement-card, banner, button-quiet, empty-state, feature-row, input-field, list-row, list-row-two-lines, macro-row, metric-tile, notification, segmented, select-row, sleep-dial, stage-row, week-day | Matches §1. |
| pure | `#FFFFFF` | 100% | announcement-card, banner, button-dark, button-secondary, card, chip, empty-state, feature-row, input-field, list-row, list-row-two-lines, metric-tile, segmented, select-row, week-day | Matches §1. |
| pure | `#FFFFFFB8` | 72.16% | tab-bar | Matches glass fill 72%. |
| pure | `#FFFFFFE6` | 90.2% | notification, tab-bar | Matches glass edge 90%. Notification also uses this opacity as its fill, unspecified in §1. |
| recovery | `#24A567` | 100% | metric-tile | Matches §1. Delta usage differs from §0.2 and §4 (see below). |
| recovery | `#24A56724` | 14.12% | list-row-two-lines | Matches base RGB. §1 gives no alpha for this tint. |
| sleep | `#7862E9` | 100% | bars, stage-row | Matches §1. |
| sleep | `#7862E929` | 16.08% | banner | Matches base RGB. §1 gives no alpha for this tint. |
| strain | `#FF6334` | 100% | macro-row | Matches §1. |
| strain | `#FF633452` | 32.16% | ruler | Matches base RGB. §1 gives no alpha for this tint. |
| volt | `#D1FA38` | 100% | announcement-card, button-primary, empty-state, notification, tab-bar | Matches §1. |

## Shape and spacing in context

| Property | Handover §1 (and §4 where noted) | Component evidence | Finding |
|---|---|---|---|
| Screen margins / card spacing | 14 cards, 16 fields and buttons, 22 titles. Card gap 10. | 365-wide card and 361-wide fields/buttons are consistent with 14 and 16 on a 393-wide screen. Sheet-header title starts at x = 22. | Screen instances and inter-card gaps fall outside this page. |
| Card surface | Flat white, radius 24, no stroke or shadow. | card, metric-tile, empty-state and announcement-card use pure white and radius 24 with no explicit stroke or shadow on the card. | Match. |
| Banner, select row, field | Radii 20, 20, 18. | banner 20, select-row 20, input-field 18. Input-field and unselected select-row use a 1 pt hairline. Selected row uses a 1.5 pt Carbon outline (§4). | Match. |
| Pills | Half height. Buttons 56 or 44, chip 32, action pill 40, tab bar 62. | button-primary/secondary/dark 56/28, button-quiet 44/22, chip 32/16, empty-state action 40/20, tab-bar body 62/31. | Match (height/radius). |
| Icon tiles | Radius 10–12. §4 calls for a circle on Feature row. | list-row and list-row-two-lines 10, banner and announcement-card 12. feature-row is a 40 pt circle with radius 20. The notification’s 36 pt App icon has radius 9. | Standard tiles match. App icon uses a smaller radius. Feature circle matches §4. |
| Other named heights | Circle 40, Quick Add 56, list rows 52/60, announcement 130, feature 76. | circle-button 40, tab-bar Quick add 56, list-row 52, list-row-two-lines 60, announcement-card 130, feature-row 76. Announcement close visual 28 (§4). | Match. The TSX gives visual sizes only for the 44 pt hit areas in §4. |
| Content insets and gaps | §1 covers screen padding and gaps between cards. | feature-row has explicit leading/trailing padding 14/16, icon-to-text gap 12 and title-to-detail gap 3. announcement-card link uses gap 2. banner starts its tile at 10, both list rows and announcement-card at 14. select-row text starts 18 from the outer edge (17 + 1 or 16.5 + 1.5). input-field text starts 18 (17 + 1). | Additional component spacing. |
| Delta treatment | Handover §0.2 and §4 require Carbon text with a coloured 6 pt dot. | metric-tile renders “+2% vs. 7d” in 11 pt Recovery (#24A567), with no separate dot. | Differs. |
| State markers | §0.2 specifies a 6 pt coloured dot for deltas and states. | chip has a 6 pt Dot. stage-row has an 8 pt Dot, and week-day has an 8 pt State graphic below the date. | The latter two slots are larger than the stated dot size. The SVG paint bounds are unavailable. |
| Chart paints | §1 describes chart colours as unbound hex values. | bars emits a sleep variable fallback, stage-row uses cloud/sleep, macro-row uses cloud/strain, and ruler uses cloud/carbon plus a literal translucent Strain band. | The exported chart CSS includes variables. Native Figma binding IDs are unavailable in these reads. |

## Dimensions in the returned code

Values are design points at 1×. A square side sets both width and height. The named comparisons above apply to their specific layers. Other dimensions are additional detail where §1 gives no value for that layer.

| Property | pt | Components |
|---|---|---|
| Corner radius | 1.5 | bars |
| Corner radius | 2 | progress, ruler |
| Corner radius | 2.5 | sheet-header |
| Corner radius | 3 | ruler, stage-row |
| Corner radius | 4.5 | macro-row |
| Corner radius | 7 | select-row |
| Corner radius | 9 | notification |
| Corner radius | 10 | list-row, list-row-two-lines |
| Corner radius | 12 | announcement-card, banner |
| Corner radius | 15 | segmented |
| Corner radius | 16 | chip, week-day |
| Corner radius | 18 | input-field, segmented |
| Corner radius | 20 | banner, empty-state, feature-row, notification, select-row |
| Corner radius | 22 | button-quiet |
| Corner radius | 24 | announcement-card, card, empty-state, metric-tile |
| Corner radius | 25 | tab-bar |
| Corner radius | 28 | button-dark, button-primary, button-secondary |
| Corner radius | 31 | tab-bar |
| Stroke width | 1 | button-secondary, chip, input-field, select-row, tab-bar |
| Stroke width | 1.5 | select-row |
| Height | 4 | progress |
| Height | 5 | sheet-header |
| Height | 6 | ruler, stage-row |
| Height | 9 | bars, macro-row |
| Height | 11 | bars |
| Height | 12 | bars |
| Height | 14 | bars |
| Height | 15 | bars |
| Height | 16 | macro-row, stage-row |
| Height | 17 | bars |
| Height | 18 | bars, ruler |
| Height | 20 | bars, ruler |
| Height | 21 | bars |
| Height | 27 | bars |
| Height | 30 | bars, segmented, trend |
| Height | 31 | toggle |
| Height | 32 | chip |
| Height | 36 | segmented |
| Height | 40 | empty-state |
| Height | 44 | button-quiet |
| Height | 50 | tab-bar |
| Height | 52 | list-row |
| Height | 56 | button-dark, button-primary, button-secondary, select-row |
| Height | 58 | banner |
| Height | 60 | input-field, list-row-two-lines |
| Height | 62 | tab-bar |
| Height | 64 | notification |
| Height | 68 | select-row, week-day |
| Height | 76 | feature-row, metric-tile, sheet-header |
| Height | 120 | card |
| Height | 130 | announcement-card |
| Height | 250 | empty-state |
| Square side | 6 | chip |
| Square side | 8 | stage-row, week-day |
| Square side | 16 | announcement-card, list-row, list-row-two-lines, metric-tile, select-row, sleep-dial |
| Square side | 18 | list-row, list-row-two-lines |
| Square side | 20 | announcement-card, banner, circle-button, feature-row, sheet-header |
| Square side | 22 | tab-bar |
| Square side | 24 | empty-state, select-row |
| Square side | 28 | announcement-card |
| Square side | 30 | sleep-dial |
| Square side | 32 | list-row, list-row-two-lines |
| Square side | 36 | notification, sheet-header |
| Square side | 38 | banner |
| Square side | 40 | announcement-card, circle-button, feature-row |
| Square side | 56 | empty-state, tab-bar |
| Square side | 120 | score-ring |
| Square side | 140 | dial |
| Square side | 250 | sleep-dial |
| Width | 3 | bars |
| Width | 4 | ruler |
| Width | 24 | progress |
| Width | 36 | sheet-header |
| Width | 46 | week-day |
| Width | 51 | toggle |
| Width | 62 | chip |
| Width | 66 | tab-bar |
| Width | 69 | stage-row |
| Width | 70 | bars |
| Width | 72 | chip |
| Width | 89 | ruler |
| Width | 95 | empty-state |
| Width | 123 | macro-row |
| Width | 124 | trend |
| Width | 150 | stage-row |
| Width | 164 | progress |
| Width | 176 | macro-row |
| Width | 177.5 | segmented |
| Width | 178 | metric-tile |
| Width | 280 | empty-state |
| Width | 283 | announcement-card |
| Width | 296 | tab-bar |
| Width | 329 | macro-row, notification, ruler, stage-row |
| Width | 361 | button-dark, button-primary, button-quiet, button-secondary, feature-row, input-field, segmented, select-row |
| Width | 363 | tab-bar |
| Width | 365 | announcement-card, banner, card, empty-state, list-row, list-row-two-lines |
| Width | 393 | sheet-header |
| Leading padding | 14 | feature-row |
| Trailing padding | 16 | feature-row |
| Gap | 2 | announcement-card |
| Gap | 3 | feature-row |
| Gap | 12 | feature-row |

## Recurring placement values

The export uses absolute placement. These nonzero x/y offsets occur at least twice, within a component or across components. They measure from each layer’s containing box and include nested placement and text anchors. The preceding comparison identifies meaningful content insets. §1 specifies screen margins separately.

| Axis | pt | Components |
|---|---|---|
| x | 7 | bars, list-row, list-row-two-lines |
| x | 10 | announcement-card, banner, circle-button, feature-row |
| x | 13 | bars, chip, notification |
| x | 14 | announcement-card, chip, list-row, list-row-two-lines, metric-tile |
| x | 16.5 | select-row |
| x | 17 | input-field, select-row |
| x | 19 | week-day |
| x | 28 | progress, tab-bar |
| x | 38 | metric-tile, score-ring |
| x | 39 | metric-tile, tab-bar |
| x | 47 | bars, segmented |
| x | 58 | list-row, list-row-two-lines, notification |
| x | 60 | banner, bars |
| x | 66 | announcement-card, macro-row |
| x | 100 | tab-bar |
| x | 111.5 | tab-bar |
| x | 172 | tab-bar |
| x | 180.5 | button-dark, button-primary, button-quiet |
| x | 182.5 | empty-state |
| x | 183 | tab-bar |
| x | 244 | tab-bar |
| x | 255 | tab-bar |
| x | 317.5 | select-row |
| x | 318 | select-row |
| x | 335 | banner, list-row, list-row-two-lines, sheet-header |
| y | 3 | bars, macro-row, segmented, tab-bar |
| y | 5 | stage-row, tab-bar |
| y | 7 | chip, list-row, list-row-two-lines, ruler |
| y | 8 | chip, notification, sheet-header, week-day |
| y | 9 | banner, bars, input-field, tab-bar |
| y | 10 | announcement-card, banner, bars, circle-button, feature-row, list-row, segmented |
| y | 11 | banner, list-row-two-lines, metric-tile |
| y | 12 | announcement-card, bars, chip, empty-state, metric-tile |
| y | 13 | announcement-card, bars, button-quiet, notification, select-row |
| y | 14 | announcement-card, list-row-two-lines, notification |
| y | 14.5 | select-row |
| y | 15 | bars, select-row |
| y | 17 | list-row, select-row |
| y | 18 | announcement-card, bars, button-secondary, list-row |
| y | 19 | banner, bars, button-dark, button-primary |
| y | 20.5 | select-row |
| y | 21 | bars, select-row |
| y | 28 | sheet-header |
| y | 32 | list-row-two-lines, notification |
| y | 36 | score-ring, sheet-header, tab-bar |
| y | 46 | dial, empty-state, metric-tile |
| y | 50 | sleep-dial, week-day |
| y | 119 | sleep-dial |
