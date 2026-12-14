# Component read groups

**Six eligible group nodes cover 31 of 56 components.** The other 25 masters are direct children of the page. Headings such as “Buttons”, “Cards and rows” and “Instruments” are text layers. No frame, section or component set encloses those masters. A complete partition under the specified rules is therefore impossible.

| Slug | Group node | Covered variants | Count | Width × height |
|---|---|---|---:|---|
| `tab-bar` | Tab bar (`131:617`) | Active = Today, Train, Fuel, Health | 4 | 1564 × 102 |
| `circle-button` | Circle button (`131:678`) | Icon = Back, Close, More, Plus, Share, Calendar, Info, Settings | 8 | 528 × 80 |
| `progress` | Progress (`131:722`) | Step = 1, 2, 3, 4, 5, 6 | 6 | 1144 × 44 |
| `toggle` | Toggle (`131:730`) | State = On, Off | 2 | 166 × 71 |
| `select-row` | Select row (`131:780`) | Kind = Radio or Check × Selected = No or Yes × Lines = 1 or 2 | 8 | 3096 × 108 |
| `chip` | Chip (`131:797`) | State = Default, Active, Dot | 3 | 284 × 72 |

## Masters without an eligible group

Each master below would need its own node read if standalone components were allowed as targets. With the six sets, that would require 31 read groups.

| Canvas heading | Standalone masters |
|---|---|
| Buttons | Button/Primary (`131:619`), Button/Secondary (`131:622`), Button/Dark (`131:625`), Button/Quiet (`131:628`) |
| Input field | Input field (`131:782`) |
| Segmented | Segmented (`131:799`) |
| Cards and rows | Card (`131:805`), Banner (`131:807`), List row (`131:818`), List row/Two lines (`131:829`), Metric tile (`131:841`), Stage row (`131:851`), Macro row (`131:858`), Notification (`131:863`) |
| Instruments | Ruler (`131:871`), Score ring (`131:876`), Dial (`131:881`), Trend (`131:887`), Bars (`131:891`), Week day (`131:904`) |
| Sheet header | Sheet header (`131:910`) |
| Sleep dial | Sleep dial (`138:1857`) |
| Empty state | Empty state (`144:3515`) |
| Announcement card | Announcement card (`157:1769`) |
| Feature row | Feature row (`157:1780`) |

The only existing node shared by all 56 components is the page canvas (`130:519`). Full coverage in one group would require allowing that node type and confirming that both read tools accept it.
