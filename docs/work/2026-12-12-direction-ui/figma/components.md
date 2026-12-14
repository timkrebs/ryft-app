# Component index

The six sets contain 31 variants. The other 25 rows are standalone masters. Together they account for all 56 components in [handover §4](../handover.md#4-components). Sizes describe the whole set or standalone master.

The [page XML](discovery/components-page.xml) spans (0, 0) to (3096, 3913). Call #8 requested a maximum dimension of 11,739 px (3 × 3913, below the 16,384 px cap). Figma reported an original and returned raster of 3114 × 3909 px, giving a scale of 1×. The table gives logical crop rectangles in page pixels, ordered x, y, width, height. The PNG download failed at DNS resolution. Figma’s screenshot metadata does not specify the render origin. The exact translation from page coordinates to raster coordinates therefore remains unverified.

| Slug | Figma name | Node | Size (pt) | Variants | Page rectangle (px) | SwiftUI (§4) | Files |
|---|---|---|---|---|---|---|---|
| tab-bar | Tab bar | `131:617` | 1564 × 102 | 4 · Active = Today, Train, Fuel, Health | 0, 44, 1564, 102 | `RyftTabBar` | [TSX](components/tab-bar.tsx) · [MD](components/tab-bar.md) |
| circle-button | Circle button | `131:678` | 528 × 80 | 8 · Icon = Back, Close, More, Plus, Share, Calendar, Info, Settings | 0, 618, 528, 80 | `CircleButton` | [TSX](components/circle-button.tsx) · [MD](components/circle-button.md) |
| progress | Progress | `131:722` | 1144 × 44 | 6 · Step = 1, 2, 3, 4, 5, 6 | 0, 798, 1144, 44 | `OnboardingProgress` | [TSX](components/progress.tsx) · [MD](components/progress.md) |
| toggle | Toggle | `131:730` | 166 × 71 | 2 · State = On, Off | 0, 942, 166, 71 | system `Toggle` | [TSX](components/toggle.tsx) · [MD](components/toggle.md) |
| select-row | Select row | `131:780` | 3096 × 108 | 8 · Kind = Radio, Check · Selected = No, Yes · Lines = 1, 2 | 0, 1113, 3096, 108 | `SelectRow` | [TSX](components/select-row.tsx) · [MD](components/select-row.md) |
| chip | Chip | `131:797` | 284 × 72 | 3 · State = Default, Active, Dot | 0, 1481, 284, 72 | `FilterChip` | [TSX](components/chip.tsx) · [MD](components/chip.md) |
| button-primary | Button/Primary | `131:619` | 361 × 56 | Standalone | 0, 246, 361, 56 | `PrimaryButton` | [TSX](components/button-primary.tsx) · [MD](components/button-primary.md) |
| button-secondary | Button/Secondary | `131:622` | 361 × 56 | Standalone | 0, 322, 361, 56 | `SecondaryButton` | [TSX](components/button-secondary.tsx) · [MD](components/button-secondary.md) |
| button-dark | Button/Dark | `131:625` | 361 × 56 | Standalone | 0, 398, 361, 56 | system `SignInWithAppleButton` | [TSX](components/button-dark.tsx) · [MD](components/button-dark.md) |
| button-quiet | Button/Quiet | `131:628` | 361 × 44 | Standalone | 0, 474, 361, 44 | `QuietButton` | [TSX](components/button-quiet.tsx) · [MD](components/button-quiet.md) |
| input-field | Input field | `131:782` | 361 × 60 | Standalone | 0, 1321, 361, 60 | `LabeledField` | [TSX](components/input-field.tsx) · [MD](components/input-field.md) |
| segmented | Segmented | `131:799` | 361 × 36 | Standalone | 0, 1653, 361, 36 | `SegmentedSwitch` | [TSX](components/segmented.tsx) · [MD](components/segmented.md) |
| card | Card | `131:805` | 365 × 120 | Standalone | 0, 1789, 365, 120 | `Card` | [TSX](components/card.tsx) · [MD](components/card.md) |
| banner | Banner | `131:807` | 365 × 58 | Standalone | 0, 1929, 365, 58 | `BannerRow` | [TSX](components/banner.tsx) · [MD](components/banner.md) |
| list-row | List row | `131:818` | 365 × 52 | Standalone | 0, 2007, 365, 52 | `SettingsRow` | [TSX](components/list-row.tsx) · [MD](components/list-row.md) |
| list-row-two-lines | List row/Two lines | `131:829` | 365 × 60 | Standalone | 0, 2079, 365, 60 | `SettingsRow` | [TSX](components/list-row-two-lines.tsx) · [MD](components/list-row-two-lines.md) |
| metric-tile | Metric tile | `131:841` | 178 × 76 | Standalone | 0, 2159, 178, 76 | `MetricTile` | [TSX](components/metric-tile.tsx) · [MD](components/metric-tile.md) |
| stage-row | Stage row | `131:851` | 329 × 16 | Standalone | 0, 2255, 329, 16 | `StageRow` | [TSX](components/stage-row.tsx) · [MD](components/stage-row.md) |
| macro-row | Macro row | `131:858` | 329 × 16 | Standalone | 0, 2291, 329, 16 | `MacroRow` | [TSX](components/macro-row.tsx) · [MD](components/macro-row.md) |
| notification | Notification | `131:863` | 329 × 64 | Standalone | 0, 2327, 329, 64 | preview only | [TSX](components/notification.tsx) · [MD](components/notification.md) |
| ruler | Ruler | `131:871` | 329 × 20 | Standalone | 0, 2491, 329, 20 | `RulerGauge` | [TSX](components/ruler.tsx) · [MD](components/ruler.md) |
| score-ring | Score ring | `131:876` | 120 × 120 | Standalone | 380, 2491, 120, 120 | `ScoreRing` | [TSX](components/score-ring.tsx) · [MD](components/score-ring.md) |
| dial | Dial | `131:881` | 140 × 140 | Standalone | 540, 2491, 140, 140 | `LoadDial` | [TSX](components/dial.tsx) · [MD](components/dial.md) |
| trend | Trend | `131:887` | 124 × 30 | Standalone | 720, 2491, 124, 30 | Swift Charts | [TSX](components/trend.tsx) · [MD](components/trend.md) |
| bars | Bars | `131:891` | 70 × 30 | Standalone | 880, 2491, 70, 30 | Swift Charts | [TSX](components/bars.tsx) · [MD](components/bars.md) |
| week-day | Week day | `131:904` | 46 × 68 | Standalone | 990, 2491, 46, 68 | Swift Charts | [TSX](components/week-day.tsx) · [MD](components/week-day.md) |
| sheet-header | Sheet header | `131:910` | 393 × 76 | Standalone | 0, 2731, 393, 76 | `SheetHeader` | [TSX](components/sheet-header.tsx) · [MD](components/sheet-header.md) |
| sleep-dial | Sleep dial | `138:1857` | 250 × 250 | Standalone | 0, 2907, 250, 250 | `SleepDial` | [TSX](components/sleep-dial.tsx) · [MD](components/sleep-dial.md) |
| empty-state | Empty state | `144:3515` | 365 × 250 | Standalone | 0, 3257, 365, 250 | `EmptyState` | [TSX](components/empty-state.tsx) · [MD](components/empty-state.md) |
| announcement-card | Announcement card | `157:1769` | 365 × 130 | Standalone | 0, 3607, 365, 130 | `AnnouncementCard` | [TSX](components/announcement-card.tsx) · [MD](components/announcement-card.md) |
| feature-row | Feature row | `157:1780` | 361 × 76 | Standalone | 0, 3837, 361, 76 | `FeatureRow` | [TSX](components/feature-row.tsx) · [MD](components/feature-row.md) |

Each MD file contains the returned notes and available asset URLs. Figma gives component asset URLs a seven-day lifetime.
