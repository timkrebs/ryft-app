# RYFT · Direction: design handover for the iOS app

**Status:** prototype v7 · 2026-12-13 · owner: Tim Krebs
**Figma:** https://www.figma.com/design/MAChpyOXAIV6loMbRtzZx4 · pages `RYFT · Direction` (83 screens in eight sections plus nine German example screens, clickable; an app icon sheet with three export frames) and `RYFT · Direction · Components` (56 components, variants counted singly)
**Build instruction:** `docs/DIRECTION_UI_BUILD_PROMPT.md` in the claude.ai Project; in the app repository the same text is `docs/work/2026-12-12-direction-ui/owner-prompt.md`, next to this file (`handover.md`), `strings.json` and `icons.json` (the 61 icons of the design as SVG path markup, checked against Figma by checksum).
**Structure source:** `docs/STRUCTURE_HANDOVER.md` (2026-11-27). Its decisions are kept: no units, location or newsletter step in onboarding, no paywall after onboarding, Profile as a sheet behind the avatar, Quick log with six actions.
**Reference:** the 42 screenshots of 2026-11-27 were used for the screen inventory only. Layouts, copy, illustrations and the mascot are RYFT's own.

All numbers in the screens are sample data.

## 0. Decisions (Tim, 2026-12-12)

1. **This direction is the one that gets built.** First on its own branch, UI only, with mock data, running locally on the iPhone. It is connected to the production API only after the design has been judged on the device. Until then `main` keeps its own design rule (ADR 0031, the Ryft light system behind `app.design_ryft`); the branch does not change it. A new ADR is written when this look is integrated.
2. **Contrast rule.** Deltas and states are set in Carbon with a coloured 6 pt dot in front. Recovery, Sleep and Strain are never used as small text.
3. **Accepted as they are:** sample numbers; the muscle state names "Fresh, Recovering, Loaded" (the real three states are in `API.md`); the promise copy on the Account screen; journal questions, notification types and "What's new" entries; white 10 to 14 pt labels on the green Recovery card (3.16:1) and the unselected checkbox outline (1.65:1).
4. **Typeface.** The concept names SF Pro. Figma is set in Inter because SF Pro could not be loaded there. The prototype uses the system font by default and can switch to Inter (already bundled on `main`), so a comparison with Figma is exact.
5. **No invite-code step in onboarding.** Testers are already invited through TestFlight, so the step is removed. This departs from STRUCTURE_HANDOVER §4, step 3. Account leads straight to Consent.
6. **Announcements are part of the design.** An announcement card on Today and a "What's new" sheet are drawn (§5, Announcements). How they are switched and cleaned up at integration is a proposal, see §6.
7. **The design is implemented 1:1 as drawn in Figma.**
8. **Launch animation, app icon and the full Welcome carousel are part of the design** (requested 2026-12-13; §5, Launch and app icon). The icon drawn is the Carbon wordmark on Volt; two alternatives are on the sheet and are not chosen.

## 1. Tokens

Figma variable collection `RYFT Direction` (one mode, Light).

| Variable | Hex | Use |
|---|---|---|
| `cloud` | `#F2F2F4` | Screen ground, tracks, icon tiles, skeleton blocks inside cards |
| `pure` | `#FFFFFF` | Cards, fields, sheet controls |
| `carbon` | `#151515` | Text, icons, selected states, dark button |
| `volt` | `#D1FA38` | Primary button, Quick Add, energy chips, primary action pill, the icon tile of an announcement. Never as text on light |
| `recovery` | `#24A567` | Recovery, "fresh", positive state dot |
| `sleep` | `#7862E9` | Sleep, "recovering" |
| `strain` | `#FF6334` | Strain, "loaded" |
| `muted` | `#6C6C73` | Secondary text (4.66:1 on cloud, 5.21:1 on pure) |
| `hairline` | `#E4E4E8` | Dividers, field outlines, skeleton blocks on the ground |

Not a variable yet: `#C9C9CF` (inactive bars, chevrons, unselected marks). Icons, charts and translucent fills carry the hex values without a binding, because bound paints lose their opacity in Figma.

| Shape | Value |
|---|---|
| Screen padding | 14 (cards), 16 (buttons, fields), 22 (titles) |
| Gap between cards | 10 |
| Radius | card 24, banner and select row 20, field 18, icon tile 10 to 12, pill = height / 2 |
| Heights | primary and secondary button 56, quiet button 44, action pill 40, circle button 40, list row 52 (two lines 60), chip 32, tab bar 62, Quick Add 56, announcement card 130, feature row 76 |
| Glass (`Direction/Glass`) | white 72 %, 1 pt white 90 % edge, background blur 24, shadow y 10 blur 28 at 14 %. Tab bar, circle buttons, search pill only |
| Sheet (`Direction/Sheet`) | cloud 94 %, background blur 30, shadow y −10 blur 36 at 16 % |
| Cards | flat white, no shadow, no stroke |

## 2. Type

Text styles `Direction/*` (Inter in Figma).

| Style | Size / weight | Tracking | Line |
|---|---|---|---|
| Score/XL, L, M, S | 52, 44, 36, 30 Semibold | −3 % | auto |
| Title/Screen | 32 Semibold | −2 % | auto |
| Title/Large | 28 Semibold | −2 % | 34 |
| Title/Sheet | 24 Semibold | −1.5 % | auto |
| Title/Section | 20 Semibold | −1 % | auto |
| Headline | 18 Semibold | 0 | auto |
| Button | 16 Semibold | 0 | auto |
| Card title | 15 Semibold | 0 | auto |
| Body/L, medium, paragraph | 15 Regular, Medium, Regular | 0 | auto, auto, 22 |
| Body/M, medium, strong | 14 Regular, Medium, Semibold | 0 | auto |
| Label, medium, strong, paragraph | 13 Regular, Medium, Semibold, Regular | 0 | auto (paragraph 18) |
| Caption, medium, strong | 12 Regular, Medium, Semibold | 0 | auto |
| Small, medium, strong | 11 Regular, Medium, Semibold | 0 | auto |
| Micro, medium, strong | 10 Regular, Medium, Semibold | 0 | auto |
| Tiny | 9 Regular | 0 | auto |
| Wordmark | Unbounded Bold 17 | | |

Scores are plain numerals. No dot-matrix numerals and no dot charts (user feedback, 2026-12-12).

## 3. Strings, English and German

Variable collection `Strings` with the modes **English** and **Deutsch**: 531 string variables, bound to about 1,270 text layers. Switching the mode on a section or a frame switches its language; the section `Deutsch · Beispiel (Modus Deutsch)` shows seven screens in German and the section `Announcements` two more. The whole collection is exported as `strings.json` (key, English, German; 527 entries checked against Figma by checksum on 2026-12-12, the four strings of the Welcome pages 2 and 3 added on 2026-12-13). The variable names (for example `morning_check_in`) are a starting point for the keys in a string catalog.

- German uses "du". Tabs: Heute, Training, Ernährung, Gesundheit. Recovery = Erholung, Strain = Belastung, Readiness = Bereitschaft, Quick Add = Schnell-Log, What's new = Neuigkeiten.
- Where the same English string needs a shorter German form in a tile, a second variable ends in `_tile`.
- Checked in Deutsch mode on all screens: no text leaves its container and no wrapped text gains a line. Eight German strings were shortened for that.
- Not translated: sample values and units ("+9% vs. 7d", "18:00 · 55 min · RPE 7", "7h 32m"), plain numbers (decimal and thousands separators stay English), product and brand names, the version label "RYFT 1.0", component placeholders. The German wording is a first draft for the localisation review.

## 4. Components

Page `RYFT · Direction · Components`. The SwiftUI names are proposals. On the UI-only branch every view is new under `Ryft/Direction/`; whether a view in `Design/` is reused or replaced is decided at integration.

| Figma component | Variants | Proposed view | Notes |
|---|---|---|---|
| `Tab bar` | Active = Today, Train, Fuel, Health | `RyftTabBar` | Glass pill with four items plus the Volt Quick Add button |
| `Button/Primary` | | `PrimaryButton` | Volt, Carbon label |
| `Button/Secondary` | | `SecondaryButton` | White, hairline edge |
| `Button/Dark` | | system `SignInWithAppleButton` | Drawn without the Apple logo; the app uses the system button |
| `Button/Quiet` | | `QuietButton` | Text only, 44 high |
| `Circle button` | Icon = Back, Close, More, Plus, Share, Calendar, Info, Settings | `CircleButton` | Glass, 40 pt visual, 44 pt hit area |
| `Progress` | Step = 1 to 6 | `OnboardingProgress` | Six ticks |
| `Toggle` | State = On, Off | system `Toggle` | |
| `Select row` | Kind = Radio, Check × Selected × Lines = 1, 2 | `SelectRow` | Selected = Carbon edge 1.5 pt plus filled mark |
| `Input field` | | `LabeledField` | Label above value |
| `Chip` | State = Default, Active, Dot | `FilterChip` | |
| `Segmented` | | `SegmentedSwitch` | |
| `Card`, `Banner` | | `Card`, `BannerRow` | |
| `Announcement card` | | `AnnouncementCard` | White card, 130 high. Volt icon tile, "New" label, title, two lines of text, text link with chevron, close button (28 pt visual, 44 pt hit area). The whole card opens the target |
| `Feature row` | | `FeatureRow` | 76 high. Icon circle, title, one or two lines; the text block is centred vertically. Used in the "What's new" sheet |
| `List row`, `List row/Two lines` | | `SettingsRow` | Icon tile, label, value, chevron or toggle |
| `Metric tile` | | `MetricTile` | Icon, label, value, unit, delta with state dot |
| `Stage row`, `Macro row` | | `StageRow`, `MacroRow` | |
| `Notification` | | preview only | Sample notification in onboarding |
| `Ruler` | | `RulerGauge` | Track, optional band (usual, optimal or estimate range), needle or fill |
| `Score ring`, `Dial` | | `ScoreRing`, `LoadDial` | Dial sweeps 240° with an optimal band |
| `Sleep dial` | | `SleepDial` | 24-hour ring, bedtime and wake handles, duration in the centre |
| `Empty state` | | `EmptyState` | Icon circle, title, one or two lines, optional action pill. Used for empty and error states |
| `Trend`, `Bars`, `Week day` | | Swift Charts | |
| `Sheet header` | | `SheetHeader` | Grabber, title, close |

Instances are used for the tab bar, all buttons, circle buttons, progress, toggles, select rows, input fields, notifications and the announcement card. Cards, rows, tiles and instruments on the screens are drawn to the same measurements as their masters but are not instances. The labels of button, notification and announcement masters are deliberately not bound to string variables: a binding on the master hides the label overrides of its instances.

## 5. Screens

Flow starting points in Figma: **Onboarding**, **App** (Today), **No device** (Today, morning), **Loading** (Today · Loading, moves on by itself after 1.6 s), **Deutsch**, **Announcement card**, **What's new sheet** and **Launch**.

### Onboarding (`140:1321`)

Fourteen frames for twelve steps: the Welcome carousel has three pages. The numbers are the frame names in Figma; they no longer match the step numbers in STRUCTURE_HANDOVER §4.

| Screen | Node | State |
|---|---|---|
| 1 · Welcome (1 of 3) | `132:591` | restyle `WelcomeView`. Readiness: "Know what your body is ready for." |
| 1 · Welcome (2 of 3) | `167:1873` | Sleep: "Understand your nights." |
| 1 · Welcome (3 of 3) | `167:1947` | Train and fuel: "Train and eat for the day you have." |
| 2 · Account | `132:653` | Apple and Google only; leads to Consent |
| 3 · Consent | `132:749` | exists; legal text unchanged from the app |
| 4 · Goal | `132:795` | new; profile field and `API.md` entry |
| 5 · About you | `132:850` | extend: sex, weight |
| 6 · What do you wear | `132:898` | restyle `TrackerPickerView` |
| 7a · Direct connection | `132:962` | restyle |
| 7b · No device | `132:1028` | new; leads into the no-device experience |
| 8 · Apple Health | `132:1088` | exists; a drawing of the system sheet |
| 9 · Connected | `132:1154` | new; counts from `TrackerCheck` |
| 10 · Notifications | `132:1212` | new |
| 11 · All set | `132:1262` | new |

The Welcome carousel: one layout, three pages. Per page the picture (one coloured score card, two tiles, one banner), the headline and the text change; the wordmark, the dots and both buttons stay in place. The active dot is the 18 pt Carbon bar, the others are 6 pt grey. The pages change by swiping; nothing advances by itself. "Get started" and "I have an account" are on every page and lead to Account.

### App (`140:1322`, `140:1323`)

| Screen | Node | Needs |
|---|---|---|
| Today | `116:494` | Morning briefing = daily recommendation (M3) |
| Recovery detail | `133:841` | Usual range per contributor, skin temperature |
| Sleep detail | `125:761` | Efficiency, respiratory rate, sleep debt |
| Quick Add | `125:483` | The free-text field is a Plus feature |
| Train | `116:770` | Steps, active time |
| Train · Load | `133:956` | Training load score, VO₂ max, HR recovery (new HealthKit type) |
| Muscle groups | `133:1101` | RYFT's own figure, recoloured; three states from `API.md` |
| Select activity | `133:1278` | |
| Effort | `133:1415` | 1 to 10 as a bar ruler |
| Fuel | `116:1024` | "Burned" in the concept; new screens say "Used" |
| Nutrition score | `134:914` | Net energy needs resting energy |
| Nutrition · Quality | `134:1024` | |
| Health | `116:1295` | SpO₂ and temperature are not in the earlier prototype |
| RYFT Age | `134:1165` | Contributors in years: confirm against the v1 formula |
| Profile, Profile · More | `134:1268`, `134:1384` | Rows open the pages below |
| RYFT Plus | `134:1505` | "Price at launch"; StoreKit, `plus.enabled` |

### Profile pages (`140:1324`)

One level deep, as STRUCTURE_HANDOVER §3 rules, except Advanced, which sits under Devices and sync.

| Page | Node | | Page | Node |
|---|---|---|---|---|
| Body and baselines | `138:1122` | | Devices and sync | `138:1508` |
| Goal | `138:1175` | | Advanced | `144:3458` |
| Account | `138:1217` | | Apple Health | `138:1576` |
| Notifications | `138:1261` | | Privacy and data | `138:1623` |
| Units and display | `138:1306` | | What's new | `138:1667` |
| Training | `138:1338` | | How RYFT scores | `138:1698` |
| Journal | `138:1374` | | Help and feedback | `138:1769` |
| Bedtime and wake (Sleep dial) | `138:1425` | | Legal text (stands for Privacy policy, Terms, Licences) | `138:1827` |

Advanced holds last sync, sync details, device ID, "Recalculate scores" and a group for debug builds only (demo data, feature flags, catalogues). Rate RYFT has no page (system review prompt).

### No device (`140:1325`, left)

A proposal for the user without a watch. It follows the decision of 2026-11-22: a band only until a morning check-in exists, then a number with its range.

| Screen | Node | What it shows |
|---|---|---|
| Today (morning) | `139:1231` | Readiness as a band ("Moderate to high"), no number. Check-in banner, "Add sleep", strain from logged workouts, what a device would add |
| Morning check-in | `139:1318` | Three questions: sleep 1 to 5, rested 1 to 5, soreness |
| Add sleep | `139:1376` | Sleep dial with bedtime and wake, quality chips |
| Today (checked in) | `139:1468` | Readiness 68 with range 61 to 75, tagged "Estimate". Sleep "Entered by you" |
| Sleep detail | `139:1547` | Duration, 7 nights, sleep need, debt, consistency. Score, stages and overnight HRV listed as "Needs a device" |
| Health | `139:1636` | Readiness estimate and sleep from entries. HRV, resting heart rate, SpO₂, skin temperature and RYFT Age need a device |

Unchanged without a device: Train, Fuel, Quick Add, Profile. The questions, the estimate and its range must come from the platform (the phone computes no scores); in the UI-only build they are mock values.

### States (`140:1325` right, `144:1321`)

Rule for loading: header and tab bar are real, cards keep their size, content is replaced by blocks, a status line says "Updating · last synced 07:12". Never a blank screen or a blocking spinner.

| Kind | Screens and nodes |
|---|---|
| Loading, tabs | Today `137:1033` · Train `137:1205` · Fuel `137:1342` · Health `137:1501` |
| Loading, detail pages | Recovery detail `144:1322` · Sleep detail `144:1480` · Train · Load `144:1690` · Nutrition score `144:1901` · RYFT Age `144:2054` |
| Loading, sheets | Select activity `144:2197` · Muscle groups `144:2372` · Profile `144:2569` · RYFT Plus (prices) `144:2739` |
| Calibrating, offline | Today · Calibrating `137:1701` · Today · Offline `137:1857` |
| Empty | Train `144:2815` · Fuel `144:2882` · Sleep detail · No data `144:2950` · Select activity · No results `144:3009` · Health `144:3057` |
| Error | Today · Sync error (content stays, banner retries) `144:3102` · Recovery detail · Error (full page, Request ID under Details) `144:3250` · Error · Busy (429/503: countdown, stays signed in) `144:3306` · Error · Signed out (final 401 only) `144:3361` · Onboarding 2 · Sign-in error `144:3388` |

### Announcements (`157:1781`)

Two temporary surfaces. Both are drawn in English and, as a clone in Deutsch mode, in German.

| Screen | Node | What it shows |
|---|---|---|
| Today · Announcement | `157:1782` (DE `157:2137`) | The announcement card between the Morning briefing and the score cards; the cards below move down by 140. Tapping the card opens its target (here Profile · Bedtime and wake), the close button removes it and Today returns to its normal layout |
| Today · What's new | `157:1948` (DE `157:2265`) | A sheet over Today after an update: sheet header, version label, three feature rows in one card, "Continue". Close, "Continue" and a tap on the dimmed ground all return to Today |

- The briefing stays the first card on Today; an announcement never sits above it.
- At most one announcement card at a time. Once closed it does not come back.
- The entries of the sheet are the same as on Profile → What's new (`138:1667`), which keeps them readable later.
- The sample announcement ("Bedtime and wake") and the three sheet entries are placeholders.

### Launch and app icon (`168:1877`)

| Frame | Node | What it shows |
|---|---|---|
| Launch 1 · System launch screen | `168:1878` | What iOS shows before the app runs: the Cloud ground, nothing else |
| Launch 2 · Mark | `168:2026` | The app icon as a 112 pt tile in the centre: Volt, radius 25, the Carbon wordmark 74 pt wide |
| Launch 3 · Hand-off to Today | `168:2174` | Today is in place and the tile has become the Quick Add button (56 pt circle at its position in the tab bar, the plus in place of the wordmark) |
| App icon · Overview | `168:2342` | The icon in its three appearances, at small sizes, on a light and a dark home screen, and two alternatives |
| AppIcon · Default, Dark, Tinted 1024 | `168:2327`, `168:2332`, `168:2337` | Export frames, 1024 × 1024, full squares without rounded corners |

Launch sequence, as linked in Figma (flow **Launch**):

1. The tile fades in and grows from 64 to 112 pt: 0.35 s, ease out.
2. It holds for 0.6 s.
3. It moves to the Quick Add position and shrinks to the 56 pt circle while Today fades in; the wordmark fades out and the plus fades in: 0.5 s, ease in and out.

Rules: the sequence is an overlay on the root and never delays it; if Today is not ready, the tile lands on the loading state. It plays on a cold start only. With Reduce Motion the tile and Today cross-fade without movement. The system launch screen is the Cloud colour, so there is no flash before the first frame.

App icon: the wordmark "RYFT" (Unbounded Bold, as a vector, 67 % of the tile width, centred) in Carbon on Volt. Dark appearance: Volt wordmark on Carbon. Tinted appearance: white wordmark on Carbon, for iOS to tint. Two layers (ground, wordmark), so a layered icon can be built from the same parts.

The German example section `148:1648` holds the seven tab and detail screens in Deutsch mode.

Not drawn: loading and error states for every remaining page (the patterns above apply), the coach's Why sheet and status switch, Log meal, Scan barcode, workout recording, Dynamic Type sizes, an announcement card on tabs other than Today.

## 6. The UI-only build and the integration after it

The UI-only build is specified in the build instruction named at the top: a self-contained prototype under `Ryft/Direction/` on the branch `feat/direction-ui`, shown instead of the normal root in Debug builds, fed from fixtures, with a scenario switch for every state drawn here. It makes no network request and reads nothing from HealthKit.

Proposals for the integration that follows the owner's judgement on the device (not decisions):

- Strings move into the app's catalogs in English and German; wire models come from `docs/API.md`; missing data goes into `docs/API_REQUESTS.md`; the look ships behind a remote flag; an ADR replaces ADR 0031.
- Announcements: a list in code, each entry with an ID, title and text as catalog keys in both languages, a target, conditions (minimum version, remote flag from `GET /v1/config`, audience) and an end date. The texts ship in the build; the server only switches an entry on or off. "Closed" and the last version whose sheet was seen are stored on the device. A test fails when an entry past its end date is still in the code. Texts that must change without a new build would need an entry in `docs/API_REQUESTS.md`. No third-party in-app-messaging SDK.

## 7. Rules that still apply

From `CLAUDE.md` and `ryft-app-conventions`: no hand edits to `project.pbxproj` or entitlements; the phone computes no scores; every view with a `#Preview` from mock data; branch and PR, never `main`; no other wearable brand named as a comparison; `401` refresh once then sign out, `429`/`503` honour `Retry-After` and never sign out, the request ID in every user-visible error's Details.
