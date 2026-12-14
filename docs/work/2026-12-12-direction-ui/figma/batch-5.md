# No device and loading states · batch 5

## Frames read

| Node | Figma frame | Context / PNG |
|---|---|---|
| [139:1231](frames/139-1231.tsx) | No device · Today (morning) | #149/#150 |
| [139:1318](frames/139-1318.tsx) | No device · Morning check-in | #151/#152 |
| [139:1376](frames/139-1376.tsx) | No device · Add sleep | #153/#154 |
| [139:1468](frames/139-1468.tsx) | No device · Today (checked in) | #155/#156 |
| [139:1547](frames/139-1547.tsx) | No device · Sleep detail | #157/#158 |
| [139:1636](frames/139-1636.tsx) | No device · Health | #159/#160 |
| [137:1033](frames/137-1033.tsx) | Today · Loading | #161/#162 |
| [137:1205](frames/137-1205.tsx) | Train · Loading | #163/#164 |
| [137:1342](frames/137-1342.tsx) | Fuel · Loading | #165/#166 |
| [137:1501](frames/137-1501.tsx) | Health · Loading | #167/#168 |
| [137:1701](frames/137-1701.tsx) | Today · Calibrating | #169/#170 |
| [137:1857](frames/137-1857.tsx) | Today · Offline | #171/#172 |
| [144:1322](frames/144-1322.tsx) | Recovery detail · Loading | #173/#174 |
| [144:1480](frames/144-1480.tsx) | Sleep detail · Loading | #175/#176 |
| [144:1690](frames/144-1690.tsx) | Train · Load · Loading | #177/#178 |

## Icons

16 distinct slash-form names. Every suffix matches a key in `icons.json`.

| Layer | Catalog key | Frames |
|---|---|---|
| `Icon/calendar` | `calendar` | [144:1690](frames/144-1690.tsx) |
| `Icon/check` | `check` | [139:1468](frames/139-1468.tsx) |
| `Icon/clock` | `clock` | [139:1547](frames/139-1547.tsx) |
| `Icon/drop` | `drop` | [139:1636](frames/139-1636.tsx) |
| `Icon/heart` | `heart` | [139:1636](frames/139-1636.tsx) |
| `Icon/info` | `info` | [137:1857](frames/137-1857.tsx) |
| `Icon/left` | `left` | [139:1547](frames/139-1547.tsx), [144:1322](frames/144-1322.tsx) |
| `Icon/moon` | `moon` | [139:1376](frames/139-1376.tsx), [139:1547](frames/139-1547.tsx) |
| `Icon/more` | `more` | [144:1690](frames/144-1690.tsx) |
| `Icon/plus` | `plus` | [139:1231](frames/139-1231.tsx) |
| `Icon/pulse` | `pulse` | [139:1636](frames/139-1636.tsx) |
| `Icon/right` | `right` | [139:1231](frames/139-1231.tsx), [139:1468](frames/139-1468.tsx), [139:1636](frames/139-1636.tsx) |
| `Icon/sun` | `sun` | [139:1231](frames/139-1231.tsx), [139:1376](frames/139-1376.tsx) |
| `Icon/thermo` | `thermo` | [139:1636](frames/139-1636.tsx) |
| `Icon/watch` | `watch` | [139:1468](frames/139-1468.tsx), [139:1636](frames/139-1636.tsx) |
| `Icon/x` | `x` | [139:1318](frames/139-1318.tsx), [139:1376](frames/139-1376.tsx) |

## Effects

The 13 tab-bar exports repeat the documented 12 px CSS backdrop blur and shadow (0, 10, 28, 0), `#14141F24`. The 300 × 240 pt screen highlight, standard Glass controls, Quick Add and the two Add sleep handles also match the existing inventory. Two other surfaces have shadow or soft-light artwork baked into SVGs. Their exported bounds give the following measurements. The reads supply no independent blur radius, alpha or named binding for them. [Existing effects](effects.md)

| Frame | Layer | Exported effect bounds at 1× |
|---|---|---|
| Today · Offline | Recovery → Light `137:1882` | 190 × 170 pt, with 46 pt extra on every side. |
| Today · Offline | Recovery → Light `137:1883` | 190 × 160 pt, with 46 pt extra on every side. |
| Today · Offline | Recovery → Light `137:1884` | 90 × 80 pt, with 30 pt extra on every side. |
| Sleep detail · Loading | Back `144:1547` | The 40 × 40 pt button’s shadow artwork extends 18 pt left and right, 12 pt above and 24 pt below. The standard circle-button Glass asset extends 24, 16 and 32 pt respectively. |

## Contrast and handover differences

Handover §0.2 specifies Carbon text with a preceding coloured 6 pt dot for deltas and states. In this table, “muted” is `#6C6C73`. The table identifies the marker wherever one is drawn. It also distinguishes source labels, explanatory text and selected inputs from metric deltas. [Handover](../handover.md) · [Decision D-L6](../decisions.md)

| Frame | What the drawing shows |
|---|---|
| No device · Today (morning) | Readiness tags “Estimate” (139:1260) and Strain tags “From logged workouts” (139:1278) use muted 10 pt. The empty Sleep message is Carbon 14 pt without a dot (139:1272). |
| No device · Morning check-in and Add sleep | The selected answers “4” and “3” (139:1344, 139:1355) use white 18 pt on Carbon. “A little” and “Good” (139:1366, 139:1460) use white 14 pt on Carbon. These are selection controls. The 11 pt muted scale endpoints “Poorly / Very well” and “Drained / Fresh” label the scales. |
| No device · Today (checked in) | “Estimate”, “Entered by you” and “From logged workouts” use muted 10 pt (139:1493, 139:1504, 139:1514). Sleep quality “Good” shares a muted 13 pt line with the times (139:1507). “Check-in saved” is Carbon 14 pt with a check icon in a tile (139:1489). The muted 13 pt range (139:1496) accompanies the band and needle. |
| No device · Sleep detail | “Entered by you” is muted 10 pt (139:1567). Sleep need “Estimated” and sleep debt “In range” are muted 11 pt (139:1592, 139:1600). “Needs a device” is muted 13 pt (139:1607). Sleep score, Sleep stages and Overnight HRV use muted labels at 15 pt and dashes at 14 pt (139:1609–1616). |
| No device · Health | “From check-ins” and “Entered by you” are muted 11 pt (139:1671–1672). “Needs a device” is muted 13 pt (139:1673). HRV, resting heart rate, SpO₂ and skin temperature use muted 15 pt labels and 14 pt dashes (139:1679–1701). The 12 pt muted RYFT Age explanation gives the resting-heart-rate requirement (139:1704). |
| Today, Train, Fuel and Health · Loading | “Updating · last synced 07:12” is muted 13 pt (137:1046, 137:1218, 137:1355, 137:1514). Each line has a 12 × 12 pt white square named Spinner (137:1176, 137:1313, 137:1454, 137:1653). |
| Recovery detail and Sleep detail · Loading | The same status line is muted 13 pt (144:1333, 144:1490) with a 12 pt Hairline circle named Skeleton (144:1478, 144:1688). |
| Today · Calibrating | “Night 3 of 7 · Sat, Dec 12” is muted 13 pt (137:1714) with a 7 pt purple dot (137:1844). “Calibrating” is Carbon 13 pt beneath seven progress segments, with no preceding dot (137:1855). “Building your baseline” is Carbon beside a sunrise icon, with muted 11 pt explanatory text (137:1721–1722). “of 7 nights” and “Your baseline is forming.” are muted 13 and 11 pt (137:1847, 137:1856). My Focus HRV “+9%” is muted 11 pt without a dot (137:1817). |
| Today · Offline | “Offline · data from 07:12” is muted 13 pt (137:1870) with a 7 pt grey dot (137:2000). “You're offline” is Carbon beside an info icon, with the last-sync/retry explanation in muted 11 pt (137:1877–1878). My Focus HRV “+9%” is muted 11 pt without a dot (137:1973). Recovery “High” is white 10 pt, and “+9% vs. 7d” is 85% white at 11 pt (137:1887, 137:1907), both without dots. §0.3 explicitly accepts the white labels on the green Recovery card. |

**Screen content and loading (§5)**

- Train · Load · Loading keeps the Train header, the Training load, Cardio and Strength headings, and both Edit labels. It omits the updating/last-sync line. All seven loading frames retain their tab bar and the card dimensions of the corresponding populated frame. [Train · Load · Loading](frames/144-1690.png)
- The no-device Health summary shows the readiness estimate of 68 without the interval that accompanies the score on checked-in Today. Its RYFT Age card says resting heart rate can be entered in Apple Health. The handover groups RYFT Age with metrics requiring a device. Morning check-in also says a number replaces the range, although the saved result displays both. [Health](frames/139-1636.png) · [Morning check-in](frames/139-1318.png) · [Checked-in Today](frames/139-1468.png)
- In no-device Today (morning), the Add sleep pill covers the end of “Nothing recorded for last night” in the 1× image (layers 139:1272 and 139:1274). [Morning Today](frames/139-1231.png)

**Measurements and components (§§1, 4)**

- Morning check-in soreness chips and Add sleep quality chips are 40 pt high. The standard chip height is 32 pt. No-device provenance tags are 20 pt high. Offline’s compact High chip has a 10 pt label and 4 pt vertical padding. [Morning check-in](frames/139-1318.tsx) · [Add sleep](frames/139-1376.tsx) · [Offline](frames/137-1857.tsx)
- The Fuel loading shortcut cards have 20 pt corners and 8 pt gaps. The four Health loading metric tiles also have 20 pt corners. The Sleep detail and Train · Load loading metric grids have 8 pt between rows. The general card specification gives a 24 pt radius and 10 pt gap. [Fuel](frames/137-1342.tsx) · [Health](frames/137-1501.tsx) · [Sleep detail](frames/144-1480.tsx) · [Train · Load](frames/144-1690.tsx)
- The Calibrating and Offline Strain cards enclose the optimal range in a 4 pt translucent Strain outline, with a 12 pt marker on its upper edge. The 9 pt muted “OPTIMAL RANGE” captions identify the gauge. Offline also retains the green Recovery card covered by §0.3. [Calibrating](frames/137-1701.tsx) · [Offline](frames/137-1857.tsx)
- Sleep detail · Loading draws Back as an individual link and a separate `Icon left` layer (144:1547–1548). §4 describes circle buttons as instances. Its exported link, the Back controls on no-device Sleep detail and Recovery detail · Loading, the Close controls on both manual-entry screens, and the Calendar and More controls on Train · Load · Loading occupy 40 pt squares. §4 calls for a 44 pt hit area. The exports expose only the 40 pt controls. [Sleep detail · Loading](frames/144-1480.tsx)
- All 15 requested nodes resolve under their expected names. All 15 PNGs measure 409 × 868 px at 1×. Removing the 8 pt frame border on each side gives the expected 393 × 852 pt content area. [Capture convention D-L5](../decisions.md)
