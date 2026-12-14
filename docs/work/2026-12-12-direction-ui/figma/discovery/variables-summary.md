# Variables and styles

Call 5 refused the Components page (`130:519`). The fallback on Tab bar (`131:617`, call 6) returned two colours, two text styles and four English strings. The comparisons below apply to this frame. “Unverified” means the response omitted the definition.

## Colours

| Token | Handover §1 | Tab bar response | Finding |
|---|---|---|---|
| cloud | `#F2F2F4` | — | Unverified |
| pure | `#FFFFFF` | — | Unverified |
| carbon | `#151515` | `#151515` | Match |
| volt | `#D1FA38` | `#d1fa38` | Match (hex case only) |
| recovery | `#24A567` | — | Unverified |
| sleep | `#7862E9` | — | Unverified |
| strain | `#FF6334` | — | Unverified |
| muted | `#6C6C73` | — | Unverified |
| hairline | `#E4E4E8` | — | Unverified |
| Unbound inactive colour | `#C9C9CF` | — | §1 describes an unbound value. A variable read cannot verify its use. |

## Text styles

Names below omit the shared `Direction/` prefix. Within each definition the columns of information are family, size, weight, tracking and line height, in that order. Grouped values follow the order of the style names.

| Style | Handover §2 | Tab bar response | Finding |
|---|---|---|---|
| Score/XL, L, M, S | Inter · 52/44/36/30 · Semibold · −3% · auto | — | Unverified |
| Title/Screen | Inter · 32 · Semibold · −2% · auto | — | Unverified |
| Title/Large | Inter · 28 · Semibold · −2% · 34 | — | Unverified |
| Title/Sheet | Inter · 24 · Semibold · −1.5% · auto | — | Unverified |
| Title/Section | Inter · 20 · Semibold · −1% · auto | — | Unverified |
| Headline | Inter · 18 · Semibold · 0 · auto | — | Unverified |
| Button | Inter · 16 · Semibold · 0 · auto | — | Unverified |
| Card title | Inter · 15 · Semibold · 0 · auto | — | Unverified |
| Body/L, medium, paragraph | Inter · 15 · Regular/Medium/Regular · 0 · auto/auto/22 | — | Unverified |
| Body/M, medium, strong | Inter · 14 · Regular/Medium/Semibold · 0 · auto | — | Unverified |
| Label, medium, strong, paragraph | Inter · 13 · Regular/Medium/Semibold/Regular · 0 · auto/auto/auto/18 | — | Unverified |
| Caption, medium, strong | Inter · 12 · Regular/Medium/Semibold · 0 · auto | — | Unverified |
| Small | Inter · 11 · Regular · 0 · auto | — | Unverified |
| Small/medium | Inter · 11 · Medium · 0 · auto | Inter · 11 · Medium (500) · 0 · 100 | Line height differs in representation. Other fields match. |
| Small/strong | Inter · 11 · Semibold · 0 · auto | Inter · 11 · Semi Bold (600) · 0 · 100 | Line height differs in representation. Other fields match. |
| Micro, medium, strong | Inter · 10 · Regular/Medium/Semibold · 0 · auto | — | Unverified |
| Tiny | Inter · 9 · Regular · 0 · auto | — | Unverified |
| Wordmark | Unbounded · 17 · Bold · tracking and line height unspecified | — | Unverified |

Both returned styles give literal `lineHeight: 100` without a unit or an auto flag. The read cannot establish whether the rendered line heights differ from the handover.

## Effects

| Style | Handover §1 | Tab bar response | Finding |
|---|---|---|---|
| Direction/Glass | Background blur 24. Shadow y +10, blur 28, opacity 14%. White fill 72%, 1 pt white edge at 90%. | — | Unverified |
| Direction/Sheet | Background blur 30. Shadow y −10, blur 36, opacity 16%. Cloud fill 94%. | — | Unverified |
| Cards | Flat white, no shadow or stroke | — | Unverified |

The fallback returned no effect definitions. The four additional entries were the strings `today` = Today, `train` = Train, `fuel` = Fuel and `health` = Health.
