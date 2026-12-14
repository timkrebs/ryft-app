# Component effects

The exports expose three CSS shadows and one backdrop blur. The component metadata lists text styles but supplies no named effect bindings. Raw shadow columns below follow CSS order: horizontal offset, vertical offset, blur, spread. Alpha values use the returned eight-digit hex.

| Component and layer | Shadow (px at 1×) | Ink / alpha | Blur, fill and edge | Handover §1 |
|---|---|---|---|---|
| [Tab bar](components/tab-bar.tsx) · Tab bar | 0, +10, 28, 0 | `#14141F24` · 14.12% | CSS backdrop blur 12 px. White fill `#FFFFFFB8` (72.16%) and 1 px white edge `#FFFFFFE6` (90.20%). | §1 identifies Glass here. Shadow, fill and edge agree within alpha rounding. CSS backdrop blur 12 is half the documented Figma blur 24. This compares different renderers. |
| [Notification](components/notification.tsx) · Notification | 0, +6, 18, 0 | `#14141F1A` · 10.20% | White fill `#FFFFFFE6` (90.20%). No blur declaration. | Additional floating surface. §1 gives no notification shadow or fill opacity. |
| [Segmented](components/segmented.tsx) · Active | 0, +1, 4, 0 | `#14141F1A` · 10.20% | Opaque pure fill. No blur declaration. | Additional selection shadow. §1 gives no value for this control. |

## Named styles and coverage

| Style or rule | Where the reads locate it | Comparison |
|---|---|---|
| Direction/Glass | §1 names the tab bar and circle buttons. The tab-bar body exposes CSS values above. In all eight [circle-button](components/circle-button.tsx) variants the Glass layer is a single SVG. | SVG effect parameters are unavailable. The search pill named in §1 is outside this batch. |
| Direction/Float | The owner prompt names the style. The 31 saved responses do not identify a layer with that binding. Notification exposes a floating shadow. The tab-bar Quick add and the sleep-dial handles also contain SVGs with visible effect bounds. | §1 omits Float. These are possible locations only. A definitive component assignment or parameter set requires binding data absent from these reads. |
| Direction/Sheet | The [sheet-header](components/sheet-header.tsx) master contains the grabber, title and close control. The sheet surface is outside that master. | §1 gives cloud at 94%, background blur 30 and shadow y −10, blur 36 at 16%. The returned header supplies no Sheet effect values. |
| Flat cards | card, metric-tile, empty-state and announcement-card expose white card backgrounds without CSS shadows or strokes. | Matches §1. |

## Baked SVG extents

The [circle button](components/circle-button.tsx) Glass artwork extends 24 px left/right, 16 px above and 32 px below its 40 px slot. The [tab-bar](components/tab-bar.tsx) Quick add artwork extends 28 px left/right, 18 px above and 38 px below its 56 px slot. Each [sleep-dial](components/sleep-dial.tsx) handle extends 6 px left/right, 4 px above and 8 px below a 30 px slot. The [toggle](components/toggle.tsx) has a 1 px horizontal and 2 px lower overhang. These are export bounds. The saved code does not expose the corresponding shadow colours, blur kernels or bindings. No standalone layer-blur declaration appears in the 31 TSX files.

## Effect styles from variable reads (#41, #42)

| Call and node | Returned definitions | Comparison with handover §1 |
|---|---|---|
| #41 · Circle button, Back · `131:632` | Empty object, `{}`. | The read supplies no effect type, offset, blur, spread, colour or opacity for Direction/Glass. [Raw return](discovery/variables-circle-button.md) |
| #42 · Quick Add · `125:483` | 56 entries covering colours, strings and typography. Direction/Title/Sheet is a 24 pt text style. The response supplies no effect parameters for Direction/Sheet, Direction/Float or Direction/Glass. | §1 specifies Sheet and Glass. It gives no Float values. [Raw return](discovery/variables-quick-add.md) |

The independent Quick Add frame export (#51) gives the sheet a drop shadow with offset (0, −10), blur 36, spread 0 and colour `#14141F` at 16.08%. Its cloud fill is 94.12% opaque. These agree with §1 within alpha rounding. CSS backdrop blur is 15 px, compared with the handover’s Figma blur of 30. The tab bar in the same frame has a drop shadow at (0, 10), blur 28, spread 0 and the same colour at 14.12%. The white fill is 72.16% and the 1 px white edge is 90.20%. CSS backdrop blur is 12 px against the handover’s 24. The export identifies the rendered layers but supplies no named effect binding. [Quick Add](frames/125-483.tsx)

The Select activity search pill (#71, layer `133:1408`) uses the same fill, edge and CSS backdrop blur as the tab bar. Its drop shadow is (0, 8), blur 24, spread 0, `#14141F` at 12.16%. §1 assigns the search pill the Glass shadow of (0, 10), blur 28 at 14%. [Select activity](frames/133-1278.tsx)

## Effects in Profile and onboarding (batch 4)

| Frame and layer | Effect in the export |
|---|---|
| 8 · Apple Health, System sheet (drawing), `132:1118` | Drop shadow on an opaque white 301 × 340 pt panel. Offset (0, +10), blur 28, spread 0, ink `#14141F` at 10.20%. The export has no backdrop blur on this drawing of the iOS permission sheet. [Frame](frames/132-1088.tsx) |
| All 31 frames, Light | The soft highlight at the top is baked into the same SVG in every frame. Its 300 × 240 pt layer has 60 pt of extra artwork on each side. The export gives bounds only. The first occurrence is Profile layer `134:1269` and the last is All set layer `132:1263`. [Profile](frames/134-1268.tsx) · [All set](frames/132-1262.tsx) |

The two notification previews in 10 · Notifications use the existing Notification shadow at layers `I132:1242;131:864` and `I132:1249;131:864`. The Bedtime and wake handles at `138:1478` and `138:1482` have the baked extents recorded above for the sleep dial. The 31 exports contain no CSS layer-blur or backdrop-blur declaration. [Notifications](frames/132-1212.tsx) · [Bedtime and wake](frames/138-1425.tsx)
