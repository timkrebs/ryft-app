# Package C Figma build spec

Source is the **RYFT · Direction** app page. The workout and journal flows live in **Flows · Workout, meal, journal** (`176:1896`, C7), and additional interaction states live in **Missing screens** (`226:2126`, C8). The German example section has no matching German version of these workout and journal frames (C11). The older German `f3 · Training läuft` (`5:971`) lives in the separate **Prototyp** page (C4). Its metadata was checked during discovery. W6 meal entry starts at `177:1958`.

Coordinates are in points. Each frame has a 393 × 852 content canvas. The PNG adds an 8 pt device border on all sides. In the layout tables, a top-level layer uses screen coordinates and nested layers use coordinates relative to their immediate parent. Text bounds are relative to the parent named in the copy table. When metadata omits instance children, the exported TSX supplies the available offsets and styles. A dash indicates a field the source leaves unspecified. Overlay frames include copy drawn on the underlying screen, even where covered by the sheet. Use the screenshots to place icons and confirm stacking.

Use the light Direction palette and Inter styles. Cloud is `#F2F2F4`, Pure is `#FFFFFF`, Carbon is `#151515`, Volt is `#D1FA38`, Muted is `#6C6C73`, Hairline is `#E4E4E8`, Inactive is `#C9C9CF`, Strain is `#FF6334`, Recovery is `#24A567` and Sleep is `#7862E9`. The prototype’s capture chrome is reference geometry. Use platform status/home insets in the app. Use `DirectionSpacing`, `DirectionRadius`, `DirectionHeight` and `DirectionTextStyle` where their values match the measured layout. For glass sheets, the export uses `#F2F2F4F0`, a 15 pt CSS backdrop blur and a shadow at (0, −10) with 36 pt blur and `#14141F29`. Use the corresponding `DirectionEffect.sheet` SwiftUI effect. Reuse shared typography, component states and glyphs even where a feature needs its own layout.

The interaction tables give Figma’s target IDs and direction names. Durations are reported in milliseconds. Taps listed under dimmed layers are inherited reactions in Figma. A visual affordance without a reaction has no authored destination or animation in this read.

[Frame index](frames.md) · [Figma call log](calls.md) · [Direction tokens](tokens.md) · [Direction components](components.md)

## Workout and journal flows

### Workout · Strength · `176:1897`

Active strength session. The title sits between the 40 pt minimise and more circles at y=54. Below it, the elapsed time sits at y=106, its caption at y=170 and two metric tiles at y=204 with a 9 pt gutter. The exercise card follows 10 pt below. Its set rows repeat every 48 pt, with a 32 pt index circle, two 84 × 36 fields and a 40 pt completion control. Set 1 is complete (Carbon), set 2 is current (Volt check and bordered fields), and sets 3–4 show muted values and empty outlined checks. The next-exercise row sits 10 pt below the card. The 56 pt Rest timer and Finish buttons share y=714 with a 17 pt gutter.

Use DirectionCircleButton and DirectionMetricTile for the header actions and stats, DirectionCard for the exercise and next exercise, and DirectionSecondaryButton plus DirectionPrimaryButton for the footer. The set grid, compact numeric fields and three-state checks need a workout-specific view. Use DirectionTextStyle.scoreXL for elapsed time.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `176:1908` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `176:1912` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `176:1996` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `176:1998` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-1897.md) · [Design context](frames/176-1897.tsx) · [PNG](frames/176-1897.png) · [Prototype data](frames/176-1897.interactions.md)

### Workout · Rest · `176:2001`

The active strength layout keeps the same header and card stack. Sets 1–2 are complete and set 3 is current. The action pair is replaced by a 361 × 84 Carbon rest panel at y=704, 14 pt below the next exercise. Its 321 × 48 content row is inset 20 pt horizontally and 12 pt from the top. Two 36 pt dark adjustment pills and a Volt skip pill sit beside the 30 pt countdown. A 321 × 4 track begins at (20,70) within the panel with 128 pt of Volt progress.

Reuse the strength scaffold from 176:1897. The rest panel is a workout-specific view that uses DirectionColor, DirectionTextStyle and DirectionRadius.pill for its controls.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 194 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 194 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest bar | 16, 704 · 361 × 84 | Carbon, R28 |
| Rest bar › Row | 20, 12 · 321 × 48 | — |
| Rest bar › Row › Time | 0, -1.5 · 54 × 51 | — |
| Rest bar › Row › Actions | 147, 6 · 174 × 36 | — |
| Rest bar › Row › Actions › Pill −15 | 0, 0 · 50 × 36 | #ffffff24, R18 |
| Rest bar › Row › Actions › Pill +15 | 58, 0 · 50 × 36 | #ffffff24, R18 |
| Rest bar › Row › Actions › Skip | 116, 0 · 58 × 36 | Volt, R18 |
| Rest bar › Track | 20, 70 · 321 × 4 | #ffffff2e, R2 |
| Rest bar › Progress | 20, 70 · 128 × 4 | Volt, R2 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «26:02» | 126, 106 · 142 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «118» | 14, 39 · 29 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 46, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «3,320» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest bar › Row › Time | «Rest» | 0, 0 · 26 × 15 | 12 / 500 / #c9c9cf |
| Rest bar › Row › Time | «1:12» | 0, 15 · 54 × 36 | 30 / 600 / Pure / track -0.9 |
| Rest bar › Row › Actions › Pill −15 | «−15» | 12, 9.5 · 26 × 17 | 14 / 600 / Pure |
| Rest bar › Row › Actions › Pill +15 | «+15» | 12, 9.5 · 26 × 17 | 14 / 600 / Pure |
| Rest bar › Row › Actions › Skip | «Skip» | 14, 9.5 · 30 × 17 | 14 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Rest bar `176:2103` | ON_CLICK | NAVIGATE_TO | Workout · Rest length · Running rest `232:2703` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Rest bar › Row › Actions › Skip `176:2113` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-2001.md) · [Design context](frames/176-2001.tsx) · [PNG](frames/176-2001.png) · [Prototype data](frames/176-2001.interactions.md)

### Workout · Timed activity · `176:2118`

Timed workout with an Outdoor run title and the same elapsed-time header. Distance and pace occupy the first two 178 × 76 tiles. After 10 pt, a 365 × 196 heart-rate card shows the current zone, current rate, five numbered zones and the time in zone 3. Energy and steps follow 10 pt below. The footer keeps the 172 × 56 split actions. Only Finish is linked in the prototype.

Use DirectionCircleButton, DirectionMetricTile, DirectionCard and the secondary and primary buttons. Follow the zone geometry in the heart-rate card for a dedicated chart. DirectionColor.strain supplies the warm accent where the source uses it.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Distance | 14, 204 · 178 × 76 | Pure, R24 |
| Pace | 201, 204 · 178 × 76 | Pure, R24 |
| Heart rate card | 14, 290 · 365 × 196 | Pure, R24 |
| Heart rate card › Pill Zone 3 | 276, 12 · 73 × 24 | Cloud, R12 |
| Heart rate card › Pill Zone 3 › Dot | 10, 9 · 6 × 6 | — |
| Heart rate card › Trend | 160, 44 · 187 × 48 | — |
| Heart rate card › Zone 1 | 18, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 2 | 85, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 3 | 152, 116 · 61 × 10 | Strain, R5 |
| Heart rate card › Zone 4 | 219, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 5 | 286, 116 · 61 × 10 | Cloud, R5 |
| Active energy | 14, 496 · 178 × 76 | Pure, R24 |
| Steps | 201, 496 · 178 × 76 | Pure, R24 |
| Pause button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Outdoor run» | 150, 64 · 94 × 19 | 16 / 600 / Carbon |
| Screen | «32:10» | 129, 106 · 135 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Distance | «Distance» | 38, 11 · 56 × 16 | 13 / 600 / Carbon |
| Distance | «5.02» | 14, 39 · 39 × 22 | 18 / 600 / Carbon |
| Distance | «km» | 56, 46 · 16 × 13 | 11 / 400 / Muted |
| Pace | «Pace» | 38, 11 · 31 × 16 | 13 / 600 / Carbon |
| Pace | «6:24» | 14, 39 · 40 × 22 | 18 / 600 / Carbon |
| Pace | «/km» | 57, 46 · 20 × 13 | 11 / 400 / Muted |
| Heart rate card › Pill Zone 3 | «Zone 3» | 22, 4.5 · 41 × 15 | 12 / 500 / Carbon |
| Heart rate card | «Heart rate» | 18, 14 · 74 × 18 | 15 / 600 / Carbon |
| Heart rate card | «148» | 16, 38 · 77 × 53 | 44 / 600 / Carbon / track -1.32 |
| Heart rate card | «bpm» | 98, 66 · 33 × 18 | 15 / 600 / Carbon |
| Heart rate card | «1» | 46, 132 · 5 × 12 | 10 / 500 / Muted |
| Heart rate card | «2» | 112, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «3» | 179, 132 · 7 × 12 | 10 / 500 / Carbon |
| Heart rate card | «4» | 246, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «5» | 313, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «12 min in zone 3» | 18, 162 · 92 × 15 | 12 / 400 / Muted |
| Active energy | «Active energy» | 38, 11 · 88 × 16 | 13 / 600 / Carbon |
| Active energy | «312» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Active energy | «kcal» | 49, 46 · 21 × 13 | 11 / 400 / Muted |
| Steps | «Steps» | 38, 11 · 37 × 16 | 13 / 600 / Carbon |
| Steps | «4,180» | 14, 39 · 48 × 22 | 18 / 600 / Carbon |
| Pause button | «Pause» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Finish button `176:2197` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-2118.md) · [Design context](frames/176-2118.tsx) · [PNG](frames/176-2118.png) · [Prototype data](frames/176-2118.interactions.md)

### Workout · Finish · `176:2200`

Strength sits under a full-screen dim. The 330 pt finish sheet begins at y=522 with 34 pt top corners. A 76 pt header has the grabber, title and visible close circle. The summary line begins at sheet y=64. The three 361 pt-wide actions start at relative y=100, 164 and 226, with heights 56, 56 and 44. The visible close circle has no separate reaction in this frame.

Use DirectionEffect.sheet and the existing dim treatment. Use DirectionSheetHeader for the title and close visual, then DirectionPrimaryButton, DirectionSecondaryButton and DirectionQuietButton.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Finish sheet | 0, 522 · 393 × 330 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Finish sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Finish sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Finish sheet › Button/Primary | 16, 100 · 361 × 56 | — |
| Finish sheet › Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Finish sheet › Button/Secondary | 16, 164 · 361 × 56 | — |
| Finish sheet › Button/Secondary › Button | 0, 0 · 361 × 56 | Pure, R28, stroke 1 Hairline |
| Finish sheet › Button/Quiet | 16, 226 · 361 × 44 | — |
| Finish sheet › Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Finish sheet › Sheet header | «Finish workout?» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Finish sheet | «55 min · 5 exercises · 14 sets» | 22, 62 · 177 × 16 | 13 / 400 / Muted |
| Finish sheet › Button/Primary › Button | «Finish workout» | 180.5 center, 19 · 361 × — | 16 / 600 / Carbon |
| Finish sheet › Button/Secondary › Button | «Keep going» | 179.5 center, 18 · 361 × — | 16 / 600 / Carbon |
| Finish sheet › Button/Quiet › Button | «Discard workout» | 180.5 center, 13 · 361 × — | 15 / 500 / Muted |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Dim `176:2298` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish sheet › Button/Primary («Finish workout») `176:2314` | ON_CLICK | NAVIGATE_TO | Workout · Summary `176:2324` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish sheet › Button/Secondary («Keep going») `176:2317` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish sheet › Button/Quiet («Discard workout») `176:2320` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-2200.md) · [Design context](frames/176-2200.tsx) · [PNG](frames/176-2200.png) · [Prototype data](frames/176-2200.interactions.md)

### Workout · Summary · `176:2324`

The close/header row is followed by the session name at y=106 and date and time at y=146. The 2×2 metrics use 178 × 76 tiles with a 9 pt gutter and 10 pt vertical spacing. A 365 × 148 personal-records card, 365 × 58 pending-Strain banner and 365 × 52 Apple Health row follow, each 10 pt apart. The Apple Health switch is on. The 361 × 56 Done button sits at y=714.

Use DirectionCircleButton, DirectionMetricTile, DirectionCard, DirectionBannerSurface and DirectionToggleStyle. Use DirectionPrimaryButton for Done. Compose the record rows inside the card with DirectionTextStyle and DirectionColor.hairline.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Duration | 14, 178 · 178 × 76 | Pure, R24 |
| Effort | 201, 178 · 178 × 76 | Pure, R24 |
| Total sets | 14, 264 · 178 × 76 | Pure, R24 |
| Volume | 201, 264 · 178 × 76 | Pure, R24 |
| Personal records | 14, 350 · 365 × 148 | Pure, R24 |
| Personal records › Hairline | 58, 95 · 291 × 1 | Hairline |
| Banner | 14, 508 · 365 × 58 | Pure, R20 |
| Apple Health | 14, 576 · 365 × 52 | Pure, R20 |
| Apple Health › Toggle | 298, 11 · 51 × 31 | — |
| Button/Primary | 16, 714 · 361 × 56 | — |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Workout summary» | 126, 64 · 142 × 19 | 16 / 600 / Carbon |
| Screen | «Strength · Upper Body» | 22, 106 · 289 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Sat, Dec 12 · 18:00 – 18:55» | 22, 144 · 162 × 16 | 13 / 400 / Muted |
| Duration | «Duration» | 38, 11 · 54 × 16 | 13 / 600 / Carbon |
| Duration | «55» | 14, 39 · 23 × 22 | 18 / 600 / Carbon |
| Duration | «min» | 40, 46 · 19 × 13 | 11 / 400 / Muted |
| Effort | «Effort» | 38, 11 · 36 × 16 | 13 / 600 / Carbon |
| Effort | «7» | 14, 39 · 11 × 22 | 18 / 600 / Carbon |
| Effort | «of 10» | 28, 46 · 26 × 13 | 11 / 400 / Muted |
| Total sets | «Total sets» | 38, 11 · 62 × 16 | 13 / 600 / Carbon |
| Total sets | «14» | 14, 39 · 21 × 22 | 18 / 600 / Carbon |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «7,420» | 14, 39 · 49 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 66, 46 · 13 × 13 | 11 / 400 / Muted |
| Personal records | «Personal records» | 18, 14 · 123 × 18 | 15 / 600 / Carbon |
| Personal records | «Bench press» | 58, 61 · 89 × 18 | 15 / 500 / Carbon |
| Personal records | «62.5 kg × 8» | 274, 62 · 75 × 17 | 14 / 400 / Muted |
| Personal records | «Barbell row» | 58, 113 · 81 × 18 | 15 / 500 / Carbon |
| Personal records | «70 kg × 6» | 286, 114 · 63 × 17 | 14 / 400 / Muted |
| Banner | «Strain is being scored» | 60, 11 · 147 × 17 | 14 / 600 / Carbon |
| Banner | «It appears on Today after the next sync.» | 60, 31 · 208 × 13 | 11 / 400 / Muted |
| Apple Health | «Save to Apple Health» | 16, 17 · 150 × 18 | 15 / 500 / Carbon |
| Button/Primary › Button | «Done» | 180.5 center, 19 · 361 × — | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `176:2335` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Effort `176:2351` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Done») `176:2400` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-2324.md) · [Design context](frames/176-2324.tsx) · [PNG](frames/176-2324.png) · [Prototype data](frames/176-2324.interactions.md)

### Today · Workout running · `176:2404`

This is Today with a minimised workout. Morning briefing, Recovery and Strain, Sleep and My Focus retain their order. A full-width Carbon workout pill floats at x=14, y=716, 365 × 52 above the tab bar at y=776, leaving 8 pt. It overlays My Focus and shows the running session and elapsed time.

Reuse the Today DirectionBannerRow, DirectionCard, DirectionScoreRing, DirectionRulerGauge and DirectionTabBar treatments. Compose the resumable workout pill with DirectionColor.carbon, pill radius and the generated Direction icons.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Morning briefing | 14, 164 · 365 × 58 | Pure, R20 |
| Recovery | 14, 232 · 177.5 × 180 | Recovery, R24 |
| Recovery › Chip High | 124, 12 · 39 × 20 | #ffffff42, R99 |
| Recovery › HRV bars | 16, 100 · 146 × 50 | — |
| Strain | 201.5, 232 · 177.5 × 180 | Pure, R24 |
| Strain › Optimal range | 16, 112 · 146 × 52 | R16, stroke #ff633447 |
| Strain › Optimal range › Dot | 48, -4 · 12 × 12 | — |
| Strain › Optimal range › Rectangle | 20, 0 · 34 × 4 | Strain, R2 |
| Sleep | 14, 422 · 365 × 206 | Pure, R24 |
| Sleep › Sleep stages | 62, 94 · 284 × 90 | — |
| My Focus | 14, 638 · 365 × 150 | Pure, R24 |
| My Focus › HRV | 8, 58 · 349 × 48 | Cloud, R16 |
| Workout pill | 14, 716 · 365 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Workout pill › Dot | 18, 22 · 8 × 8 | — |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Morning briefing | «Morning briefing» | 60, 11 · 113 × 17 | 14 / 600 / Carbon |
| Morning briefing | «Recovery is high. Great day for a workout.» | 60, 31 · 218 × 13 | 11 / 400 / Muted |
| Recovery › Chip High | «High» | 8, 4 · 23 × 12 | 10 / 500 / Pure |
| Recovery | «Recovery» | 16, 14 · 64 × 17 | 14 / 600 / Pure |
| Recovery | «82» | 14, 35 · 65 × 63 | 52 / 600 / Pure / track -1.56 |
| Recovery | «%» | 81, 72 · 13 × 18 | 15 / 600 / Pure |
| Recovery | «HRV 68» | 16, 158 · 41 × 13 | 11 / 600 / Pure |
| Recovery | «+9% vs. 7d» | 62, 158 · 57 × 13 | 11 / 400 / #ffffffd9 |
| Strain | «Strain» | 16, 14 · 41 × 17 | 14 / 600 / Carbon |
| Strain | «of target» | 118, 17 · 45 × 13 | 11 / 400 / Muted |
| Strain | «12» | 14, 35 · 56 × 63 | 52 / 600 / #151515 / track -1.56 |
| Strain | «%» | 72, 72 · 13 × 18 | 15 / 600 / Carbon |
| Strain › Optimal range | «64 – 91%» | 43, 11 · 60 × 17 | 14 / 600 / Carbon |
| Strain › Optimal range | «OPTIMAL RANGE» | 38, 31 · 74 × 11 | 9 / 400 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep | «Bed by 22:50» | 272, 16 · 76 × 15 | 12 / 400 / Muted |
| Sleep | «91» | 16, 37 · 49 × 53 | 44 / 600 / #151515 / track -1.32 |
| Sleep | «%» | 70, 66 · 13 × 18 | 15 / 600 / Carbon |
| Sleep | «7h 32m» | 95, 66 · 50 × 17 | 14 / 400 / Muted |
| Sleep | «Awake» | 18, 97 · 28 × 11 | 9 / 400 / Muted |
| Sleep | «REM» | 18, 118 · 20 × 11 | 9 / 400 / Muted |
| Sleep | «Light» | 18, 139 · 22 × 11 | 9 / 400 / Muted |
| Sleep | «Deep» | 18, 160 · 23 × 11 | 9 / 400 / Muted |
| Sleep | «23:38» | 62, 186 · 28 × 12 | 10 / 400 / Muted |
| Sleep | «03:00» | 190, 186 · 28 × 12 | 10 / 400 / Muted |
| Sleep | «07:10» | 321, 186 · 26 × 12 | 10 / 400 / Muted |
| My Focus | «My Focus» | 18, 14 · 70 × 18 | 15 / 600 / Carbon |
| My Focus | «Based on your goals» | 18, 35 · 106 × 13 | 11 / 400 / Muted |
| My Focus › HRV | «68» | 234, 14 · 20 × 18 | 15 / 600 / Carbon |
| My Focus › HRV | «HRV» | 46, 15 · 30 × 17 | 14 / 600 / Carbon |
| My Focus › HRV | «ms» | 258, 18 · 16 × 13 | 11 / 400 / Carbon |
| My Focus › HRV | «+9%» | 280, 18 · 24 × 13 | 11 / 400 / Muted |
| Workout pill | «Strength · Upper Body» | 36, 17 · 150 × 17 | 14 / 600 / Carbon |
| Workout pill | «24:18» | 283, 17 · 38 × 17 | 14 / 600 / Carbon |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Avatar `176:2415` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Morning briefing `176:2420` | ON_CLICK | NAVIGATE_TO | Recovery detail `133:841` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Recovery `176:2428` | ON_CLICK | NAVIGATE_TO | Recovery detail `133:841` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Sleep `176:2465` | ON_CLICK | NAVIGATE_TO | Sleep detail `125:761` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Hit Train `176:2524` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `176:2525` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `176:2526` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `176:2527` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Workout pill `176:2529` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/176-2404.md) · [Design context](frames/176-2404.tsx) · [PNG](frames/176-2404.png) · [Prototype data](frames/176-2404.interactions.md)

### Journal · `178:1985`

Day entry. Close and the centred Journal header share the top row. The 28 pt question starts at x=22, y=106 and its supporting copy at y=146. A 143 × 36 day selector at y=202 precedes the habits card by 12 pt. The 365 × 336 card has six 56 pt rows and 1 pt separators inset 16 pt. The 104 × 32 binary control has a 48 × 26 selected thumb with 3 pt inset. Alcohol and Stress are Yes. Late meal and Screen before bed are No. Caffeine shows a count of 2 and a separate last-caffeine time of 14:30. The Choose habits link follows 14 pt below the card. Save (56 pt) and Skip today (44 pt) are 4 pt apart at y=714 and y=774.

Use DirectionCircleButton, DirectionCard, DirectionSegmentedSwitch for the two-choice rows, DirectionPrimaryButton and DirectionQuietButton. Match the fixed visual segment width and the inset separators. Compose the date and time pills and caffeine stepper with DirectionColor, DirectionTextStyle and DirectionIcon. The date and time pickers are not drawn.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 143 × 36 | Pure, R18, stroke 1 Hairline |
| Habits | 14, 250 · 365 × 336 | Pure, R24 |
| Habits › Yes or no | 245, 12 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 55 · 333 × 1 | Hairline |
| Habits › Less | 245, 68 · 32 × 32 | Cloud, R16 |
| Habits › More | 317, 68 · 32 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 111 · 333 × 1 | Hairline |
| Habits › Time | 277, 124 · 72 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 167 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 180 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 223 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 236 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 279 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 292 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Choose habits | 22, 600 · 119 × 17 | — |
| Button/Primary | 16, 714 · 361 × 56 | — |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was yesterday?» | 22, 106 · 270 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Fri, Dec 11» | 37, 9.5 · 69 × 17 | 14 / 600 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Alcohol» | 16, 19 · 54 × 18 | 15 / 500 / Carbon |
| Habits | «Caffeine» | 16, 75 · 61 × 18 | 15 / 500 / Carbon |
| Habits | «2» | 292, 75 · 10 × 18 | 15 / 600 / Carbon |
| Habits › Time | «14:30» | 17, 8 · 39 × 17 | 14 / 600 / Carbon |
| Habits | «Last caffeine» | 16, 131 · 93 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Late meal» | 16, 187 · 70 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Stress» | 16, 243 · 46 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Screen before bed» | 16, 299 · 133 × 18 | 15 / 500 / Carbon |
| Choose habits | «Choose habits» | 22, 0 · 97 × 17 | 14 / 500 / Carbon |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × — | 16 / 600 / Carbon |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × — | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `178:1996` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Choose habits `178:2050` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Save») `178:2057` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `178:2060` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/178-1985.md) · [Design context](frames/178-1985.tsx) · [PNG](frames/178-1985.png) · [Prototype data](frames/178-1985.interactions.md)

### Journal · Habits and effects · `178:2064`

Journal overview. Below the back/header row is the 365 × 112 week card at y=104, with five filled check marks and two hollow circles (Mon and Fri). The 365 × 58 unanswered prompt follows 10 pt later. A section label sits above the 365 × 320 effect card at y=328. The card has five 64 pt rows with insets of 16 pt and 1 pt rules. Alcohol, Stress and Late meal show negative Recovery deltas. Caffeine shows no clear effect and Screen before bed shows a lock with a minimum-data message. The methodology wraps below the card.

Use DirectionCircleButton, DirectionCard, DirectionBannerRow and DirectionStateDot. Compose the weekday check strip with DirectionWeekDay as a typography reference. The existing weekday component draws a date number and dot, while this screen shows a day abbreviation with a yes/no completion mark.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Back | 16, 54 · 40 × 40 | Glass circle, R20 |
| Week | 14, 104 · 365 × 112 | Pure, R24 |
| Week › Day sat | 18, 66 · 28 × 28 | Carbon, R14 |
| Week › Day sun | 68, 66 · 28 × 28 | Carbon, R14 |
| Week › Day mon | 118, 66 · 28 × 28 | Pure, R14, stroke 1.5 Hairline |
| Week › Day tue | 169, 66 · 28 × 28 | Carbon, R14 |
| Week › Day wed | 219, 66 · 28 × 28 | Carbon, R14 |
| Week › Day thu | 269, 66 · 28 × 28 | Carbon, R14 |
| Week › Day fri | 319, 66 · 28 × 28 | Pure, R14, stroke 1.5 Hairline |
| Journal prompt | 14, 226 · 365 × 58 | Pure, R20 |
| Effects | 14, 328 · 365 × 320 | Pure, R24 |
| Effects › State dot | 304, 18 · 6 × 6 | — |
| Effects › Hairline | 16, 63 · 333 × 1 | Hairline |
| Effects › State dot | 313, 82 · 6 × 6 | — |
| Effects › Hairline | 16, 127 · 333 × 1 | Hairline |
| Effects › State dot | 313, 146 · 6 × 6 | — |
| Effects › Hairline | 16, 191 · 333 × 1 | Hairline |
| Effects › Hairline | 16, 255 · 333 × 1 | Hairline |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Week | «Last 7 days» | 18, 14 · 82 × 18 | 15 / 600 / Carbon |
| Week | «5 of 7 answered» | 255, 16 · 92 × 15 | 12 / 400 / Muted |
| Week | «Sat» | 23, 46 · 18 × 13 | 11 / 500 / Muted |
| Week | «Sun» | 72, 46 · 21 × 13 | 11 / 500 / Muted |
| Week | «Mon» | 120, 46 · 24 × 13 | 11 / 500 / Muted |
| Week | «Tue» | 172, 46 · 20 × 13 | 11 / 500 / Muted |
| Week | «Wed» | 221, 46 · 24 × 13 | 11 / 500 / Muted |
| Week | «Thu» | 273, 46 · 21 × 13 | 11 / 500 / Muted |
| Week | «Fri» | 326, 46 · 14 × 13 | 11 / 500 / Muted |
| Journal prompt | «How was yesterday?» | 60, 11 · 140 × 17 | 14 / 600 / Carbon |
| Journal prompt | «Not answered yet» | 60, 31 · 92 × 13 | 11 / 400 / Muted |
| Screen | «What changes your mornings» | 26, 304 · 180 × 16 | 13 / 400 / Muted |
| Effects | «−14» | 316, 10 · 33 × 22 | 18 / 600 / Carbon |
| Effects | «Alcohol» | 16, 12 · 54 × 18 | 15 / 500 / Carbon |
| Effects | «12 days with, 31 without» | 16, 34 · 137 × 15 | 12 / 400 / Muted |
| Effects | «Recovery» | 300, 35 · 49 × 13 | 11 / 400 / Muted |
| Effects | «−9» | 325, 74 · 24 × 22 | 18 / 600 / Carbon |
| Effects | «Stress» | 16, 76 · 46 × 18 | 15 / 500 / Carbon |
| Effects | «9 days with, 34 without» | 16, 98 · 134 × 15 | 12 / 400 / Muted |
| Effects | «Recovery» | 300, 99 · 49 × 13 | 11 / 400 / Muted |
| Effects | «−6» | 325, 138 · 24 × 22 | 18 / 600 / Carbon |
| Effects | «Late meal» | 16, 140 · 70 × 18 | 15 / 500 / Carbon |
| Effects | «14 days with, 29 without» | 16, 162 · 139 × 15 | 12 / 400 / Muted |
| Effects | «Recovery» | 300, 163 · 49 × 13 | 11 / 400 / Muted |
| Effects | «Caffeine» | 16, 204 · 61 × 18 | 15 / 500 / Carbon |
| Effects | «No clear effect» | 264, 217 · 85 × 15 | 12 / 500 / Muted |
| Effects | «38 days with, 5 without» | 16, 226 · 133 × 15 | 12 / 400 / Muted |
| Effects | «Screen before bed» | 16, 268 · 133 × 18 | 15 / 500 / Carbon |
| Effects | «Needs 3 more days with it» | 16, 290 · 149 × 15 | 12 / 400 / Muted |
| Screen | «From the last 90 days: mornings after a day with the habit against mornings without.» | 22, 660 · 349 × 30 | 12 / 400 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `178:2075` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Journal prompt `178:2113` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/178-2064.md) · [Design context](frames/178-2064.tsx) · [PNG](frames/178-2064.png) · [Prototype data](frames/178-2064.interactions.md)

### Today · Journal prompt · `178:2156`

Today adds a Journal prompt at x=14, y=232 directly after the Morning briefing, separated by 10 pt. The 365 × 58 banner has a Volt-tinted edit tile and disclosure chevron. The first metric row begins at y=300. Sleep and My Focus follow 10 pt apart, and the Today tab bar remains at y=776.

Use DirectionBannerRow for the inserted prompt and retain the Today DirectionCard, DirectionScoreRing, DirectionRulerGauge and DirectionTabBar components.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Morning briefing | 14, 164 · 365 × 58 | Pure, R20 |
| Journal prompt | 14, 232 · 365 × 58 | Pure, R20 |
| Recovery | 14, 300 · 177.5 × 180 | Recovery, R24 |
| Recovery › Chip High | 124, 12 · 39 × 20 | #ffffff42, R99 |
| Recovery › HRV bars | 16, 100 · 146 × 50 | — |
| Strain | 201.5, 300 · 177.5 × 180 | Pure, R24 |
| Strain › Optimal range | 16, 112 · 146 × 52 | R16, stroke #ff633447 |
| Strain › Optimal range › Dot | 48, -4 · 12 × 12 | — |
| Strain › Optimal range › Rectangle | 20, 0 · 34 × 4 | Strain, R2 |
| Sleep | 14, 490 · 365 × 206 | Pure, R24 |
| Sleep › Sleep stages | 62, 94 · 284 × 90 | — |
| My Focus | 14, 706 · 365 × 150 | Pure, R24 |
| My Focus › HRV | 8, 58 · 349 × 48 | Cloud, R16 |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Morning briefing | «Morning briefing» | 60, 11 · 113 × 17 | 14 / 600 / Carbon |
| Morning briefing | «Recovery is high. Great day for a workout.» | 60, 31 · 218 × 13 | 11 / 400 / Muted |
| Journal prompt | «How was yesterday?» | 60, 11 · 140 × 17 | 14 / 600 / Carbon |
| Journal prompt | «Journal · takes a few seconds» | 60, 31 · 154 × 13 | 11 / 400 / Muted |
| Recovery › Chip High | «High» | 8, 4 · 23 × 12 | 10 / 500 / Pure |
| Recovery | «Recovery» | 16, 14 · 64 × 17 | 14 / 600 / Pure |
| Recovery | «82» | 14, 35 · 65 × 63 | 52 / 600 / Pure / track -1.56 |
| Recovery | «%» | 81, 72 · 13 × 18 | 15 / 600 / Pure |
| Recovery | «HRV 68» | 16, 158 · 41 × 13 | 11 / 600 / Pure |
| Recovery | «+9% vs. 7d» | 62, 158 · 57 × 13 | 11 / 400 / #ffffffd9 |
| Strain | «Strain» | 16, 14 · 41 × 17 | 14 / 600 / Carbon |
| Strain | «of target» | 118, 17 · 45 × 13 | 11 / 400 / Muted |
| Strain | «12» | 14, 35 · 56 × 63 | 52 / 600 / #151515 / track -1.56 |
| Strain | «%» | 72, 72 · 13 × 18 | 15 / 600 / Carbon |
| Strain › Optimal range | «64 – 91%» | 43, 11 · 60 × 17 | 14 / 600 / Carbon |
| Strain › Optimal range | «OPTIMAL RANGE» | 38, 31 · 74 × 11 | 9 / 400 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep | «Bed by 22:50» | 272, 16 · 76 × 15 | 12 / 400 / Muted |
| Sleep | «91» | 16, 37 · 49 × 53 | 44 / 600 / #151515 / track -1.32 |
| Sleep | «%» | 70, 66 · 13 × 18 | 15 / 600 / Carbon |
| Sleep | «7h 32m» | 95, 66 · 50 × 17 | 14 / 400 / Muted |
| Sleep | «Awake» | 18, 97 · 28 × 11 | 9 / 400 / Muted |
| Sleep | «REM» | 18, 118 · 20 × 11 | 9 / 400 / Muted |
| Sleep | «Light» | 18, 139 · 22 × 11 | 9 / 400 / Muted |
| Sleep | «Deep» | 18, 160 · 23 × 11 | 9 / 400 / Muted |
| Sleep | «23:38» | 62, 186 · 28 × 12 | 10 / 400 / Muted |
| Sleep | «03:00» | 190, 186 · 28 × 12 | 10 / 400 / Muted |
| Sleep | «07:10» | 321, 186 · 26 × 12 | 10 / 400 / Muted |
| My Focus | «My Focus» | 18, 14 · 70 × 18 | 15 / 600 / Carbon |
| My Focus | «Based on your goals» | 18, 35 · 106 × 13 | 11 / 400 / Muted |
| My Focus › HRV | «68» | 234, 14 · 20 × 18 | 15 / 600 / Carbon |
| My Focus › HRV | «HRV» | 46, 15 · 30 × 17 | 14 / 600 / Carbon |
| My Focus › HRV | «ms» | 258, 18 · 16 × 13 | 11 / 400 / Carbon |
| My Focus › HRV | «+9%» | 280, 18 · 24 × 13 | 11 / 400 / Muted |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Avatar `178:2167` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Morning briefing `178:2172` | ON_CLICK | NAVIGATE_TO | Recovery detail `133:841` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Recovery `178:2180` | ON_CLICK | NAVIGATE_TO | Recovery detail `133:841` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Sleep `178:2217` | ON_CLICK | NAVIGATE_TO | Sleep detail `125:761` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Journal prompt `178:2299` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Today `178:2275` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Train `178:2276` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `178:2277` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `178:2278` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `178:2279` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Notes](frames/178-2156.md) · [Design context](frames/178-2156.tsx) · [PNG](frames/178-2156.png) · [Prototype data](frames/178-2156.interactions.md)

## Additional workout and journal states

### Workout · Start · `226:2127`

Start workout overlays Select activity. A full-width sheet begins at y=506 with a header and three stacked choices for today’s plan, the last session and an empty session. The source also exposes inherited taps on the dimmed activity picker.

Use DirectionEffect.sheet, DirectionSheetHeader and the two-line DirectionSelectRow for the three options. Keep the picker’s DirectionFilterChip and search styling behind it.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Chip Running | 16, 104 · 83 × 36 | Pure, R18, stroke 1 Hairline |
| Chip Walking | 107, 104 · 81 × 36 | Pure, R18, stroke 1 Hairline |
| Chip Cycling | 196, 104 · 78 × 36 | Pure, R18, stroke 1 Hairline |
| Chip Strength | 282, 104 · 87 × 36 | Pure, R18, stroke 1 Hairline |
| Chip Swimming | 377, 104 · 98 × 36 | Pure, R18, stroke 1 Hairline |
| Most frequent | 14, 182 · 365 × 156 | Pure, R24 |
| Most frequent › Hairline | 58, 51 · 291 × 1 | Hairline |
| Most frequent › Hairline | 58, 103 · 291 × 1 | Hairline |
| Running | 14, 382 · 365 × 156 | Pure, R24 |
| Running › Hairline | 58, 51 · 291 × 1 | Hairline |
| Running › Hairline | 58, 103 · 291 × 1 | Hairline |
| Start sheet | 0, 506 · 393 × 346 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Start sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Start sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Start sheet › Content | 16, 84 · 361 × 228 | — |
| Start sheet › Content › Select row | 0, 0 · 361 × 68 | — |
| Start sheet › Content › Select row › Row | 0, 0 · 361 × 68 | Pure, R20, stroke 1 Hairline |
| Start sheet › Content › Select row | 0, 80 · 361 × 68 | — |
| Start sheet › Content › Select row › Row | 0, 0 · 361 × 68 | Pure, R20, stroke 1 Hairline |
| Start sheet › Content › Select row | 0, 160 · 361 × 68 | — |
| Start sheet › Content › Select row › Row | 0, 0 · 361 × 68 | Pure, R20, stroke 1 Hairline |
| Cycling | 14, 582 · 365 × 104 | Pure, R24 |
| Cycling › Hairline | 58, 51 · 291 × 1 | Hairline |
| Walking | 14, 730 · 365 × 104 | Pure, R24 |
| Walking › Hairline | 58, 51 · 291 × 1 | Hairline |
| Search | 16, 772 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Select activity» | 141, 64 · 111 × 19 | 16 / 600 / Carbon |
| Chip Running | «Running» | 14, 10 · 55 × 17 | 14 / 500 / Carbon |
| Chip Walking | «Walking» | 14, 10 · 53 × 17 | 14 / 500 / Carbon |
| Chip Cycling | «Cycling» | 14, 10 · 50 × 17 | 14 / 500 / Carbon |
| Chip Strength | «Strength» | 14, 10 · 59 × 17 | 14 / 500 / Carbon |
| Chip Swimming | «Swimming» | 14, 10 · 70 × 17 | 14 / 500 / Carbon |
| Screen | «Most frequent» | 22, 158 · 88 × 16 | 13 / 500 / Muted |
| Most frequent | «Strength training» | 58, 17 · 121 × 18 | 15 / 500 / Carbon |
| Most frequent | «Outdoor run» | 58, 69 · 87 × 18 | 15 / 500 / Carbon |
| Most frequent | «Outdoor walk» | 58, 121 · 97 × 18 | 15 / 500 / Carbon |
| Screen | «Running» | 22, 358 · 51 × 16 | 13 / 500 / Muted |
| Running | «Indoor run» | 58, 17 · 74 × 18 | 15 / 500 / Carbon |
| Running | «Trail run» | 58, 69 · 59 × 18 | 15 / 500 / Carbon |
| Running | «Track run» | 58, 121 · 68 × 18 | 15 / 500 / Carbon |
| Start sheet › Sheet header | «Start workout» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Start sheet › Content › Select row › Row | «From today's plan» | 17, 13 · — × — | 16 / 600 / Carbon |
| Start sheet › Content › Select row › Row | «Upper Body · 5 exercises · about 55 min» | 17, 37 · — × — | 13 / 400 / Muted |
| Start sheet › Content › Select row › Row | «Repeat last session» | 17, 13 · — × — | 16 / 600 / Carbon |
| Start sheet › Content › Select row › Row | «Strength · Upper Body · Thursday» | 17, 37 · — × — | 13 / 400 / Muted |
| Start sheet › Content › Select row › Row | «Empty session» | 17, 13 · — × — | 16 / 600 / Carbon |
| Start sheet › Content › Select row › Row | «Add exercises as you go» | 17, 37 · — × — | 13 / 400 / Muted |
| Screen | «Cycling» | 22, 558 · 47 × 16 | 13 / 500 / Muted |
| Cycling | «Outdoor ride» | 58, 17 · 91 × 18 | 15 / 500 / Carbon |
| Cycling | «Indoor ride» | 58, 69 · 78 × 18 | 15 / 500 / Carbon |
| Screen | «Walking» | 22, 706 · 49 × 16 | 13 / 500 / Muted |
| Walking | «Indoor walk» | 58, 17 · 84 × 18 | 15 / 500 / Carbon |
| Walking | «Hike» | 58, 69 · 32 × 18 | 15 / 500 / Carbon |
| Search | «Search activities» | 48, 17 · 117 × 18 | 15 / 400 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `226:2137` | ON_CLICK | NAVIGATE_TO | Today `116:494` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |
| Most frequent `226:2150` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Hit Strength training `226:2259` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Outdoor run `226:2260` | ON_CLICK | NAVIGATE_TO | Workout · Timed activity `176:2118` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `226:2266` | ON_CLICK | NAVIGATE_TO | Select activity `133:1278` | DISSOLVE | — | 200 ms | EASE_OUT |
| Start sheet › Sheet header `226:2269` | ON_CLICK | NAVIGATE_TO | Select activity `133:1278` | DISSOLVE | — | 200 ms | EASE_OUT |
| Start sheet › Content › Select row («From today's plan») `226:2277` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Start sheet › Content › Select row («Repeat last session») `226:2284` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Start sheet › Content › Select row («Empty session») `226:2291` | ON_CLICK | NAVIGATE_TO | Workout · Empty `226:2298` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |

[Notes](frames/226-2127.md) · [Design context](frames/226-2127.tsx) · [PNG](frames/226-2127.png) · [Prototype data](frames/226-2127.interactions.md)

### Workout · Empty · `226:2298`

Empty active session. The elapsed time is 00:00 and volume is 0 kg. The first-exercise state occupies the 365 × 230 card at y=290 and carries its own Add exercise action. The Rest timer and Finish footer remains. Finish opens the empty-specific confirmation.

Reuse the strength scaffold. Compose the first-exercise card with DirectionCard, DirectionEmptyState and DirectionPrimaryButton.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| First exercise | 14, 290 · 365 × 230 | — |
| First exercise › Card | 0, 0 · 365 × 230 | Pure, R24 |
| First exercise › Card › Button/Primary | 20, 154 · 325 × 56 | Volt, R28 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «00:00» | 123, 106 · 148 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «0» | 14, 39 · 13 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| First exercise › Card | «Add your first exercise» | 20, 76 · 325 × 22 | 18 / 600 / Carbon |
| First exercise › Card | «Pick one from your recent exercises or search the library.» | 20, 110 · 325 × 32 | 13 / 400 / Muted |
| First exercise › Card › Button/Primary | «Add exercise» | 125, 18.5 · 101 × 19 | 16 / 600 / Carbon |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `226:2308` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `226:2312` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `226:2390` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `226:2392` | ON_CLICK | NAVIGATE_TO | Workout · Empty · Finish `226:2415` | DISSOLVE | — | 200 ms | EASE_OUT |
| First exercise › Card › Button/Primary («Add exercise») `226:2410` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise `231:2196` | MOVE_IN | TOP | 300 ms | EASE_OUT |

[Notes](frames/226-2298.md) · [Design context](frames/226-2298.tsx) · [PNG](frames/226-2298.png) · [Prototype data](frames/226-2298.interactions.md)

### Workout · Empty · Finish · `226:2415`

Empty-session finish confirmation. The sheet starts at y=593, 71 pt lower than the populated finish sheet. It offers discard and keep-going actions and gives the reason the session cannot be saved.

Use DirectionEffect.sheet and DirectionSheetHeader. Compose the destructive button with DirectionActionButton and a Strain-tinted background. Use DirectionQuietButton for Keep going.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Finish sheet | 0, 593 · 393 × 259 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Finish sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Finish sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Finish sheet › Content | 16, 84 · 361 × 141 | — |
| Finish sheet › Content › Button/Danger | 0, 29 · 361 × 56 | #ff633424, R28 |
| Finish sheet › Content › Button/Quiet | 0, 97 · 361 × 44 | R22 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «00:00» | 123, 106 · 148 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «0» | 14, 39 · 13 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Finish sheet › Sheet header | «Nothing logged yet» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Finish sheet › Content | «There is nothing to save from this workout.» | 0, 0 · 361 × 17 | 14 / 400 / Muted |
| Finish sheet › Content › Button/Danger | «Discard workout» | 117, 18.5 · 127 × 19 | 16 / 600 / Carbon |
| Finish sheet › Content › Button/Quiet | «Keep going» | 140, 13 · 81 × 18 | 15 / 500 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `226:2425` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| Rest button `226:2507` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `226:2509` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `226:2519` | ON_CLICK | NAVIGATE_TO | Workout · Empty `226:2298` | DISSOLVE | — | 200 ms | EASE_OUT |
| Finish sheet › Sheet header `226:2522` | ON_CLICK | NAVIGATE_TO | Workout · Empty `226:2298` | DISSOLVE | — | 200 ms | EASE_OUT |
| Finish sheet › Content › Button/Danger («Discard workout») `226:2531` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 200 ms | EASE_OUT |
| Finish sheet › Content › Button/Quiet («Keep going») `226:2533` | ON_CLICK | NAVIGATE_TO | Workout · Empty `226:2298` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/226-2415.md) · [Design context](frames/226-2415.tsx) · [PNG](frames/226-2415.png) · [Prototype data](frames/226-2415.interactions.md)

### Workout · More · `226:2535`

More sheet starts at y=227 over the active session. It separates workout-wide actions from Bench press actions. The workout group contains Add exercise, Reorder and Discard workout. Bench press actions are Replace, Notes, rest duration (2:00) and Remove exercise.

Use DirectionEffect.sheet and DirectionSheetHeader. Compose the action groups with DirectionCard and DirectionSettingsRow, including value/disclosure where indicated. Use the source tint for destructive actions.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| More sheet | 0, 227 · 393 × 625 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| More sheet › Sheet header | 0, 0 · 393 × 76 | — |
| More sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| More sheet › Content | 16, 84 · 361 × 507 | — |
| More sheet › Content › Workout | 0, 28 · 361 × 188 | Pure, R24 |
| More sheet › Content › Workout › List row | 0, 0 · 361 × 62 | — |
| More sheet › Content › Workout › List row › Text | 60, 22 · 255 × 18 | — |
| More sheet › Content › Workout › Hairline | 0, 62 · 361 × 1 | Hairline |
| More sheet › Content › Workout › List row | 0, 63 · 361 × 62 | — |
| More sheet › Content › Workout › List row › Text | 60, 22 · 255 × 18 | — |
| More sheet › Content › Workout › Hairline | 0, 125 · 361 × 1 | Hairline |
| More sheet › Content › Workout › List row | 0, 126 · 361 × 62 | — |
| More sheet › Content › Workout › List row › Text | 60, 22 · 285 × 18 | — |
| More sheet › Content › Current exercise | 0, 256 · 361 × 251 | Pure, R24 |
| More sheet › Content › Current exercise › List row | 0, 0 · 361 × 62 | — |
| More sheet › Content › Current exercise › List row › Text | 60, 22 · 255 × 18 | — |
| More sheet › Content › Current exercise › Hairline | 0, 62 · 361 × 1 | Hairline |
| More sheet › Content › Current exercise › List row | 0, 63 · 361 × 62 | — |
| More sheet › Content › Current exercise › List row › Text | 60, 22 · 255 × 18 | — |
| More sheet › Content › Current exercise › Hairline | 0, 125 · 361 × 1 | Hairline |
| More sheet › Content › Current exercise › List row | 0, 126 · 361 × 62 | — |
| More sheet › Content › Current exercise › List row › Text | 60, 22 · 213 × 18 | — |
| More sheet › Content › Current exercise › Hairline | 0, 188 · 361 × 1 | Hairline |
| More sheet › Content › Current exercise › List row | 0, 189 · 361 × 62 | — |
| More sheet › Content › Current exercise › List row › Text | 60, 22 · 285 × 18 | — |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| More sheet › Sheet header | «More» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| More sheet › Content | «Workout» | 0, 0 · 361 × 16 | 13 / 500 / Muted |
| More sheet › Content › Workout › List row › Text | «Add exercise» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| More sheet › Content › Workout › List row › Text | «Reorder» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| More sheet › Content › Workout › List row › Text | «Discard workout» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| More sheet › Content | «Bench press» | 0, 228 · 361 × 16 | 13 / 500 / Muted |
| More sheet › Content › Current exercise › List row › Text | «Replace» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| More sheet › Content › Current exercise › List row › Text | «Notes» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| More sheet › Content › Current exercise › List row › Text | «Rest for this exercise» | 0, 0 · 213 × 18 | 15 / 500 / Carbon |
| More sheet › Content › Current exercise › List row | «2:00» | 285, 22.5 · 30 × 17 | 14 / 400 / Muted |
| More sheet › Content › Current exercise › List row › Text | «Remove exercise» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `226:2545` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| Rest button `226:2627` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `226:2629` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `226:2639` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| More sheet › Sheet header `226:2642` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| More sheet › Content › Workout › List row («Add exercise») `226:2652` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise `231:2196` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| More sheet › Content › Workout › List row («Reorder») `226:2663` | ON_CLICK | NAVIGATE_TO | Workout · Reorder `232:2285` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| More sheet › Content › Workout › List row («Discard workout») `226:2674` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 200 ms | EASE_OUT |
| More sheet › Content › Current exercise › List row («Replace») `226:2683` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise · Replace `231:2397` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| More sheet › Content › Current exercise › List row («Notes») `226:2694` | ON_CLICK | NAVIGATE_TO | Workout · Notes `232:2457` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| More sheet › Content › Current exercise › List row («Rest for this exercise») `226:2706` | ON_CLICK | NAVIGATE_TO | Workout · Rest length `232:2580` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| More sheet › Content › Current exercise › List row («Remove exercise») `226:2719` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/226-2535.md) · [Design context](frames/226-2535.tsx) · [PNG](frames/226-2535.png) · [Prototype data](frames/226-2535.interactions.md)

### Workout · Keypad · `226:2726`

Set weight editing. The second row weight field is focused. A 393 × 328 keypad begins at y=524 and the normal footer is replaced by the keypad. The accessory row shows −2.5, +2.5 and Next above the three-column digit grid, comma and backspace.

Use the strength scaffold above the keyboard and DirectionColor, DirectionTextStyle and DirectionIcon for the dedicated keypad and editing controls.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field · active | 84, 146 · 84 × 36 | #d1fa384d, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Keypad | 0, 524 · 393 × 328 | Pure, TL R28, TR R28 |
| Keypad › Step −2.5 | 16, 12 · 76 × 40 | Cloud, R20 |
| Keypad › Step +2.5 | 100, 12 · 76 × 40 | Cloud, R20 |
| Keypad › Button/Primary | 273, 12 · 104 × 40 | Volt, R20 |
| Keypad › Key 1 | 16, 64 · 115 × 50 | Cloud, R14 |
| Keypad › Key 2 | 139, 64 · 115 × 50 | Cloud, R14 |
| Keypad › Key 3 | 262, 64 · 115 × 50 | Cloud, R14 |
| Keypad › Key 4 | 16, 122 · 115 × 50 | Cloud, R14 |
| Keypad › Key 5 | 139, 122 · 115 × 50 | Cloud, R14 |
| Keypad › Key 6 | 262, 122 · 115 × 50 | Cloud, R14 |
| Keypad › Key 7 | 16, 180 · 115 × 50 | Cloud, R14 |
| Keypad › Key 8 | 139, 180 · 115 × 50 | Cloud, R14 |
| Keypad › Key 9 | 262, 180 · 115 × 50 | Cloud, R14 |
| Keypad › Key , | 16, 238 · 115 × 50 | Cloud, R14 |
| Keypad › Key 0 | 139, 238 · 115 × 50 | Cloud, R14 |
| Keypad › Key del | 262, 238 · 115 × 50 | Cloud, R14 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field · active | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Keypad › Step −2.5 | «−2.5» | 22, 11 · 33 × 18 | 15 / 600 / Carbon |
| Keypad › Step +2.5 | «+2.5» | 22, 11 · 33 × 18 | 15 / 600 / Carbon |
| Keypad › Button/Primary | «Next» | 33.5, 10.5 · 37 × 19 | 16 / 600 / Carbon |
| Keypad › Key 1 | «1» | 52, 11 · 12 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 2 | «2» | 50, 11 · 15 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 3 | «3» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 4 | «4» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 5 | «5» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 6 | «6» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 7 | «7» | 50, 11 · 15 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 8 | «8» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 9 | «9» | 50, 11 · 16 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key , | «,» | 54, 11 · 8 × 29 | 24 / 600 / Carbon / track -0.36 |
| Keypad › Key 0 | «0» | 49, 11 · 17 × 29 | 24 / 600 / Carbon / track -0.36 |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `226:2736` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/226-2726.md) · [Design context](frames/226-2726.tsx) · [PNG](frames/226-2726.png) · [Prototype data](frames/226-2726.interactions.md)

### Workout · All sets done · `226:2863`

The active exercise is the fifth of five and all four displayed checks are complete. A 365 × 60 completion strip at y=630 shows the totals and Add exercise. One full-width Finish workout button replaces the split footer.

Use DirectionCard, a compact secondary action for Add exercise and DirectionPrimaryButton for the 361 × 56 footer.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| All sets done | 14, 630 · 365 × 60 | — |
| All sets done › Card | 0, 0 · 365 × 60 | Pure, R24 |
| All sets done › Card › Row | 0, 0 · 365 × 60 | — |
| All sets done › Card › Row › Button/Secondary | 219, 12 · 132 × 36 | Pure, R18, stroke 1 Hairline |
| All sets done › Card › Row › Text | 62, 12.5 · 145 × 35 | — |
| Button/Primary | 16, 714 · 361 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 5 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| All sets done › Card › Row › Button/Secondary | «Add exercise» | 25, 10 · 82 × 16 | 13 / 600 / Carbon |
| All sets done › Card › Row › Text | «All sets done» | 0, 0 · 145 × 18 | 15 / 600 / Carbon |
| All sets done › Card › Row › Text | «5 exercises · 14 sets» | 0, 20 · 145 × 15 | 12 / 400 / Muted |
| Button/Primary | «Finish workout» | 123.5, 18.5 · 114 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `226:2873` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| All sets done › Card › Row › Button/Secondary («Add exercise») `226:3001` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise `231:2196` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Button/Primary («Finish workout») `226:3003` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/226-2863.md) · [Design context](frames/226-2863.tsx) · [PNG](frames/226-2863.png) · [Prototype data](frames/226-2863.interactions.md)

### Workout · Add exercise · `231:2196`

Exercise picker with a search field, three recent items, two all-exercise items, a custom-exercise row and a full-width Add action. Two items are selected, matching the Add 2 exercises label. The sheet starts at y=172.

Use DirectionEffect.sheet, DirectionSheetHeader, DirectionLabeledField as the field style reference, and DirectionPrimaryButton. Use DirectionSelectRow as the selection reference and DirectionCard for the grouped exercise rows.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Add exercise sheet | 0, 172 · 393 × 680 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add exercise sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add exercise sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add exercise sheet › Content | 16, 84 · 361 × 562 | — |
| Add exercise sheet › Content › Search | 0, 0 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Add exercise sheet › Content › Recent | 0, 92 · 361 × 173 | Pure, R24 |
| Add exercise sheet › Content › Recent › Exercise row | 0, 0 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark added | 317, 14.5 · 28 × 28 | Carbon, R14 |
| Add exercise sheet › Content › Recent › Hairline | 0, 57 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Recent › Exercise row | 0, 58 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark added | 317, 14.5 · 28 × 28 | Carbon, R14 |
| Add exercise sheet › Content › Recent › Hairline | 0, 115 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Recent › Exercise row | 0, 116 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › All exercises | 0, 305 · 361 × 115 | Pure, R24 |
| Add exercise sheet › Content › All exercises › Exercise row | 0, 0 · 361 × 57 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › All exercises › Hairline | 0, 57 · 361 × 1 | Hairline |
| Add exercise sheet › Content › All exercises › Exercise row | 0, 58 · 361 × 57 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › Custom | 0, 432 · 361 × 62 | Pure, R24 |
| Add exercise sheet › Content › Custom › List row | 0, 0 · 361 × 62 | — |
| Add exercise sheet › Content › Custom › List row › Text | 60, 22 · 255 × 18 | — |
| Add exercise sheet › Content › Button/Primary | 0, 506 · 361 × 56 | Volt, R28 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Add exercise sheet › Sheet header | «Add exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Add exercise sheet › Content › Search | «Search exercises» | 48, 17 · 121 × 18 | 15 / 400 / Muted |
| Add exercise sheet › Content | «Recent» | 0, 64 · 361 × 16 | 13 / 500 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Bench press» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Chest» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Overhead press» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Shoulders» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Barbell row» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Upper back» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content | «All exercises» | 0, 277 · 361 × 16 | 13 / 500 / Muted |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Back squat» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Legs» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Biceps curl» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Arms» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Custom › List row › Text | «Custom exercise» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Button/Primary | «Add 2 exercises» | 118.5, 18.5 · 124 × 19 | 16 / 600 / Carbon |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `231:2206` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:2210` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:2288` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:2290` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:2300` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Sheet header `231:2303` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Content › Custom › List row («Custom exercise») `231:2385` | ON_CLICK | NAVIGATE_TO | Workout · Custom exercise `231:3082` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Add exercise sheet › Content › Button/Primary («Add 2 exercises») `231:2395` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/231-2196.md) · [Design context](frames/231-2196.tsx) · [PNG](frames/231-2196.png) · [Prototype data](frames/231-2196.interactions.md)

### Workout · Add exercise · Replace · `231:2397`

Replacement picker for Bench press with three similar items and two other exercises. The 612 pt sheet starts at y=240. A row tap returns immediately to strength. A separate Also change the plan switch appears below the list.

Use DirectionSheetHeader, DirectionCard and DirectionToggleStyle. Use the search treatment from Add exercise and the DirectionSettingsRow disclosure style for the list rows.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Replace sheet | 0, 240 · 393 × 612 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Replace sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Replace sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Replace sheet › Content | 16, 84 · 361 × 494 | — |
| Replace sheet › Content › Search | 0, 0 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Replace sheet › Content › Similar | 0, 92 · 361 × 173 | Pure, R24 |
| Replace sheet › Content › Similar › Exercise row | 0, 0 · 361 × 57 | — |
| Replace sheet › Content › Similar › Exercise row › Text | 60, 11 · 285 × 35 | — |
| Replace sheet › Content › Similar › Hairline | 0, 57 · 361 × 1 | Hairline |
| Replace sheet › Content › Similar › Exercise row | 0, 58 · 361 × 57 | — |
| Replace sheet › Content › Similar › Exercise row › Text | 60, 11 · 285 × 35 | — |
| Replace sheet › Content › Similar › Hairline | 0, 115 · 361 × 1 | Hairline |
| Replace sheet › Content › Similar › Exercise row | 0, 116 · 361 × 57 | — |
| Replace sheet › Content › Similar › Exercise row › Text | 60, 11 · 285 × 35 | — |
| Replace sheet › Content › All exercises | 0, 305 · 361 × 115 | Pure, R24 |
| Replace sheet › Content › All exercises › Exercise row | 0, 0 · 361 × 57 | — |
| Replace sheet › Content › All exercises › Exercise row › Text | 60, 11 · 285 × 35 | — |
| Replace sheet › Content › All exercises › Hairline | 0, 57 · 361 × 1 | Hairline |
| Replace sheet › Content › All exercises › Exercise row | 0, 58 · 361 × 57 | — |
| Replace sheet › Content › All exercises › Exercise row › Text | 60, 11 · 285 × 35 | — |
| Replace sheet › Content › Plan | 0, 432 · 361 × 62 | Pure, R24 |
| Replace sheet › Content › Plan › List row | 0, 0 · 361 × 62 | — |
| Replace sheet › Content › Plan › List row › Toggle | 294, 15.5 · 51 × 31 | — |
| Replace sheet › Content › Plan › List row › Text | 60, 22 · 222 × 18 | — |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Replace sheet › Sheet header | «Replace Bench press» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Replace sheet › Content › Search | «Search exercises» | 48, 17 · 121 × 18 | 15 / 400 / Muted |
| Replace sheet › Content | «Similar» | 0, 64 · 361 × 16 | 13 / 500 / Muted |
| Replace sheet › Content › Similar › Exercise row › Text | «Incline bench press» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Replace sheet › Content › Similar › Exercise row › Text | «Chest» | 0, 20 · 285 × 15 | 12 / 400 / Muted |
| Replace sheet › Content › Similar › Exercise row › Text | «Dumbbell bench press» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Replace sheet › Content › Similar › Exercise row › Text | «Chest» | 0, 20 · 285 × 15 | 12 / 400 / Muted |
| Replace sheet › Content › Similar › Exercise row › Text | «Push-up» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Replace sheet › Content › Similar › Exercise row › Text | «Chest» | 0, 20 · 285 × 15 | 12 / 400 / Muted |
| Replace sheet › Content | «All exercises» | 0, 277 · 361 × 16 | 13 / 500 / Muted |
| Replace sheet › Content › All exercises › Exercise row › Text | «Back squat» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Replace sheet › Content › All exercises › Exercise row › Text | «Legs» | 0, 20 · 285 × 15 | 12 / 400 / Muted |
| Replace sheet › Content › All exercises › Exercise row › Text | «Barbell row» | 0, 0 · 285 × 18 | 15 / 500 / Carbon |
| Replace sheet › Content › All exercises › Exercise row › Text | «Upper back» | 0, 20 · 285 × 15 | 12 / 400 / Muted |
| Replace sheet › Content › Plan › List row › Text | «Also change the plan» | 0, 0 · 222 × 18 | 15 / 500 / Carbon |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `231:2407` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:2411` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:2489` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:2491` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:2501` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Sheet header `231:2504` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Content › Similar › Exercise row («Incline bench press») `231:2520` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Content › Similar › Exercise row («Dumbbell bench press») `231:2529` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Content › Similar › Exercise row («Push-up») `231:2538` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Content › All exercises › Exercise row («Back squat») `231:2548` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Replace sheet › Content › All exercises › Exercise row («Barbell row») `231:2557` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/231-2397.md) · [Design context](frames/231-2397.tsx) · [PNG](frames/231-2397.png) · [Prototype data](frames/231-2397.interactions.md)

### Workout · Add exercise · Loading · `231:2577`

Loading picker with the same search field, skeleton rows and a 547 pt sheet at y=305. The prototype uses an after-delay reaction to switch to the populated picker.

Reuse the picker header and search treatment. Use DirectionColor.cloud and DirectionColor.hairline with DirectionLoadingMetrics as the skeleton reference.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Add exercise sheet | 0, 305 · 393 × 547 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add exercise sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add exercise sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add exercise sheet › Content | 16, 84 · 361 × 429 | — |
| Add exercise sheet › Content › Search | 0, 0 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Add exercise sheet › Content › Skeleton | 0, 64 · 64 × 12 | Hairline, R6 |
| Add exercise sheet › Content › Loading rows | 0, 88 · 361 × 341 | Pure, R24 |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 0 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Add exercise sheet › Content › Loading rows › Hairline | 0, 56 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 57 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Add exercise sheet › Content › Loading rows › Hairline | 0, 113 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 114 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Add exercise sheet › Content › Loading rows › Hairline | 0, 170 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 171 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Add exercise sheet › Content › Loading rows › Hairline | 0, 227 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 228 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Add exercise sheet › Content › Loading rows › Hairline | 0, 284 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Loading rows › Skeleton row | 0, 285 · 361 × 56 | — |
| Add exercise sheet › Content › Loading rows › Skeleton row › Skeleton | 16, 12 · 32 × 32 | Hairline, R10 |
| Add exercise sheet › Content › Loading rows › Skeleton row › Bars | 60, 13 · 285 × 30 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Add exercise sheet › Sheet header | «Add exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Add exercise sheet › Content › Search | «Search exercises» | 48, 17 · 121 × 18 | 15 / 400 / Muted |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Workout · Add exercise · Loading `231:2577` | AFTER_DELAY delay=1200 ms | NAVIGATE_TO | Workout · Add exercise `231:2196` | DISSOLVE | — | 200 ms | EASE_OUT |
| Minimise `231:2587` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:2591` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:2669` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:2671` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:2681` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Sheet header `231:2684` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/231-2577.md) · [Design context](frames/231-2577.tsx) · [PNG](frames/231-2577.png) · [Prototype data](frames/231-2577.interactions.md)

### Workout · Add exercise · No results · `231:2735`

The 397 pt picker sheet starts at y=455 with Landmine press in search, an empty result message and a custom-exercise row carrying that name.

Use DirectionSheetHeader and the existing search treatment. Compose the empty presentation with DirectionEmptyState, DirectionCard and DirectionSettingsRow.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Add exercise sheet | 0, 455 · 393 × 397 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add exercise sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add exercise sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add exercise sheet › Content | 16, 84 · 361 × 279 | — |
| Add exercise sheet › Content › Search | 0, 0 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Add exercise sheet › Content › No results | 0, 64 · 361 × 146 | — |
| Add exercise sheet › Content › No results › Empty icon | 156.5, 28 · 48 × 48 | Pure, R24 |
| Add exercise sheet › Content › Custom | 0, 222 · 361 × 57 | Pure, R24 |
| Add exercise sheet › Content › Custom › List row | 0, 0 · 361 × 57 | — |
| Add exercise sheet › Content › Custom › List row › Text | 60, 11 · 255 × 35 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Add exercise sheet › Sheet header | «Add exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Add exercise sheet › Content › Search | «Landmine press» | 48, 17 · 113 × 18 | 15 / 400 / Carbon |
| Add exercise sheet › Content › No results | «No exercise matches. Create it as a custom exercise.» | 20, 84 · 321 × 34 | 14 / 400 / Muted |
| Add exercise sheet › Content › Custom › List row › Text | «Custom exercise» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Custom › List row › Text | «Landmine press» | 0, 20 · 255 × 15 | 12 / 400 / Muted |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `231:2745` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:2749` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:2827` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:2829` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:2839` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Sheet header `231:2842` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Content › Custom › List row («Custom exercise») `231:2864` | ON_CLICK | NAVIGATE_TO | Workout · Custom exercise `231:3082` | MOVE_IN | TOP | 300 ms | EASE_OUT |

[Notes](frames/231-2735.md) · [Design context](frames/231-2735.tsx) · [PNG](frames/231-2735.png) · [Prototype data](frames/231-2735.interactions.md)

### Workout · Add exercise · Offline · `231:2875`

Offline picker begins at y=144. Search remains visible above the offline message and the cached Recent and All exercises groups. The example still shows two selections and an enabled Add 2 exercises action.

Reuse the populated picker, and compose the offline notice with DirectionBannerSurface and the source’s Cloud and Muted treatments.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Add exercise sheet | 0, 144 · 393 × 708 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add exercise sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add exercise sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add exercise sheet › Content | 16, 84 · 361 × 590 | — |
| Add exercise sheet › Content › Search | 0, 0 · 361 × 52 | #ffffffb8, R26, stroke 1 #ffffffe6, blur 12 |
| Add exercise sheet › Content › Offline line | 0, 64 · 361 × 16 | — |
| Add exercise sheet › Content › Recent | 0, 120 · 361 × 173 | Pure, R24 |
| Add exercise sheet › Content › Recent › Exercise row | 0, 0 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark added | 317, 14.5 · 28 × 28 | Carbon, R14 |
| Add exercise sheet › Content › Recent › Hairline | 0, 57 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Recent › Exercise row | 0, 58 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark added | 317, 14.5 · 28 × 28 | Carbon, R14 |
| Add exercise sheet › Content › Recent › Hairline | 0, 115 · 361 × 1 | Hairline |
| Add exercise sheet › Content › Recent › Exercise row | 0, 116 · 361 × 57 | — |
| Add exercise sheet › Content › Recent › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › Recent › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › All exercises | 0, 333 · 361 × 115 | Pure, R24 |
| Add exercise sheet › Content › All exercises › Exercise row | 0, 0 · 361 × 57 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › All exercises › Hairline | 0, 57 · 361 × 1 | Hairline |
| Add exercise sheet › Content › All exercises › Exercise row | 0, 58 · 361 × 57 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Text | 60, 11 · 245 × 35 | — |
| Add exercise sheet › Content › All exercises › Exercise row › Mark add | 317, 14.5 · 28 × 28 | Cloud, R14 |
| Add exercise sheet › Content › Custom | 0, 460 · 361 × 62 | Pure, R24 |
| Add exercise sheet › Content › Custom › List row | 0, 0 · 361 × 62 | — |
| Add exercise sheet › Content › Custom › List row › Text | 60, 22 · 255 × 18 | — |
| Add exercise sheet › Content › Button/Primary | 0, 534 · 361 × 56 | Volt, R28 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Add exercise sheet › Sheet header | «Add exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Add exercise sheet › Content › Search | «Search exercises» | 48, 17 · 121 × 18 | 15 / 400 / Muted |
| Add exercise sheet › Content › Offline line | «Offline. Showing your saved exercise library.» | 24, 0 · 337 × 16 | 13 / 400 / Muted |
| Add exercise sheet › Content | «Recent» | 0, 92 · 361 × 16 | 13 / 500 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Bench press» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Chest» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Overhead press» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Shoulders» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Barbell row» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Recent › Exercise row › Text | «Upper back» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content | «All exercises» | 0, 305 · 361 × 16 | 13 / 500 / Muted |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Back squat» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Legs» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Biceps curl» | 0, 0 · 245 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › All exercises › Exercise row › Text | «Arms» | 0, 20 · 245 × 15 | 12 / 400 / Muted |
| Add exercise sheet › Content › Custom › List row › Text | «Custom exercise» | 0, 0 · 255 × 18 | 15 / 500 / Carbon |
| Add exercise sheet › Content › Button/Primary | «Add 2 exercises» | 118.5, 18.5 · 124 × 19 | 16 / 600 / Carbon |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `231:2885` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:2889` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:2967` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:2969` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:2979` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Sheet header `231:2982` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add exercise sheet › Content › Custom › List row («Custom exercise») `231:3070` | ON_CLICK | NAVIGATE_TO | Workout · Custom exercise `231:3082` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Add exercise sheet › Content › Button/Primary («Add 2 exercises») `231:3080` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/231-2875.md) · [Design context](frames/231-2875.tsx) · [PNG](frames/231-2875.png) · [Prototype data](frames/231-2875.interactions.md)

### Workout · Custom exercise · `231:3082`

Custom exercise form in a 593 pt sheet. A populated Name field precedes the helper copy, three Kind choices, Main muscle and the Add action. Weight and reps is the selected Kind.

Use DirectionSheetHeader, DirectionLabeledField, DirectionSelectRow, DirectionSettingsRow and DirectionPrimaryButton.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Custom exercise sheet | 0, 259 · 393 × 593 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Custom exercise sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Custom exercise sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Custom exercise sheet › Content | 16, 84 · 361 × 475 | — |
| Custom exercise sheet › Content › Input field | 0, 0 · 361 × 60 | — |
| Custom exercise sheet › Content › Input field › Field | 0, 0 · 361 × 60 | Pure, R18, stroke 1 Hairline |
| Custom exercise sheet › Content › Select row | 0, 127 · 361 × 56 | — |
| Custom exercise sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1.5 Carbon |
| Custom exercise sheet › Content › Select row | 0, 195 · 361 × 56 | — |
| Custom exercise sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Custom exercise sheet › Content › Select row | 0, 263 · 361 × 56 | — |
| Custom exercise sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Custom exercise sheet › Content › Main muscle | 0, 359 · 361 × 48 | Pure, R24 |
| Custom exercise sheet › Content › Main muscle › List row | 0, 0 · 361 × 48 | — |
| Custom exercise sheet › Content › Main muscle › List row › Text | 16, 15 · 299 × 18 | — |
| Custom exercise sheet › Content › Button/Primary | 0, 419 · 361 × 56 | Volt, R28 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Custom exercise sheet › Sheet header | «Custom exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Custom exercise sheet › Content › Input field › Field | «Name» | 17, 9 · — × — | 11 / 500 / Muted |
| Custom exercise sheet › Content › Input field › Field | «Landmine press» | 17, 27 · — × — | 16 / 600 / Carbon |
| Custom exercise sheet › Content | «Up to 80 characters.» | 0, 72 · 361 × 15 | 12 / 400 / Muted |
| Custom exercise sheet › Content | «Kind» | 0, 99 · 361 × 16 | 13 / 500 / Muted |
| Custom exercise sheet › Content › Select row › Row | «Weight and reps» | 16.5, 16.5 · — × — | 16 / 600 / Carbon |
| Custom exercise sheet › Content › Select row › Row | «Bodyweight» | 17, 17 · — × — | 16 / 600 / Carbon |
| Custom exercise sheet › Content › Select row › Row | «Time» | 17, 17 · — × — | 16 / 600 / Carbon |
| Custom exercise sheet › Content | «Main muscle» | 0, 331 · 361 × 16 | 13 / 500 / Muted |
| Custom exercise sheet › Content › Main muscle › List row › Text | «Chest» | 0, 0 · 299 × 18 | 15 / 500 / Carbon |
| Custom exercise sheet › Content › Button/Primary | «Add» | 164.5, 18.5 · 32 × 19 | 16 / 600 / Carbon |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `231:3092` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `231:3096` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `231:3174` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `231:3176` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `231:3186` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise `231:2196` | DISSOLVE | — | 200 ms | EASE_OUT |
| Custom exercise sheet › Sheet header `231:3189` | ON_CLICK | NAVIGATE_TO | Workout · Add exercise `231:2196` | DISSOLVE | — | 200 ms | EASE_OUT |
| Custom exercise sheet › Content › Button/Primary («Add») `231:3226` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/231-3082.md) · [Design context](frames/231-3082.tsx) · [PNG](frames/231-3082.png) · [Prototype data](frames/231-3082.interactions.md)

### Workout · Reorder · `232:2285`

Reorder overlay starts at y=377. Five exercise rows carry the set counts and handles above the Done action. The prototype wires dismissal and Done but does not encode changes to the ordering.

Use DirectionSheetHeader, group the rows in a DirectionCard, and use DirectionPrimaryButton for Done. Reorder handles and row movement are workout-specific.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Reorder sheet | 0, 377 · 393 × 475 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Reorder sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Reorder sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Reorder sheet › Content | 16, 84 · 361 × 357 | — |
| Reorder sheet › Content › Exercises | 0, 0 · 361 × 289 | Pure, R24 |
| Reorder sheet › Content › Exercises › Reorder row | 0, 0 · 361 × 57 | — |
| Reorder sheet › Content › Exercises › Reorder row › Text | 56, 11 · 257 × 35 | — |
| Reorder sheet › Content › Exercises › Reorder row › Remove | 16, 14.5 · 28 × 28 | #ff633424, R14 |
| Reorder sheet › Content › Exercises › Reorder row › Drag handle | 325, 18.5 · 20 × 20 | — |
| Reorder sheet › Content › Exercises › Hairline | 0, 57 · 361 × 1 | Hairline |
| Reorder sheet › Content › Exercises › Reorder row | 0, 58 · 361 × 57 | — |
| Reorder sheet › Content › Exercises › Reorder row › Text | 56, 11 · 257 × 35 | — |
| Reorder sheet › Content › Exercises › Reorder row › Remove | 16, 14.5 · 28 × 28 | #ff633424, R14 |
| Reorder sheet › Content › Exercises › Reorder row › Drag handle | 325, 18.5 · 20 × 20 | — |
| Reorder sheet › Content › Exercises › Hairline | 0, 115 · 361 × 1 | Hairline |
| Reorder sheet › Content › Exercises › Reorder row | 0, 116 · 361 × 57 | — |
| Reorder sheet › Content › Exercises › Reorder row › Text | 56, 11 · 257 × 35 | — |
| Reorder sheet › Content › Exercises › Reorder row › Remove | 16, 14.5 · 28 × 28 | #ff633424, R14 |
| Reorder sheet › Content › Exercises › Reorder row › Drag handle | 325, 18.5 · 20 × 20 | — |
| Reorder sheet › Content › Exercises › Hairline | 0, 173 · 361 × 1 | Hairline |
| Reorder sheet › Content › Exercises › Reorder row | 0, 174 · 361 × 57 | — |
| Reorder sheet › Content › Exercises › Reorder row › Text | 56, 11 · 257 × 35 | — |
| Reorder sheet › Content › Exercises › Reorder row › Remove | 16, 14.5 · 28 × 28 | #ff633424, R14 |
| Reorder sheet › Content › Exercises › Reorder row › Drag handle | 325, 18.5 · 20 × 20 | — |
| Reorder sheet › Content › Exercises › Hairline | 0, 231 · 361 × 1 | Hairline |
| Reorder sheet › Content › Exercises › Reorder row | 0, 232 · 361 × 57 | — |
| Reorder sheet › Content › Exercises › Reorder row › Text | 56, 11 · 257 × 35 | — |
| Reorder sheet › Content › Exercises › Reorder row › Remove | 16, 14.5 · 28 × 28 | #ff633424, R14 |
| Reorder sheet › Content › Exercises › Reorder row › Drag handle | 325, 18.5 · 20 × 20 | — |
| Reorder sheet › Content › Button/Primary | 0, 301 · 361 × 56 | Volt, R28 |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Reorder sheet › Sheet header | «Reorder» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Reorder sheet › Content › Exercises › Reorder row › Text | «Bench press» | 0, 0 · 257 × 18 | 15 / 500 / Carbon |
| Reorder sheet › Content › Exercises › Reorder row › Text | «4 sets» | 0, 20 · 257 × 15 | 12 / 400 / Muted |
| Reorder sheet › Content › Exercises › Reorder row › Text | «Overhead press» | 0, 0 · 257 × 18 | 15 / 500 / Carbon |
| Reorder sheet › Content › Exercises › Reorder row › Text | «3 sets» | 0, 20 · 257 × 15 | 12 / 400 / Muted |
| Reorder sheet › Content › Exercises › Reorder row › Text | «Barbell row» | 0, 0 · 257 × 18 | 15 / 500 / Carbon |
| Reorder sheet › Content › Exercises › Reorder row › Text | «3 sets» | 0, 20 · 257 × 15 | 12 / 400 / Muted |
| Reorder sheet › Content › Exercises › Reorder row › Text | «Biceps curl» | 0, 0 · 257 × 18 | 15 / 500 / Carbon |
| Reorder sheet › Content › Exercises › Reorder row › Text | «2 sets» | 0, 20 · 257 × 15 | 12 / 400 / Muted |
| Reorder sheet › Content › Exercises › Reorder row › Text | «Triceps pushdown» | 0, 0 · 257 × 18 | 15 / 500 / Carbon |
| Reorder sheet › Content › Exercises › Reorder row › Text | «2 sets» | 0, 20 · 257 × 15 | 12 / 400 / Muted |
| Reorder sheet › Content › Button/Primary | «Done» | 160, 18.5 · 41 × 19 | 16 / 600 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `232:2295` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `232:2299` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `232:2377` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `232:2379` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `232:2389` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Reorder sheet › Sheet header `232:2392` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Reorder sheet › Content › Button/Primary («Done») `232:2455` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/232-2285.md) · [Design context](frames/232-2285.tsx) · [PNG](frames/232-2285.png) · [Prototype data](frames/232-2285.interactions.md)

### Workout · Notes · `232:2457`

Notes overlay begins at y=435 with a multiline field containing a 51-character example, a 500-character limit counter, then Save and Cancel.

Use DirectionSheetHeader and the DirectionLabeledField style as reference for a multiline editor. Use DirectionPrimaryButton and DirectionQuietButton.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Notes sheet | 0, 435 · 393 × 417 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Notes sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Notes sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Notes sheet › Content | 16, 84 · 361 × 299 | — |
| Notes sheet › Content › Note field | 0, 28 · 361 × 120 | Pure, R20 |
| Notes sheet › Content › Button/Primary | 0, 187 · 361 × 56 | Volt, R28 |
| Notes sheet › Content › Button/Quiet | 0, 255 · 361 × 44 | R22 |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Notes sheet › Sheet header | «Notes» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Notes sheet › Content | «Notes for this exercise» | 0, 0 · 361 × 16 | 13 / 500 / Muted |
| Notes sheet › Content › Note field | «Elbows tucked. Pause on the chest for the last set.» | 16, 14 · 329 × 36 | 15 / 400 / Carbon |
| Notes sheet › Content | «51 of 500» | 0, 160 · 361 × 15 | 12 / 400 / Muted |
| Notes sheet › Content › Button/Primary | «Save» | 161.5, 18.5 · 38 × 19 | 16 / 600 / Carbon |
| Notes sheet › Content › Button/Quiet | «Cancel» | 155.5, 13 · 50 × 18 | 15 / 500 / Muted |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `232:2467` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `232:2471` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `232:2549` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `232:2551` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `232:2561` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Notes sheet › Sheet header `232:2564` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Notes sheet › Content › Button/Primary («Save») `232:2576` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Notes sheet › Content › Button/Quiet («Cancel») `232:2578` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/232-2457.md) · [Design context](frames/232-2457.tsx) · [PNG](frames/232-2457.png) · [Prototype data](frames/232-2457.interactions.md)

### Workout · Rest length · `232:2580`

Default rest length for the current exercise. The 258 pt sheet begins at y=594 and centres the 2:00 value between the decrement and increment controls above the commit action.

Use DirectionSheetHeader, DirectionTextStyle and DirectionPrimaryButton. Compose the two duration adjustment controls with the workout timer’s pill styling.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Rest length sheet | 0, 594 · 393 × 258 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Rest length sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Rest length sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Rest length sheet › Content | 16, 84 · 361 × 140 | — |
| Rest length sheet › Content › Length | 0, 0 · 361 × 72 | — |
| Rest length sheet › Content › Length › Step −15 | 49, 8 · 56 × 56 | Pure, R28 |
| Rest length sheet › Content › Length › Step +15 | 256, 8 · 56 × 56 | Pure, R28 |
| Rest length sheet › Content › Button/Primary | 0, 84 · 361 × 56 | Volt, R28 |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Rest length sheet › Sheet header | «Rest for this exercise» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Rest length sheet › Content › Length › Step −15 | «−15» | 15, 19 · 27 × 18 | 15 / 600 / Carbon |
| Rest length sheet › Content › Length › Step +15 | «+15» | 15, 19 · 27 × 18 | 15 / 600 / Carbon |
| Rest length sheet › Content › Length | «2:00» | 133, 9.5 · 95 × 53 | 44 / 600 / Carbon / track -1.32 |
| Rest length sheet › Content › Button/Primary | «Set as rest for this exercise» | 75, 18.5 · 211 × 19 | 16 / 600 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `232:2590` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `232:2594` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `232:2672` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `232:2674` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `232:2684` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest length sheet › Sheet header `232:2687` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest length sheet › Content › Button/Primary («Set as rest for this exercise») `232:2701` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/232-2580.md) · [Design context](frames/232-2580.tsx) · [PNG](frames/232-2580.png) · [Prototype data](frames/232-2580.interactions.md)

### Workout · Rest length · Running rest · `232:2703`

Running-rest length modification. The 286 pt sheet begins at y=566 over the live rest bar and shows the adjusted duration 1:42. The supporting copy limits the change to this rest. Done returns to the running timer.

Reuse the rest-length component, DirectionSheetHeader and DirectionPrimaryButton. Keep the workout rest bar in the background.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 146 · 84 × 36 | Cloud, R12 |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 194 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 194 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Rest length sheet | 0, 566 · 393 × 286 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Rest length sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Rest length sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Rest length sheet › Content | 16, 84 · 361 × 168 | — |
| Rest length sheet › Content › Length | 0, 0 · 361 × 72 | — |
| Rest length sheet › Content › Length › Step −15 | 53, 8 · 56 × 56 | Pure, R28 |
| Rest length sheet › Content › Length › Step +15 | 252, 8 · 56 × 56 | Pure, R28 |
| Rest length sheet › Content › Button/Primary | 0, 112 · 361 × 56 | Volt, R28 |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest bar | 16, 704 · 361 × 84 | Carbon, R28 |
| Rest bar › Row | 20, 12 · 321 × 48 | — |
| Rest bar › Row › Time | 0, -1.5 · 54 × 51 | — |
| Rest bar › Row › Actions | 147, 6 · 174 × 36 | — |
| Rest bar › Row › Actions › Pill −15 | 0, 0 · 50 × 36 | #ffffff24, R18 |
| Rest bar › Row › Actions › Pill +15 | 58, 0 · 50 × 36 | #ffffff24, R18 |
| Rest bar › Row › Actions › Skip | 116, 0 · 58 × 36 | Volt, R18 |
| Rest bar › Track | 20, 70 · 321 × 4 | #ffffff2e, R2 |
| Rest bar › Progress | 20, 70 · 128 × 4 | Volt, R2 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «26:02» | 126, 106 · 142 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «118» | 14, 39 · 29 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 46, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «3,320» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Rest length sheet › Sheet header | «Rest» | 22, 28 · — × — | 24 / 600 / Carbon / track -0.36 |
| Rest length sheet › Content › Length › Step −15 | «−15» | 15, 19 · 27 × 18 | 15 / 600 / Carbon |
| Rest length sheet › Content › Length › Step +15 | «+15» | 15, 19 · 27 × 18 | 15 / 600 / Carbon |
| Rest length sheet › Content › Length | «1:42» | 137, 9.5 · 87 × 53 | 44 / 600 / Carbon / track -1.32 |
| Rest length sheet › Content | «Changes the length of this rest only.» | 0, 84 · 361 × 16 | 13 / 400 / Muted |
| Rest length sheet › Content › Button/Primary | «Done» | 160, 18.5 · 41 × 19 | 16 / 600 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest bar › Row › Time | «Rest» | 0, 0 · 26 × 15 | 12 / 500 / #c9c9cf |
| Rest bar › Row › Time | «1:12» | 0, 15 · 54 × 36 | 30 / 600 / Pure / track -0.9 |
| Rest bar › Row › Actions › Pill −15 | «−15» | 12, 9.5 · 26 × 17 | 14 / 600 / Pure |
| Rest bar › Row › Actions › Pill +15 | «+15» | 12, 9.5 · 26 × 17 | 14 / 600 / Pure |
| Rest bar › Row › Actions › Skip | «Skip» | 14, 9.5 · 30 × 17 | 14 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Rest bar › Row › Actions › Skip `232:2808` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `232:2820` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest length sheet › Sheet header `232:2823` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest length sheet › Content › Button/Primary («Done») `232:2838` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/232-2703.md) · [Design context](frames/232-2703.tsx) · [PNG](frames/232-2703.png) · [Prototype data](frames/232-2703.interactions.md)

### Workout · Not synced · `232:2840`

Set-level sync failure. A Couldn’t sync message and Try again control appear in the expanded exercise card below the first row. The next-exercise row moves to y=646. Rest timer and Finish stay at y=714.

Use the existing session scaffold and DirectionCard. Compose the inline retry treatment with DirectionTextStyle, DirectionColor and a compact action.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 350 | Pure, R24 |
| Exercise › Check · couldn’t sync | 301, 96 · 40 × 40 | #ff633424, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Couldn’t sync line | 18, 138 · 323 × 16 | — |
| Exercise › Couldn’t sync line › State dot | 0, 5 · 6 × 6 | — |
| Exercise › Check | 301, 164 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 166 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 166 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 168 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 212 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 214 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 214 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 216 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 260 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 262 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 262 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 264 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 312 · 74 × 17 | — |
| Next exercise | 14, 646 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Couldn’t sync line | «Couldn’t sync» | 12, 1.5 · 255 × 13 | 11 / 500 / Carbon |
| Exercise › Couldn’t sync line | «Try again» | 273, 1.5 · 50 × 13 | 11 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `232:2850` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `232:2854` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Exercise › Hit Try again `232:2952` | ON_CLICK | NAVIGATE_TO | Workout · Strength `176:1897` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `232:2932` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `232:2934` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/232-2840.md) · [Design context](frames/232-2840.tsx) · [PNG](frames/232-2840.png) · [Prototype data](frames/232-2840.interactions.md)

### Workout · Not synced · Offline · `232:2953`

Offline session with the retained set values and controls. The message above the elapsed time says the sets are saved on this iPhone.

Use the strength scaffold and the source’s inline status treatment with DirectionColor and DirectionTextStyle.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Offline line | 16, 86 · 361 × 15 | — |
| Heart rate | 14, 204 · 178 × 76 | Pure, R24 |
| Volume | 201, 204 · 178 × 76 | Pure, R24 |
| Exercise | 14, 290 · 365 × 330 | Pure, R24 |
| Exercise › Check | 301, 96 · 40 × 40 | Carbon, R20 |
| Exercise › Field | 84, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 98 · 84 × 36 | Cloud, R12 |
| Exercise › Set 1 | 18, 100 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 144 · 40 × 40 | Volt, R20 |
| Exercise › Field | 84, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Field | 184, 146 · 84 × 36 | Pure, R12, stroke 1.5 Carbon |
| Exercise › Set 2 | 18, 148 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 192 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 194 · 84 × 36 | Cloud, R12 |
| Exercise › Set 3 | 18, 196 · 32 × 32 | Cloud, R16 |
| Exercise › Check | 301, 240 · 40 × 40 | Pure, R20, stroke 1.5 Hairline |
| Exercise › Field | 84, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Field | 184, 242 · 84 × 36 | Cloud, R12 |
| Exercise › Set 4 | 18, 244 · 32 × 32 | Cloud, R16 |
| Exercise › Add set | 18, 292 · 74 × 17 | — |
| Next exercise | 14, 630 · 365 × 60 | Pure, R20 |
| Rest button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Strength · Upper Body» | 111, 64 · 172 × 19 | 16 / 600 / Carbon |
| Offline line | «Offline. Your sets are saved on this iPhone.» | 0, 0 · 361 × 15 | 12 / 400 / Muted |
| Screen | «24:18» | 130, 106 · 134 × 63 | 52 / 600 / Carbon / track -1.56 |
| Screen | «Duration» | 170, 170 · 53 × 16 | 13 / 400 / Muted |
| Heart rate | «Heart rate» | 38, 11 · 64 × 16 | 13 / 600 / Carbon |
| Heart rate | «132» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Heart rate | «bpm» | 49, 46 · 24 × 13 | 11 / 400 / Muted |
| Volume | «Volume» | 38, 11 · 48 × 16 | 13 / 600 / Carbon |
| Volume | «2,840» | 14, 39 · 52 × 22 | 18 / 600 / Carbon |
| Volume | «kg» | 69, 46 · 13 × 13 | 11 / 400 / Muted |
| Exercise | «Bench press» | 18, 16 · 108 × 22 | 18 / 600 / Carbon |
| Exercise | «Exercise 2 of 5 · last time 60 kg × 8» | 18, 42 · 200 × 15 | 12 / 400 / Muted |
| Exercise | «Set» | 18, 72 · 18 × 13 | 11 / 500 / Muted |
| Exercise | «kg» | 120, 72 · 13 × 13 | 11 / 500 / Muted |
| Exercise | «Reps» | 213, 72 · 27 × 13 | 11 / 500 / Muted |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 1 | «1» | 13, 8 · 7 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Carbon |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Carbon |
| Exercise › Set 2 | «2» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 3 | «3» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Field | «60» | 32, 9 · 20 × 18 | 15 / 600 / Muted |
| Exercise › Field | «8» | 37, 9 · 10 × 18 | 15 / 600 / Muted |
| Exercise › Set 4 | «4» | 12, 8 · 9 × 16 | 13 / 600 / Carbon |
| Exercise › Add set | «Add set» | 22, 0 · 52 × 17 | 14 / 500 / Carbon |
| Next exercise | «Overhead press» | 58, 11 · 114 × 18 | 15 / 500 / Carbon |
| Next exercise | «Next · 3 sets» | 58, 32 · 72 × 15 | 12 / 400 / Muted |
| Rest button | «Rest timer» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Minimise `232:2963` | ON_CLICK | NAVIGATE_TO | Today · Workout running `176:2404` | DISSOLVE | — | 280 ms | EASE_OUT |
| More `232:2967` | ON_CLICK | NAVIGATE_TO | Workout · More `226:2535` | DISSOLVE | — | 200 ms | EASE_OUT |
| Rest button `232:3045` | ON_CLICK | NAVIGATE_TO | Workout · Rest `176:2001` | DISSOLVE | — | 280 ms | EASE_OUT |
| Finish button `232:3047` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/232-2953.md) · [Design context](frames/232-2953.tsx) · [PNG](frames/232-2953.png) · [Prototype data](frames/232-2953.interactions.md)

### Journal · Add a habit · `242:3494`

Profile Journal under a dim with a 531 pt Add a habit sheet at y=321. The example name is Sauna. Yes or no is selected above the Count and Time choices. Category is Lifestyle. The full-width Add action is enabled.

Use DirectionEffect.sheet, DirectionSheetHeader, DirectionLabeledField, DirectionSelectRow, DirectionSettingsRow and DirectionPrimaryButton. The underlying settings use DirectionToggleStyle.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Back | 16, 54 · 40 × 40 | Glass circle, R20 |
| Add a habit | 337, 54 · 40 × 40 | — |
| Evening questions | 14, 128 · 365 × 260 | Pure, R24 |
| Evening questions › Toggle | 300, 10.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 51 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 62.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 103 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 114.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 155 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 166.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 207 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 218.5 · 51 × 31 | — |
| Add a habit sheet | 0, 321 · 393 × 531 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add a habit sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add a habit sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add a habit sheet › Content | 16, 28 · 361 × 469 | — |
| Add a habit sheet › Content › Title | 0, 0 · 361 × 37 | — |
| Add a habit sheet › Content › Input field | 0, 49 · 361 × 60 | — |
| Add a habit sheet › Content › Input field › Field | 0, 0 · 361 × 60 | Pure, R18, stroke 1 Hairline |
| Add a habit sheet › Content › Select row | 0, 149 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1.5 Carbon |
| Add a habit sheet › Content › Select row | 0, 217 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Add a habit sheet › Content › Select row | 0, 285 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Add a habit sheet › Content › Category | 0, 353 · 361 × 48 | Pure, R24 |
| Add a habit sheet › Content › Category › List row | 0, 0 · 361 × 48 | — |
| Add a habit sheet › Content › Category › List row › Text | 16, 15 · 231 × 18 | — |
| Add a habit sheet › Content › Button/Primary | 0, 413 · 361 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «Evening questions» | 22, 104 · 114 × 16 | 13 / 500 / Muted |
| Evening questions | «Caffeine» | 16, 17 · 61 × 18 | 15 / 500 / Carbon |
| Evening questions | «Alcohol» | 16, 69 · 54 × 18 | 15 / 500 / Carbon |
| Evening questions | «Late meal» | 16, 121 · 70 × 18 | 15 / 500 / Carbon |
| Evening questions | «Stress» | 16, 173 · 46 × 18 | 15 / 500 / Carbon |
| Evening questions | «Screen before bed» | 16, 225 · 133 × 18 | 15 / 500 / Carbon |
| Add a habit sheet › Content › Title | «Add a habit» | 6, 0 · 297 × 29 | 24 / 600 / Carbon / track -0.36 |
| Add a habit sheet › Content › Input field › Field | «Name» | 17, 9 · — × — | 11 / 500 / Muted |
| Add a habit sheet › Content › Input field › Field | «Sauna» | 17, 27 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content | «Answer» | 0, 121 · 361 × 16 | 13 / 500 / Muted |
| Add a habit sheet › Content › Select row › Row | «Yes or no» | 16.5, 16.5 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Select row › Row | «Count» | 17, 17 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Select row › Row | «Time» | 17, 17 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Category › List row › Text | «Category» | 0, 0 · 231 × 18 | 15 / 500 / Carbon |
| Add a habit sheet › Content › Category › List row | «Lifestyle» | 259, 15.5 · 56 × 17 | 14 / 400 / Muted |
| Add a habit sheet › Content › Button/Primary | «Add» | 164.5, 18.5 · 32 × 19 | 16 / 600 / Carbon |
| Group | «Reminder» | 16, 17 · 69 × 18 | 15 / 500 / Carbon |
| Group | «21:30» | 292, 18 · 37 × 17 | 14 / 400 / Muted |
| Screen | «Skipping a day is fine.» | 22, 468 · 349 × 15 | 12 / 400 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `242:3504` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |
| Dim `242:3535` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add a habit sheet › Content › Button/Primary («Add») `242:3576` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add a habit sheet › Sheet header `242:3538` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/242-3494.md) · [Design context](frames/242-3494.tsx) · [PNG](frames/242-3494.png) · [Prototype data](frames/242-3494.interactions.md)

### Journal · Add a habit · Limit · `242:3581`

The limit variant starts at y=275. It retains the filled form and shows an explicit ten-custom-habit limit. The grey Add action has no prototype reaction.

Reuse the add-habit form with DirectionTextStyle and DirectionColor for the limit message, and the disabled state of the primary action.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Back | 16, 54 · 40 × 40 | Glass circle, R20 |
| Add a habit | 337, 54 · 40 × 40 | — |
| Evening questions | 14, 128 · 365 × 260 | Pure, R24 |
| Evening questions › Toggle | 300, 10.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 51 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 62.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 103 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 114.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 155 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 166.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 207 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 218.5 · 51 × 31 | — |
| Add a habit sheet | 0, 275 · 393 × 577 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Add a habit sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Add a habit sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Add a habit sheet › Content | 16, 28 · 361 × 515 | — |
| Add a habit sheet › Content › Title | 0, 0 · 361 × 37 | — |
| Add a habit sheet › Content › Input field | 0, 49 · 361 × 60 | — |
| Add a habit sheet › Content › Input field › Field | 0, 0 · 361 × 60 | Pure, R18, stroke 1 Hairline |
| Add a habit sheet › Content › Select row | 0, 149 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1.5 Carbon |
| Add a habit sheet › Content › Select row | 0, 217 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Add a habit sheet › Content › Select row | 0, 285 · 361 × 56 | — |
| Add a habit sheet › Content › Select row › Row | 0, 0 · 361 × 56 | Pure, R20, stroke 1 Hairline |
| Add a habit sheet › Content › Category | 0, 353 · 361 × 48 | Pure, R24 |
| Add a habit sheet › Content › Category › List row | 0, 0 · 361 × 48 | — |
| Add a habit sheet › Content › Category › List row › Text | 16, 15 · 231 × 18 | — |
| Add a habit sheet › Content › State line | 0, 413 · 361 × 34 | — |
| Add a habit sheet › Content › State line › Dot box | 8, 0 · 6 × 18 | — |
| Add a habit sheet › Content › Button/Primary | 0, 459 · 361 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «Evening questions» | 22, 104 · 114 × 16 | 13 / 500 / Muted |
| Evening questions | «Caffeine» | 16, 17 · 61 × 18 | 15 / 500 / Carbon |
| Evening questions | «Alcohol» | 16, 69 · 54 × 18 | 15 / 500 / Carbon |
| Evening questions | «Late meal» | 16, 121 · 70 × 18 | 15 / 500 / Carbon |
| Evening questions | «Stress» | 16, 173 · 46 × 18 | 15 / 500 / Carbon |
| Evening questions | «Screen before bed» | 16, 225 · 133 × 18 | 15 / 500 / Carbon |
| Add a habit sheet › Content › Title | «Add a habit» | 6, 0 · 297 × 29 | 24 / 600 / Carbon / track -0.36 |
| Add a habit sheet › Content › Input field › Field | «Name» | 17, 9 · — × — | 11 / 500 / Muted |
| Add a habit sheet › Content › Input field › Field | «Sauna» | 17, 27 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content | «Answer» | 0, 121 · 361 × 16 | 13 / 500 / Muted |
| Add a habit sheet › Content › Select row › Row | «Yes or no» | 16.5, 16.5 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Select row › Row | «Count» | 17, 17 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Select row › Row | «Time» | 17, 17 · — × — | 16 / 600 / Carbon |
| Add a habit sheet › Content › Category › List row › Text | «Category» | 0, 0 · 231 × 18 | 15 / 500 / Carbon |
| Add a habit sheet › Content › Category › List row | «Lifestyle» | 259, 15.5 · 56 × 17 | 14 / 400 / Muted |
| Add a habit sheet › Content › State line | «You’ve reached the limit of 10 habits of your own. Delete one to add another.» | 22, 0 · 339 × 34 | 14 / 500 / Carbon |
| Add a habit sheet › Content › Button/Primary | «Add» | 164.5, 18.5 · 32 × 19 | 16 / 600 / Carbon |
| Group | «Reminder» | 16, 17 · 69 × 18 | 15 / 500 / Carbon |
| Group | «21:30» | 292, 18 · 37 × 17 | 14 / 400 / Muted |
| Screen | «Skipping a day is fine.» | 22, 468 · 349 × 15 | 12 / 400 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `242:3591` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |
| Dim `242:3622` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Add a habit sheet › Sheet header `242:3625` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/242-3581.md) · [Design context](frames/242-3581.tsx) · [PNG](frames/242-3581.png) · [Prototype data](frames/242-3581.interactions.md)

### Journal · Add a habit · Delete · `242:3671`

Delete confirmation overlay at y=595. The title names Sauna. Explanatory copy appears above the tinted destructive action and the quiet Cancel action.

Use DirectionEffect.sheet and DirectionSheetHeader. Compose the Strain-tinted destructive action with DirectionActionButton and use DirectionQuietButton for Cancel.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Back | 16, 54 · 40 × 40 | Glass circle, R20 |
| Add a habit | 337, 54 · 40 × 40 | — |
| Evening questions | 14, 128 · 365 × 260 | Pure, R24 |
| Evening questions › Toggle | 300, 10.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 51 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 62.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 103 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 114.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 155 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 166.5 · 51 × 31 | — |
| Evening questions › Hairline | 16, 207 · 333 × 1 | Hairline |
| Evening questions › Toggle | 300, 218.5 · 51 × 31 | — |
| Delete habit sheet | 0, 595 · 393 × 257 | #f2f2f4f0, TL R34, TR R34, blur 15 |
| Delete habit sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Delete habit sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Delete habit sheet › Content | 16, 28 · 361 × 195 | — |
| Delete habit sheet › Content › Title | 0, 0 · 361 × 37 | — |
| Delete habit sheet › Content › Button/Danger | 0, 83 · 361 × 56 | #ff633424, R28 |
| Delete habit sheet › Content › Button/Quiet | 0, 151 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «Evening questions» | 22, 104 · 114 × 16 | 13 / 500 / Muted |
| Evening questions | «Caffeine» | 16, 17 · 61 × 18 | 15 / 500 / Carbon |
| Evening questions | «Alcohol» | 16, 69 · 54 × 18 | 15 / 500 / Carbon |
| Evening questions | «Late meal» | 16, 121 · 70 × 18 | 15 / 500 / Carbon |
| Evening questions | «Stress» | 16, 173 · 46 × 18 | 15 / 500 / Carbon |
| Evening questions | «Screen before bed» | 16, 225 · 133 × 18 | 15 / 500 / Carbon |
| Group | «Reminder» | 16, 17 · 69 × 18 | 15 / 500 / Carbon |
| Group | «21:30» | 292, 18 · 37 × 17 | 14 / 400 / Muted |
| Screen | «Skipping a day is fine.» | 22, 468 · 349 × 15 | 12 / 400 / Muted |
| Delete habit sheet › Content › Title | «Delete “Sauna”?» | 6, 0 · 297 × 29 | 24 / 600 / Carbon / track -0.36 |
| Delete habit sheet › Content | «This removes the habit from your Journal.» | 0, 49 · 361 × 22 | 15 / 400 / Carbon / line 22 |
| Delete habit sheet › Content › Button/Danger | «Delete habit» | 133.5, 18.5 · 94 × 19 | 16 / 600 / Carbon |
| Delete habit sheet › Content › Button/Quiet | «Cancel» | 155.5, 13 · 50 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `242:3681` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |
| Dim `242:3712` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Delete habit sheet › Content › Button/Danger («Delete habit») `242:3726` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Delete habit sheet › Content › Button/Quiet («Cancel») `242:3728` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |
| Delete habit sheet › Sheet header `242:3715` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/242-3671.md) · [Design context](frames/242-3671.tsx) · [PNG](frames/242-3671.png) · [Prototype data](frames/242-3671.interactions.md)

## Missing Recovery

**States** (`144:1321`, C9) has Recovery loading and error, plus a Sleep no-data state. It has no Recovery state specifically for a missed night. **No device** (`140:1325`, C10) shows Readiness before and after a check-in. The morning frame has the exact lines “Nothing recorded for last night”, “Add it by hand. It takes two taps.” and “Recovery measured from HRV”.

The connected-device case is drawn under **Missing screens**. In `236:3031` the Recovery tile reads “Recovery”, “No night data” and “Wear your device tonight, or check in for an estimate.” The Sleep card reads “Sleep”, “No sleep recorded” and “Add sleep”. In `238:2528` the tile reads “Recovery”, “Estimate”, “68”, “Range 61 – 75” and “From your check-in, last night and recent training.” Its banner reads “Check-in saved” and “Your estimate uses it until tomorrow morning.”

### No device · Today (morning) · `139:1231`

No-device morning. The Morning check-in banner leads into the readiness range. The Sleep card shows no recorded night and an Add sleep action. The following device card explains measured Recovery.

Use DirectionBannerRow, DirectionCard, DirectionRulerGauge and DirectionTabBar. The frame’s estimated Readiness treatment precedes the separately designed measured-Recovery fallback.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Check-in banner | 14, 164 · 365 × 58 | Pure, R20 |
| Readiness | 14, 232 · 365 × 172 | Pure, R24 |
| Readiness › Tag Estimate | 289, 13 · 58 × 20 | Cloud, R10 |
| Readiness › Ruler | 18, 90 · 329 × 20 | — |
| Readiness › Ruler › Track | 0, 7 · 329 × 6 | Cloud, R3 |
| Readiness › Ruler › Band | 171, 7 · 92 × 6 | #24a56752, R3 |
| Sleep | 14, 414 · 365 × 112 | Pure, R24 |
| Sleep › Add sleep | 213, 40 · 134 × 40 | Volt, R20 |
| Strain | 14, 536 · 365 × 76 | Pure, R24 |
| Strain › Tag From logged workouts | 224, 13 · 123 × 20 | Cloud, R10 |
| With a device | 14, 622 · 365 × 142 | Pure, R24 |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Check-in banner | «Morning check-in» | 60, 11 · 120 × 17 | 14 / 600 / Carbon |
| Check-in banner | «Three questions, about 20 seconds.» | 60, 31 · 187 × 13 | 11 / 400 / Muted |
| Readiness › Tag Estimate | «Estimate» | 8, 4 · 42 × 12 | 10 / 500 / Muted |
| Readiness | «Readiness» | 18, 14 · 75 × 18 | 15 / 600 / Carbon |
| Readiness | «Moderate to high» | 18, 46 · 193 × 29 | 24 / 600 / Carbon / track -0.36 |
| Readiness | «Low» | 18, 114 · 20 × 12 | 10 / 400 / Muted |
| Readiness | «Moderate» | 160, 114 · 46 × 12 | 10 / 400 / Muted |
| Readiness | «High» | 325, 114 · 22 × 12 | 10 / 400 / Muted |
| Readiness | «From your recent sleep and training. Check in for a number.» | 18, 138 · 336 × 15 | 12 / 400 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep › Add sleep | «Add sleep» | 36, 12 · 63 × 16 | 13 / 600 / Carbon |
| Sleep | «Nothing recorded for last night» | 18, 44 · 206 × 17 | 14 / 500 / Carbon |
| Sleep | «Add it by hand. It takes two taps.» | 18, 66 · 187 × 15 | 12 / 400 / Muted |
| Strain › Tag From logged workouts | «From logged workouts» | 8, 4 · 107 × 12 | 10 / 500 / Muted |
| Strain | «Strain» | 18, 14 · 43 × 18 | 15 / 600 / Carbon |
| Strain | «Yesterday · Strength · 55 min · effort 7» | 18, 44 · 235 × 16 | 13 / 400 / Muted |
| With a device | «A watch or ring adds» | 18, 14 · 150 × 18 | 15 / 600 / Carbon |
| With a device | «Recovery measured from HRV» | 40, 43 · 185 × 16 | 13 / 400 / Carbon |
| With a device | «Sleep stages and a sleep score» | 40, 67 · 192 × 16 | 13 / 400 / Carbon |
| With a device | «Strain from heart rate» | 40, 91 · 133 × 16 | 13 / 400 / Carbon |
| With a device | «Add a device» | 248, 116 · 82 × 16 | 13 / 600 / Carbon |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

[Notes](frames/139-1231.md) · [Design context](frames/139-1231.tsx) · [PNG](frames/139-1231.png)

### No device · Today (checked in) · `139:1468`

No-device account after checking in. The banner confirms the saved check-in, the Readiness card shows an estimate, and the Sleep card has a manually recorded example.

Use DirectionBannerRow, DirectionCard, DirectionRulerGauge and DirectionTabBar.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Banner | 14, 164 · 365 × 58 | Pure, R20 |
| Readiness | 14, 232 · 365 × 172 | Pure, R24 |
| Readiness › Tag Estimate | 289, 13 · 58 × 20 | Cloud, R10 |
| Readiness › Ruler | 18, 104 · 329 × 20 | — |
| Readiness › Ruler › Needle | 222, 1 · 4 × 18 | Carbon, R2 |
| Readiness › Ruler › Track | 0, 7 · 329 × 6 | Cloud, R3 |
| Readiness › Ruler › Band | 201, 7 · 46 × 6 | #24a56752, R3 |
| Sleep | 14, 414 · 365 × 112 | Pure, R24 |
| Sleep › Tag Entered by you | 259, 13 · 88 × 20 | Cloud, R10 |
| Strain | 14, 536 · 365 × 76 | Pure, R24 |
| Strain › Tag From logged workouts | 224, 13 · 123 × 20 | Cloud, R10 |
| Add a device | 14, 622 · 365 × 60 | Pure, R24 |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Banner | «Check-in saved» | 60, 11 · 106 × 17 | 14 / 600 / Carbon |
| Banner | «Your estimate uses it until tomorrow morning.» | 60, 31 · 236 × 13 | 11 / 400 / Muted |
| Readiness › Tag Estimate | «Estimate» | 8, 4 · 42 × 12 | 10 / 500 / Muted |
| Readiness | «Readiness» | 18, 14 · 75 × 18 | 15 / 600 / Carbon |
| Readiness | «68» | 16, 34 · 66 × 63 | 52 / 600 / Carbon / track -1.56 |
| Readiness | «Range 61 – 75» | 92, 68 · 86 × 16 | 13 / 500 / Muted |
| Readiness | «From your check-in, last night and recent training.» | 18, 138 · 283 × 15 | 12 / 400 / Muted |
| Sleep › Tag Entered by you | «Entered by you» | 8, 4 · 72 × 12 | 10 / 500 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep | «7h 40m» | 17, 38 · 106 × 36 | 30 / 600 / Carbon / track -0.9 |
| Sleep | «23:10 – 06:50 · Good» | 133, 54 · 128 × 16 | 13 / 400 / Muted |
| Sleep | «Stages and a sleep score need a device.» | 18, 84 · 229 × 15 | 12 / 400 / Muted |
| Strain › Tag From logged workouts | «From logged workouts» | 8, 4 · 107 × 12 | 10 / 500 / Muted |
| Strain | «Strain» | 18, 14 · 43 × 18 | 15 / 600 / Carbon |
| Strain | «Yesterday · Strength · 55 min · effort 7» | 18, 44 · 235 × 16 | 13 / 400 / Muted |
| Add a device | «Add a device» | 58, 11 · 94 × 18 | 15 / 500 / Carbon |
| Add a device | «For measured recovery and sleep stages» | 58, 32 · 231 × 15 | 12 / 400 / Muted |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

[Notes](frames/139-1468.md) · [Design context](frames/139-1468.tsx) · [PNG](frames/139-1468.png)

### Today · No night · `236:3031`

Connected-device Today with no night data. A Morning check-in banner appears at y=164. The 177.5 × 180 Recovery card at x=14, y=232 keeps its title and replaces the score area with a heading and instruction. Beside it Strain keeps its regular card. The Sleep card has no recorded sleep and offers Add sleep.

Use the Today DirectionBannerRow and DirectionCard. The no-reading Recovery content replaces the score instrument within the standard Recovery card footprint.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Check-in banner | 14, 164 · 365 × 58 | Pure, R20 |
| Recovery | 14, 232 · 177.5 × 180 | Pure, R24 |
| Recovery › No night | 16, 44 · 146 × 73 | — |
| Strain | 201.5, 232 · 177.5 × 180 | Pure, R24 |
| Strain › Optimal range | 16, 112 · 146 × 52 | R16, stroke #ff633447 |
| Strain › Optimal range › Dot | 48, -4 · 12 × 12 | — |
| Strain › Optimal range › Rectangle | 20, 0 · 34 × 4 | Strain, R2 |
| Sleep | 14, 422 · 365 × 96 | Pure, R24 |
| Sleep › Add sleep | 213, 42 · 134 × 40 | Volt, R20 |
| My Focus | 14, 528 · 365 × 150 | Pure, R24 |
| My Focus › HRV | 8, 58 · 349 × 48 | Cloud, R16 |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Check-in banner | «Morning check-in» | 60, 11 · 120 × 17 | 14 / 600 / Carbon |
| Check-in banner | «Three questions, about 20 seconds.» | 60, 31 · 187 × 13 | 11 / 400 / Muted |
| Recovery | «Recovery» | 16, 14 · 64 × 17 | 14 / 600 / Carbon |
| Recovery › No night | «No night data» | 0, 0 · 146 × 22 | 18 / 600 / Carbon |
| Recovery › No night | «Wear your device tonight, or check in for an estimate.» | 0, 28 · 146 × 45 | 12 / 400 / Muted |
| Strain | «Strain» | 16, 14 · 41 × 17 | 14 / 600 / Carbon |
| Strain | «of target» | 118, 17 · 45 × 13 | 11 / 400 / Muted |
| Strain | «12» | 14, 35 · 56 × 63 | 52 / 600 / #151515 / track -1.56 |
| Strain | «%» | 72, 72 · 13 × 18 | 15 / 600 / Carbon |
| Strain › Optimal range | «64 – 91%» | 43, 11 · 60 × 17 | 14 / 600 / Carbon |
| Strain › Optimal range | «OPTIMAL RANGE» | 38, 31 · 74 × 11 | 9 / 400 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep › Add sleep | «Add sleep» | 36, 12 · 63 × 16 | 13 / 600 / Carbon |
| Sleep | «No sleep recorded» | 18, 52 · 123 × 17 | 14 / 500 / Carbon |
| My Focus | «My Focus» | 18, 14 · 70 × 18 | 15 / 600 / Carbon |
| My Focus | «Based on your goals» | 18, 35 · 106 × 13 | 11 / 400 / Muted |
| My Focus › HRV | «68» | 234, 14 · 20 × 18 | 15 / 600 / Carbon |
| My Focus › HRV | «HRV» | 46, 15 · 30 × 17 | 14 / 600 / Carbon |
| My Focus › HRV | «ms» | 258, 18 · 16 × 13 | 11 / 400 / Carbon |
| My Focus › HRV | «+9%» | 280, 18 · 24 × 13 | 11 / 400 / Muted |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

[Notes](frames/236-3031.md) · [Design context](frames/236-3031.tsx) · [PNG](frames/236-3031.png)

### Today · No night · After check-in · `238:2528`

Same connected-device no-night layout after check-in. The banner changes to Check-in saved. Recovery shows the Estimate treatment and numeric range, while Sleep still says No sleep recorded.

Use DirectionBannerRow, DirectionCard, DirectionRulerGauge and DirectionTabBar. Use the Recovery card estimate treatment in the same footprint as the no-night card.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Avatar | 335, 58 · 38 × 38 | — |
| Banner | 14, 164 · 365 × 58 | Pure, R20 |
| Recovery | 14, 232 · 177.5 × 180 | Pure, R24 |
| Recovery › Tag Estimate | 108, 13 · 58 × 20 | Cloud, R10 |
| Recovery › Why | 16, 126 · 146 × 30 | — |
| Strain | 201.5, 232 · 177.5 × 180 | Pure, R24 |
| Strain › Optimal range | 16, 112 · 146 × 52 | R16, stroke #ff633447 |
| Strain › Optimal range › Dot | 48, -4 · 12 × 12 | — |
| Strain › Optimal range › Rectangle | 20, 0 · 34 × 4 | Strain, R2 |
| Sleep | 14, 422 · 365 × 96 | Pure, R24 |
| Sleep › Add sleep | 213, 42 · 134 × 40 | Volt, R20 |
| My Focus | 14, 528 · 365 × 150 | Pure, R24 |
| My Focus › HRV | 8, 58 · 349 × 48 | Cloud, R16 |
| Tab bar | 14, 776 · 363 × 62 | — |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «RYFT» | 22, 66 · 57 × 21 | 17 / 700 / Carbon / Unbounded |
| Screen | «TK» | 346, 70 · 17 × 15 | 12 / 600 / Carbon |
| Screen | «Sat, Dec 12» | 22, 100 · 70 × 16 | 13 / 400 / Muted |
| Screen | «Today» | 22, 116 · 92 × 39 | 32 / 600 / Carbon / track -0.64 |
| Banner | «Check-in saved» | 60, 11 · 106 × 17 | 14 / 600 / Carbon |
| Banner | «Your estimate uses it until tomorrow morning.» | 60, 31 · 236 × 13 | 11 / 400 / Muted |
| Recovery › Tag Estimate | «Estimate» | 8, 4 · 42 × 12 | 10 / 500 / Muted |
| Recovery | «Recovery» | 16, 14 · 64 × 17 | 14 / 600 / Carbon |
| Recovery | «68» | 14, 35 · 66 × 63 | 52 / 600 / Carbon / track -1.56 |
| Recovery | «Range 61 – 75» | 16, 102 · 86 × 16 | 13 / 500 / Muted |
| Recovery › Why | «From your check-in, last night and recent training.» | 0, 0 · 146 × 30 | 12 / 400 / Muted |
| Strain | «Strain» | 16, 14 · 41 × 17 | 14 / 600 / Carbon |
| Strain | «of target» | 118, 17 · 45 × 13 | 11 / 400 / Muted |
| Strain | «12» | 14, 35 · 56 × 63 | 52 / 600 / #151515 / track -1.56 |
| Strain | «%» | 72, 72 · 13 × 18 | 15 / 600 / Carbon |
| Strain › Optimal range | «64 – 91%» | 43, 11 · 60 × 17 | 14 / 600 / Carbon |
| Strain › Optimal range | «OPTIMAL RANGE» | 38, 31 · 74 × 11 | 9 / 400 / Muted |
| Sleep | «Sleep» | 18, 14 · 41 × 18 | 15 / 600 / Carbon |
| Sleep › Add sleep | «Add sleep» | 36, 12 · 63 × 16 | 13 / 600 / Carbon |
| Sleep | «No sleep recorded» | 18, 52 · 123 × 17 | 14 / 500 / Carbon |
| My Focus | «My Focus» | 18, 14 · 70 × 18 | 15 / 600 / Carbon |
| My Focus | «Based on your goals» | 18, 35 · 106 × 13 | 11 / 400 / Muted |
| My Focus › HRV | «68» | 234, 14 · 20 × 18 | 15 / 600 / Carbon |
| My Focus › HRV | «HRV» | 46, 15 · 30 × 17 | 14 / 600 / Carbon |
| My Focus › HRV | «ms» | 258, 18 · 16 × 13 | 11 / 400 / Carbon |
| My Focus › HRV | «+9%» | 280, 18 · 24 × 13 | 11 / 400 / Muted |
| Tab bar | «Today» | 39 center, 36 · — × — | 11 / 600 / Carbon |
| Tab bar | «Train» | 111.5 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Fuel» | 183 center, 36 · — × — | 11 / 500 / Carbon |
| Tab bar | «Health» | 255 center, 36 · — × — | 11 / 500 / Carbon |

[Notes](frames/238-2528.md) · [Design context](frames/238-2528.tsx) · [PNG](frames/238-2528.png)

## Train, Profile, Muscle groups, Select activity and Quick Add interactions

Seven existing captures were reused. Three captures were added in this read.

### Train · `116:770`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Avatar `116:781` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Today `116:947` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Strain performance `116:967` | ON_CLICK | NAVIGATE_TO | Train · Load `133:956` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Hit Today `140:1335` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `140:1337` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `140:1338` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `140:1342` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Interaction data](frames/116-770.interactions.md)

### Train (DE) · `148:1774`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Avatar `148:1785` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Today `148:1820` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Strain performance `148:1840` | ON_CLICK | NAVIGATE_TO | Train · Load `133:956` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Hit Today `148:1858` | ON_CLICK | NAVIGATE_TO | Today (DE) `148:1649` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `148:1860` | ON_CLICK | NAVIGATE_TO | Fuel (DE) `148:1864` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `148:1861` | ON_CLICK | NAVIGATE_TO | Health (DE) `148:1958` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `148:1862` | ON_CLICK | NAVIGATE_TO | Quick Add (DE) `148:2092` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Interaction data](frames/148-1774.interactions.md)

### Train · Load · `133:956`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Calendar `133:967` | ON_CLICK | NAVIGATE_TO | Train `116:770` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |
| Muscular load `133:994` | ON_CLICK | NAVIGATE_TO | Muscle groups `133:1101` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Muscle freshness `133:1057` | ON_CLICK | NAVIGATE_TO | Muscle groups `133:1101` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Hit Today `140:1382` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Train `140:1383` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `140:1384` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `140:1385` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `140:1390` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Interaction data](frames/133-956.interactions.md)

### Train · Loading · `137:1205`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Train · Loading `137:1205` | AFTER_DELAY delay=1600 ms | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 300 ms | EASE_OUT |
| Avatar `137:1216` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Today `137:1251` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | MOVE_IN | TOP | 280 ms | EASE_OUT |
| Strain performance `137:1271` | ON_CLICK | NAVIGATE_TO | Train · Load `133:956` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Hit Today `140:1432` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Train `140:1433` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `140:1434` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `140:1435` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `140:1440` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Interaction data](frames/137-1205.interactions.md)

### Train · Load · Loading · `144:1690`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Train · Load · Loading `144:1690` | AFTER_DELAY delay=1600 ms | NAVIGATE_TO | Train · Load `133:956` | DISSOLVE | — | 300 ms | EASE_OUT |
| Calendar `144:1700` | ON_CLICK | NAVIGATE_TO | Train `116:770` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |
| Hit Today `144:3545` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Train `144:3547` | ON_CLICK | NAVIGATE_TO | Train `116:770` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Fuel `144:3549` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Health `144:3551` | ON_CLICK | NAVIGATE_TO | Health `116:1295` | DISSOLVE | — | 280 ms | EASE_OUT |
| Hit Quick Add `144:3553` | ON_CLICK | NAVIGATE_TO | Quick Add `125:483` | MOVE_IN | TOP | 280 ms | EASE_OUT |

[Interaction data](frames/144-1690.interactions.md)

### Profile · Training · `138:1338`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `138:1349` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |

[Interaction data](frames/138-1338.interactions.md)

### Profile · Journal · `138:1374`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Back `138:1385` | ON_CLICK | NAVIGATE_TO | Profile `134:1268` | SLIDE_IN | RIGHT | 280 ms | EASE_OUT |

[Interaction data](frames/138-1374.interactions.md)

### Muscle groups · `133:1101`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `133:1112` | ON_CLICK | NAVIGATE_TO | Train · Load `133:956` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |

[Interaction data](frames/133-1101.interactions.md)

### Select activity · `133:1278`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `133:1289` | ON_CLICK | NAVIGATE_TO | Today `116:494` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |
| Most frequent `133:1306` | ON_CLICK | NAVIGATE_TO | Effort `133:1415` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |

[Interaction data](frames/133-1278.interactions.md)

### Quick Add · `125:483`

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Dim `125:678` | ON_CLICK | NAVIGATE_TO | Today `116:494` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |
| Quick Add sheet › Close `125:683` | ON_CLICK | NAVIGATE_TO | Today `116:494` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |
| Quick Add sheet › Start workout `131:500` | ON_CLICK | NAVIGATE_TO | Select activity `133:1278` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Quick Add sheet › Add activity `131:506` | ON_CLICK | NAVIGATE_TO | Select activity `133:1278` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |
| Quick Add sheet › Log meal `131:513` | ON_CLICK | NAVIGATE_TO | Fuel `116:1024` | DISSOLVE | — | 280 ms | EASE_OUT |
| Quick Add sheet › Add sleep `131:534` | ON_CLICK | NAVIGATE_TO | No device · Add sleep `139:1376` | SLIDE_IN | LEFT | 280 ms | EASE_OUT |

[Interaction data](frames/125-483.interactions.md)

## Prototype gaps

- Workout strength, rest, finish, summary, start, empty, keypad and sync variants are present. The main Strength frame wires minimise, more, rest and finish. The set fields, completion circles, Add set, the exercise-level ellipsis and next-exercise row have no authored reactions there. The keypad has visual keys without corresponding prototype reactions, and the timer adjustment buttons have no individual reaction. Round five wires Pause in Timed activity to the paused variant, with Resume returning to the active workout.
- Quick Add’s Start workout opens Select activity. The older Select activity frame exposes only Close and Most frequent; the additional Start frame contains the plan/repeat/empty choices and the two specific activity targets. The Figma reactions do not link the older picker to that Start frame. Finish shows a close icon without a separate authored reaction in the populated case.
- Journal entry links Close, Choose habits, Save and Skip today. Round five adds the date picker, earlier day, two offline states and a failed-save state. The time, count and binary controls have no individual reactions in the captured Journal entry. Save currently lands on the illustrated effects overview, whose sample prompt still says “Not answered yet”. Habit management has add, limit and delete states. Profile Journal’s captured prototype exposes Back only.

## Missing screens · `226:2126`

All seven round-five frames below are direct children of Missing screens on RYFT · Direction (C158). All belong to Package C.

| Node | Frame | Package |
| --- | --- | --- |
| `248:3035` | Workout · Timed activity · Paused | C |
| `248:3119` | Add sleep · On this iPhone | C |
| `248:3213` | Journal · Day | C |
| `248:3343` | Journal · Day · Earlier day | C |
| `248:3428` | Journal · Offline | C |
| `248:3509` | Journal · Offline · Day not loaded | C |
| `248:3593` | Journal · Couldn't save | C |

The existing reads with `226-*` frame IDs cover six earlier Package C screens. [Workout · Start `226:2127`](frames/226-2127.md) · [Workout · Empty `226:2298`](frames/226-2298.md) · [Workout · Empty · Finish `226:2415`](frames/226-2415.md) · [Workout · More `226:2535`](frames/226-2535.md) · [Workout · Keypad `226:2726`](frames/226-2726.md) · [Workout · All sets done `226:2863`](frames/226-2863.md)

The current base prototypes link Pause `176:2195` to the paused workout with DISSOLVE, 200 ms, EASE_OUT (C162), and Day `178:2004` to Choose a day with MOVE_IN, TOP, 300 ms, EASE_OUT (C163).

### Workout · Timed activity · Paused · `248:3035`

A paused outdoor run. The elapsed time stays at 32:10 and the distance, pace, heart-rate chart, energy and steps remain visible. Resume and Finish share the split footer.

Use DirectionCircleButton, DirectionMetricTile and DirectionCard with the existing workout layout. Apply the opacity to the elapsed time alone and use the secondary action for Resume.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Minimise | 16, 54 · 40 × 40 | #ffffffb8, R20, stroke 1 #ffffffe6, blur 12 |
| More | 337, 54 · 40 × 40 | Glass circle, R20 |
| Distance | 14, 204 · 178 × 76 | Pure, R24 |
| Pace | 201, 204 · 178 × 76 | Pure, R24 |
| Heart rate card | 14, 290 · 365 × 196 | Pure, R24 |
| Heart rate card › Pill Zone 3 | 276, 12 · 73 × 24 | Cloud, R12 |
| Heart rate card › Pill Zone 3 › Dot | 10, 9 · 6 × 6 | — |
| Heart rate card › Trend | 160, 44 · 187 × 48 | — |
| Heart rate card › Zone 1 | 18, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 2 | 85, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 3 | 152, 116 · 61 × 10 | Strain, R5 |
| Heart rate card › Zone 4 | 219, 116 · 61 × 10 | Cloud, R5 |
| Heart rate card › Zone 5 | 286, 116 · 61 × 10 | Cloud, R5 |
| Active energy | 14, 496 · 178 × 76 | Pure, R24 |
| Steps | 201, 496 · 178 × 76 | Pure, R24 |
| Resume button | 16, 714 · 172 × 56 | Pure, R28, stroke 1 Hairline |
| Finish button | 205, 714 · 172 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Outdoor run» | 150, 64 · 94 × 19 | 16 / 600 / Carbon |
| Screen | «32:10» | 129, 106 · 135 × 63 | 52 / 600 / Carbon / track -1.56 / 40% opacity |
| Screen | «Paused» | 174, 170 · 46 × 16 | 13 / 400 / Carbon |
| Distance | «Distance» | 38, 11 · 56 × 16 | 13 / 600 / Carbon |
| Distance | «5.02» | 14, 39 · 39 × 22 | 18 / 600 / Carbon |
| Distance | «km» | 56, 46 · 16 × 13 | 11 / 400 / Muted |
| Pace | «Pace» | 38, 11 · 31 × 16 | 13 / 600 / Carbon |
| Pace | «6:24» | 14, 39 · 40 × 22 | 18 / 600 / Carbon |
| Pace | «/km» | 57, 46 · 20 × 13 | 11 / 400 / Muted |
| Heart rate card › Pill Zone 3 | «Zone 3» | 22, 4.5 · 41 × 15 | 12 / 500 / Carbon |
| Heart rate card | «Heart rate» | 18, 14 · 74 × 18 | 15 / 600 / Carbon |
| Heart rate card | «148» | 16, 38 · 77 × 53 | 44 / 600 / Carbon / track -1.32 |
| Heart rate card | «bpm» | 98, 66 · 33 × 18 | 15 / 600 / Carbon |
| Heart rate card | «1» | 46, 132 · 5 × 12 | 10 / 500 / Muted |
| Heart rate card | «2» | 112, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «3» | 179, 132 · 7 × 12 | 10 / 500 / Carbon |
| Heart rate card | «4» | 246, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «5» | 313, 132 · 7 × 12 | 10 / 500 / Muted |
| Heart rate card | «12 min in zone 3» | 18, 162 · 92 × 15 | 12 / 400 / Muted |
| Active energy | «Active energy» | 38, 11 · 88 × 16 | 13 / 600 / Carbon |
| Active energy | «312» | 14, 39 · 32 × 22 | 18 / 600 / Carbon |
| Active energy | «kcal» | 49, 46 · 21 × 13 | 11 / 400 / Muted |
| Steps | «Steps» | 38, 11 · 37 × 16 | 13 / 600 / Carbon |
| Steps | «4,180» | 14, 39 · 48 × 22 | 18 / 600 / Carbon |
| Resume button | «Resume» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |
| Finish button | «Finish» | 0, 19 · 172 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Resume button `248:3105` | ON_CLICK | NAVIGATE_TO | Workout · Timed activity `176:2118` | DISSOLVE | — | 200 ms | EASE_OUT |
| Finish button `248:3107` | ON_CLICK | NAVIGATE_TO | Workout · Finish `176:2200` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/248-3035.md) · [Design context](frames/248-3035.tsx) · [PNG](frames/248-3035.png) · [Prototype data](frames/248-3035.interactions.md)

### Add sleep · On this iPhone · `248:3119`

The Add sleep editor adds a local-storage explanation immediately below the dial instructions. The dial shows 7h 40m between 23:10 Friday and 06:50 Saturday, with Good selected. The footer keeps Save sleep in Volt.

Use the existing sleep dial, metric tiles, quality chips and DirectionPrimaryButton. Stack the two notes in the caption style with 6 pt spacing.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Dial | 14, 104 · 365 × 308 | Pure, R24 |
| Dial › Sleep dial | 52.5, 24 · 260 × 260 | — |
| Dial › Sleep dial › Track | 0, 0 · 260 × 260 | — |
| Dial › Sleep dial › Asleep | 0, 0 · 260 × 260 | — |
| Dial › Sleep dial › Ticks | 0, 0 · 260 × 260 | — |
| Dial › Sleep dial › Handle Bedtime | 90.10944366455078, 2.725959062576294 · 30 × 30 | — |
| Dial › Sleep dial › Handle Wake | 227.2740478515625, 139.8905487060547 · 30 × 30 | — |
| Bedtime | 14, 422 · 178 × 76 | Pure, R24 |
| Wake | 202, 422 · 178 × 76 | Pure, R24 |
| Chip Poor | 16, 552 · 60 × 40 | Pure, R20, stroke 1 Hairline |
| Chip OK | 84, 552 · 49 × 40 | Pure, R20, stroke 1 Hairline |
| Chip Good | 141, 552 · 65 × 40 | Carbon, R20 |
| Chip Great | 214, 552 · 65 × 40 | Pure, R20, stroke 1 Hairline |
| Notes | 22, 610 · 349 × 36 | — |
| CTA | 16, 762 · 361 × 56 | — |
| CTA › Button | 0, 0 · 361 × 56 | Volt, R28 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Add sleep» | 158, 64 · 78 × 19 | 16 / 600 / Carbon |
| Dial › Sleep dial | «00» | 123, 50 · 15 × 13 | 11 / 500 / Muted |
| Dial › Sleep dial | «7h 40m» | 77, 104 · 106 × 36 | 30 / 600 / Carbon / track -0.9 |
| Dial › Sleep dial | «18» | 50, 124 · 13 × 13 | 11 / 500 / Muted |
| Dial › Sleep dial | «06» | 197, 124 · 15 × 13 | 11 / 500 / Muted |
| Dial › Sleep dial | «asleep» | 111, 142 · 38 × 15 | 12 / 400 / Muted |
| Dial › Sleep dial | «12» | 124, 198 · 12 × 13 | 11 / 500 / Muted |
| Bedtime | «Bedtime» | 38, 11 · 53 × 16 | 13 / 600 / Carbon |
| Bedtime | «23:10» | 14, 39 · 49 × 22 | 18 / 600 / Carbon |
| Bedtime | «Fri» | 150, 46 · 14 × 13 | 11 / 500 / Muted |
| Wake | «Wake» | 38, 11 · 35 × 16 | 13 / 600 / Carbon |
| Wake | «06:50» | 14, 39 · 53 × 22 | 18 / 600 / Carbon |
| Wake | «Sat» | 146, 46 · 18 × 13 | 11 / 500 / Muted |
| Screen | «How was it?» | 22, 520 · 88 × 18 | 15 / 600 / Carbon |
| Chip Poor | «Poor» | 14, 12 · 32 × 17 | 14 / 500 / Carbon |
| Chip OK | «OK» | 14, 12 · 21 × 17 | 14 / 500 / Carbon |
| Chip Good | «Good» | 14, 12 · 37 × 17 | 14 / 500 / Pure |
| Chip Great | «Great» | 14, 12 · 37 × 17 | 14 / 500 / Carbon |
| Notes | «Drag the handles or tap a time to type it.» | 0, 0 · 349 × 15 | 12 / 400 / Muted |
| Notes | «This night stays on this iPhone and isn’t synced.» | 0, 21 · 349 × 15 | 12 / 400 / Muted |
| CTA › Button | «Save sleep» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3129` | ON_CLICK | NAVIGATE_TO | No device · Today (morning) `139:1231` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |
| CTA («Save sleep») `248:3202` | ON_CLICK | NAVIGATE_TO | No device · Today (checked in) `139:1468` | MOVE_OUT | BOTTOM | 280 ms | EASE_OUT |

[Notes](frames/248-3119.md) · [Design context](frames/248-3119.tsx) · [PNG](frames/248-3119.png) · [Prototype data](frames/248-3119.interactions.md)

### Journal · Day · `248:3213`

The Choose a day sheet overlays the Journal entry. It shows seven dates, beginning with Friday, Dec 11, and marks the selected Friday with a check. Only Friday and Thursday have authored row reactions. The dim layer and sheet header both dismiss to Journal.

Use DirectionEffect.sheet, a grabber, a close control, and a Pure list card with Hairline separators. Keep the status chrome above the dim. The underlying Journal entry is visually modal while the sheet is open.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Dim | 0, 0 · 393 × 852 | #1515155c |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 143 × 36 | Pure, R18, stroke 1 Hairline |
| Day › Icon/calendar | 15, 10 · 16 × 16 | Calendar glyph |
| Day › Icon/down | 112, 10 · 16 × 16 | Down chevron |
| Habits | 14, 250 · 365 × 336 | Pure, R24 |
| Habits › Yes or no | 245, 12 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 55 · 333 × 1 | Hairline |
| Habits › Less | 245, 68 · 32 × 32 | Cloud, R16 |
| Habits › More | 317, 68 · 32 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 111 · 333 × 1 | Hairline |
| Habits › Time | 277, 124 · 72 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 167 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 180 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 223 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 236 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 279 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 292 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Day sheet | 0, 336 · 393 × 516 | #f2f2f4f0, TL R34, TR R34, blur 15, shadow (0, −10), blur 36, #14141f29 |
| Day sheet › Sheet header | 0, 0 · 393 × 76 | — |
| Day sheet › Sheet header › Grabber | 178.5, 8 · 36 × 5 | #1515152e, R2.5 |
| Day sheet › Sheet header › Close | 335, 28 · 36 × 36 | Pure circle, R18 |
| Day sheet › Sheet header › Icon/x | 343, 36 · 20 × 20 | Carbon X |
| Day sheet › Content | 16, 28 · 361 × 454 | — |
| Day sheet › Content › Title | 0, 0 · 361 × 37 | — |
| Day sheet › Content › Days | 0, 49 · 361 × 405 | Pure, R24 |
| Day sheet › Content › Days › Day row | 0, 0 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 297 × 35 | — |
| Day sheet › Content › Days › Day row › Icon/check | 325, 18.5 · 20 × 20 | Carbon check, selected Friday |
| Day sheet › Content › Days › Hairline | 0, 57 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 58 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Day sheet › Content › Days › Hairline | 0, 115 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 116 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Day sheet › Content › Days › Hairline | 0, 173 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 174 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Day sheet › Content › Days › Hairline | 0, 231 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 232 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Day sheet › Content › Days › Hairline | 0, 289 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 290 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Day sheet › Content › Days › Hairline | 0, 347 · 361 × 1 | Hairline |
| Day sheet › Content › Days › Day row | 0, 348 · 361 × 57 | — |
| Day sheet › Content › Days › Day row › Text | 16, 11 · 329 × 35 | — |
| Choose habits | 22, 600 · 119 × 17 | — |
| Button/Primary | 16, 714 · 361 × 56 | — |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was yesterday?» | 22, 106 · 270 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Fri, Dec 11» | 37, 9.5 · 69 × 17 | 14 / 600 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Alcohol» | 16, 19 · 54 × 18 | 15 / 500 / Carbon |
| Habits | «Caffeine» | 16, 75 · 61 × 18 | 15 / 500 / Carbon |
| Habits | «2» | 292, 75 · 10 × 18 | 15 / 600 / Carbon |
| Habits › Time | «14:30» | 17, 8 · 39 × 17 | 14 / 600 / Carbon |
| Habits | «Last caffeine» | 16, 131 · 93 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Late meal» | 16, 187 · 70 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Stress» | 16, 243 · 46 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Screen before bed» | 16, 299 · 133 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Title | «Choose a day» | 6, 0 · 297 × 29 | 24 / 600 / Carbon / track -0.36 |
| Day sheet › Content › Days › Day row › Text | «Fri, Dec 11» | 0, 0 · 297 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Yesterday · Not answered yet» | 0, 20 · 297 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Thu, Dec 10» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Answered» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Wed, Dec 9» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Answered» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Tue, Dec 8» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Not answered yet» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Mon, Dec 7» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Answered» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Sun, Dec 6» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Answered» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Day sheet › Content › Days › Day row › Text | «Sat, Dec 5» | 0, 0 · 329 × 18 | 15 / 500 / Carbon |
| Day sheet › Content › Days › Day row › Text | «Answered» | 0, 20 · 329 × 15 | 12 / 400 / Muted |
| Choose habits | «Choose habits» | 22, 0 · 97 × 17 | 14 / 500 / Carbon |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3223` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Choose habits `248:3273` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Save») `248:3280` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `248:3281` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Dim `248:3292` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 200 ms | EASE_OUT |
| Day sheet › Content › Days › Day row («Fri, Dec 11») `248:3306` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 200 ms | EASE_OUT |
| Day sheet › Content › Days › Day row («Thu, Dec 10») `248:3314` | ON_CLICK | NAVIGATE_TO | Journal · Day · Earlier day `248:3343` | DISSOLVE | — | 200 ms | EASE_OUT |
| Day sheet › Sheet header `248:3295` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/248-3213.md) · [Design context](frames/248-3213.tsx) · [PNG](frames/248-3213.png) · [Prototype data](frames/248-3213.interactions.md)

### Journal · Day · Earlier day · `248:3343`

The Journal shows Thursday, Dec 10 in the day chip and asks How was Thursday? The illustrated habit answers and the Save and Skip today footer use the base layout. The chip reopens Choose a day.

Reuse the Journal entry components and let the day chip size to its copy. Keep the calendar leading and down chevron trailing.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 154 × 36 | Pure, R18, stroke 1 Hairline |
| Day › Icon/calendar | 15, 10 · 16 × 16 | Calendar glyph |
| Day › Icon/down | 123, 10 · 16 × 16 | Down chevron |
| Habits | 14, 250 · 365 × 336 | Pure, R24 |
| Habits › Yes or no | 245, 12 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 55 · 333 × 1 | Hairline |
| Habits › Less | 245, 68 · 32 × 32 | Cloud, R16 |
| Habits › More | 317, 68 · 32 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 111 · 333 × 1 | Hairline |
| Habits › Time | 277, 124 · 72 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 167 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 180 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 223 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 236 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 279 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 292 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Choose habits | 22, 600 · 119 × 17 | — |
| Button/Primary | 16, 714 · 361 × 56 | — |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was Thursday?» | 22, 106 · 265 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Thu, Dec 10» | 37, 9.5 · 80 × 17 | 14 / 600 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Alcohol» | 16, 19 · 54 × 18 | 15 / 500 / Carbon |
| Habits | «Caffeine» | 16, 75 · 61 × 18 | 15 / 500 / Carbon |
| Habits | «2» | 292, 75 · 10 × 18 | 15 / 600 / Carbon |
| Habits › Time | «14:30» | 17, 8 · 39 × 17 | 14 / 600 / Carbon |
| Habits | «Last caffeine» | 16, 131 · 93 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Late meal» | 16, 187 · 70 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Stress» | 16, 243 · 46 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Screen before bed» | 16, 299 · 133 × 18 | 15 / 500 / Carbon |
| Choose habits | «Choose habits» | 22, 0 · 97 × 17 | 14 / 500 / Carbon |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3353` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Day `248:3357` | ON_CLICK | NAVIGATE_TO | Journal · Day `248:3213` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Choose habits `248:3403` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Save») `248:3410` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `248:3411` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/248-3343.md) · [Design context](frames/248-3343.tsx) · [PNG](frames/248-3343.png) · [Prototype data](frames/248-3343.interactions.md)

### Journal · Offline · `248:3428`

The cached Journal day shows the full habits card offline. A single Muted notice follows Choose habits and the Save control is visibly disabled. Skip today stays at its normal contrast.

Use the Journal entry and caption components. Apply 40% opacity to the complete primary button for the illustrated disabled state. The exported prototype still wires that button to the effects screen.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 143 × 36 | Pure, R18, stroke 1 Hairline |
| Day › Icon/calendar | 15, 10 · 16 × 16 | Calendar glyph |
| Day › Icon/down | 112, 10 · 16 × 16 | Down chevron |
| Habits | 14, 250 · 365 × 336 | Pure, R24 |
| Habits › Yes or no | 245, 12 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 55 · 333 × 1 | Hairline |
| Habits › Less | 245, 68 · 32 × 32 | Cloud, R16 |
| Habits › More | 317, 68 · 32 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 111 · 333 × 1 | Hairline |
| Habits › Time | 277, 124 · 72 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 167 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 180 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 223 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 236 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 279 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 292 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Choose habits | 22, 600 · 119 × 17 | — |
| Notice | 22, 628 · 349 × 15 | — |
| Button/Primary | 16, 714 · 361 × 56 | 40% layer opacity (visually disabled) |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was yesterday?» | 22, 106 · 270 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Fri, Dec 11» | 37, 9.5 · 69 × 17 | 14 / 600 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Alcohol» | 16, 19 · 54 × 18 | 15 / 500 / Carbon |
| Habits | «Caffeine» | 16, 75 · 61 × 18 | 15 / 500 / Carbon |
| Habits | «2» | 292, 75 · 10 × 18 | 15 / 600 / Carbon |
| Habits › Time | «14:30» | 17, 8 · 39 × 17 | 14 / 600 / Carbon |
| Habits | «Last caffeine» | 16, 131 · 93 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Late meal» | 16, 187 · 70 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Stress» | 16, 243 · 46 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Screen before bed» | 16, 299 · 133 × 18 | 15 / 500 / Carbon |
| Choose habits | «Choose habits» | 22, 0 · 97 × 17 | 14 / 500 / Carbon |
| Notice | «Offline. You can save once you’re back online.» | 0, 0 · 349 × 15 | 12 / 400 / Muted |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon / 40% button opacity |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3438` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Day `248:3442` | ON_CLICK | NAVIGATE_TO | Journal · Day `248:3213` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Choose habits `248:3488` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Save») `248:3495` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `248:3496` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |

[Notes](frames/248-3428.md) · [Design context](frames/248-3428.tsx) · [PNG](frames/248-3428.png) · [Prototype data](frames/248-3428.interactions.md)

### Journal · Offline · Day not loaded · `248:3509`

The selected Journal day has no cached habit rows. A notice and quiet Try again action occupy the top of the content area. Save is visibly disabled, and the date chip and Skip today stay available.

Use the Journal entry header and footer with a caption and DirectionQuietButton in place of the habits. Apply 40% opacity to the complete primary button. The exported prototype still wires Save to the effects screen.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 143 × 36 | Pure, R18, stroke 1 Hairline |
| Day › Icon/calendar | 15, 10 · 16 × 16 | Calendar glyph |
| Day › Icon/down | 112, 10 · 16 × 16 | Down chevron |
| Notice | 22, 250 · 349 × 63 | — |
| Notice › Button/Quiet | 0, 19 · 349 × 44 | R22 |
| Button/Primary | 16, 714 · 361 × 56 | 40% layer opacity (visually disabled) |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was yesterday?» | 22, 106 · 270 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Fri, Dec 11» | 37, 9.5 · 69 × 17 | 14 / 600 / Carbon |
| Notice | «This journal day isn’t on this iPhone yet.» | 0, 0 · 349 × 15 | 12 / 400 / Muted |
| Notice › Button/Quiet | «Try again» | 141, 13 · 67 × 18 | 15 / 500 / Muted |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon / 40% button opacity |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3519` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Day `248:3523` | ON_CLICK | NAVIGATE_TO | Journal · Day `248:3213` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Button/Primary («Save») `248:3576` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `248:3577` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Notice › Button/Quiet («Try again») `248:3590` | ON_CLICK | NAVIGATE_TO | Journal `178:1985` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/248-3509.md) · [Design context](frames/248-3509.tsx) · [PNG](frames/248-3509.png) · [Prototype data](frames/248-3509.interactions.md)

### Journal · Couldn't save · `248:3593`

The Journal retains the sample answers after a failed save. A Muted message and quiet Try again action follow Choose habits. The regular Volt Save action and Skip today remain visible.

Use the Journal entry and a caption with DirectionQuietButton. In the prototype, Try again leads to Habits and effects and Save keeps its inherited reaction.

**Layout and surfaces**

| Layer path | x, y · w × h | Fill, radius, stroke |
| --- | --- | --- |
| Close | 16, 54 · 40 × 40 | Glass circle, R20 |
| Day | 14, 202 · 143 × 36 | Pure, R18, stroke 1 Hairline |
| Day › Icon/calendar | 15, 10 · 16 × 16 | Calendar glyph |
| Day › Icon/down | 112, 10 · 16 × 16 | Down chevron |
| Habits | 14, 250 · 365 × 336 | Pure, R24 |
| Habits › Yes or no | 245, 12 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 55 · 333 × 1 | Hairline |
| Habits › Less | 245, 68 · 32 × 32 | Cloud, R16 |
| Habits › More | 317, 68 · 32 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 111 · 333 × 1 | Hairline |
| Habits › Time | 277, 124 · 72 × 32 | Cloud, R16 |
| Habits › Hairline | 16, 167 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 180 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 223 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 236 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 53, 3 · 48 × 26 | Pure, R13 |
| Habits › Hairline | 16, 279 · 333 × 1 | Hairline |
| Habits › Yes or no | 245, 292 · 104 × 32 | Cloud, R16 |
| Habits › Yes or no › Active | 3, 3 · 48 × 26 | Pure, R13 |
| Choose habits | 22, 600 · 119 × 17 | — |
| Notice | 22, 626 · 349 × 59 | — |
| Notice › Button/Quiet | 0, 15 · 349 × 44 | R22 |
| Button/Primary | 16, 714 · 361 × 56 | — |
| Button/Primary › Button | 0, 0 · 361 × 56 | Volt, R28 |
| Button/Quiet | 16, 774 · 361 × 44 | — |
| Button/Quiet › Button | 0, 0 · 361 × 44 | R22 |

**Visible copy and type**

| Parent | Verbatim text | x, y · w × h | Size / weight / ink / overrides / other font |
| --- | --- | --- | --- |
| Screen | «9:41» | 36, 20 · 33 × 19 | 16 / 600 / Carbon / track -0.128 |
| Screen | «Journal» | 168, 64 · 58 × 19 | 16 / 600 / Carbon |
| Screen | «How was yesterday?» | 22, 106 · 270 × 34 | 28 / 600 / Carbon / line 34 / track -0.56 |
| Screen | «Your answers show what changes your mornings.» | 22, 146 · 345 × 44 | 15 / 400 / Muted / line 22 |
| Day | «Fri, Dec 11» | 37, 9.5 · 69 × 17 | 14 / 600 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Alcohol» | 16, 19 · 54 × 18 | 15 / 500 / Carbon |
| Habits | «Caffeine» | 16, 75 · 61 × 18 | 15 / 500 / Carbon |
| Habits | «2» | 292, 75 · 10 × 18 | 15 / 600 / Carbon |
| Habits › Time | «14:30» | 17, 8 · 39 × 17 | 14 / 600 / Carbon |
| Habits | «Last caffeine» | 16, 131 · 93 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Late meal» | 16, 187 · 70 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 500 / Muted |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 600 / Carbon |
| Habits | «Stress» | 16, 243 · 46 × 18 | 15 / 500 / Carbon |
| Habits › Yes or no | «No» | 18, 8 · 18 × 16 | 13 / 600 / Carbon |
| Habits › Yes or no | «Yes» | 66, 8 · 23 × 16 | 13 / 500 / Muted |
| Habits | «Screen before bed» | 16, 299 · 133 × 18 | 15 / 500 / Carbon |
| Choose habits | «Choose habits» | 22, 0 · 97 × 17 | 14 / 500 / Carbon |
| Notice | «Couldn’t save your answers. Try again.» | 0, 0 · 349 × 15 | 12 / 400 / Muted |
| Notice › Button/Quiet | «Try again» | 141, 13 · 67 × 18 | 15 / 500 / Muted |
| Button/Primary › Button | «Save» | 180.5 center, 19 · 361 × 19 | 16 / 600 / Carbon |
| Button/Quiet › Button | «Skip today» | 180.5 center, 13 · 361 × 18 | 15 / 500 / Muted |

**Prototype**

| Source | Trigger | Action | Destination | Transition | Direction | Duration | Easing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Close `248:3603` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Day `248:3607` | ON_CLICK | NAVIGATE_TO | Journal · Day `248:3213` | MOVE_IN | TOP | 300 ms | EASE_OUT |
| Choose habits `248:3653` | ON_CLICK | NAVIGATE_TO | Profile · Journal `138:1374` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Primary («Save») `248:3660` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 280 ms | EASE_OUT |
| Button/Quiet («Skip today») `248:3661` | ON_CLICK | NAVIGATE_TO | Today `116:494` | DISSOLVE | — | 280 ms | EASE_OUT |
| Notice › Button/Quiet («Try again») `248:3674` | ON_CLICK | NAVIGATE_TO | Journal · Habits and effects `178:2064` | DISSOLVE | — | 200 ms | EASE_OUT |

[Notes](frames/248-3593.md) · [Design context](frames/248-3593.tsx) · [PNG](frames/248-3593.png) · [Prototype data](frames/248-3593.interactions.md)
