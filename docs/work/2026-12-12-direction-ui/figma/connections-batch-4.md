# Prototype connections for slices 5 and 6

None of the 31 frame reads exposes a tap target together with its destination frame or transition. The TSX marks some controls as clickable. For example, the Profile plan banner (`134:1291`) and Welcome’s Get started button (`132:647`) are anchors with no destination or event handler. [Profile](frames/134-1268.tsx) · [Welcome](frames/132-591.tsx)

All 31 metadata files flag prototype interactions and refer to a separate interaction-context read. The flag supplies no trigger, action, destination or transition. [Example metadata](frames/134-1268.md)

## Tabs and Quick Add (batch 7)

All 34 taps use `ON_CLICK` and `NAVIGATE_TO`. The two dismissal layers on Quick Add both open Today.

| Frame | Source layer | Destination frame |
|---|---|---|
| [Today](frames/116-494.interactions.md) | Avatar (`116:505`) | Profile (`134:1268`) |
| [Today](frames/116-494.interactions.md) | Morning briefing (`116:528`) | Recovery detail (`133:841`) |
| [Today](frames/116-494.interactions.md) | Recovery (`116:536`) | Recovery detail (`133:841`) |
| [Today](frames/116-494.interactions.md) | Sleep (`116:687`) | Sleep detail (`125:761`) |
| [Today](frames/116-494.interactions.md) | Hit Train (`140:1327`) | Train (`116:770`) |
| [Today](frames/116-494.interactions.md) | Hit Fuel (`140:1328`) | Fuel (`116:1024`) |
| [Today](frames/116-494.interactions.md) | Hit Health (`140:1329`) | Health (`116:1295`) |
| [Today](frames/116-494.interactions.md) | Hit Quick Add (`140:1333`) | Quick Add (`125:483`) |
| [Train](frames/116-770.interactions.md) | Avatar (`116:781`) | Profile (`134:1268`) |
| [Train](frames/116-770.interactions.md) | Today (`116:947`) | Effort (`133:1415`) |
| [Train](frames/116-770.interactions.md) | Strain performance (`116:967`) | Train · Load (`133:956`) |
| [Train](frames/116-770.interactions.md) | Hit Today (`140:1335`) | Today (`116:494`) |
| [Train](frames/116-770.interactions.md) | Hit Fuel (`140:1337`) | Fuel (`116:1024`) |
| [Train](frames/116-770.interactions.md) | Hit Health (`140:1338`) | Health (`116:1295`) |
| [Train](frames/116-770.interactions.md) | Hit Quick Add (`140:1342`) | Quick Add (`125:483`) |
| [Fuel](frames/116-1024.interactions.md) | Avatar (`116:1035`) | Profile (`134:1268`) |
| [Fuel](frames/116-1024.interactions.md) | Daily balance (`116:1058`) | Nutrition score (`134:914`) |
| [Fuel](frames/116-1024.interactions.md) | Hit Today (`140:1344`) | Today (`116:494`) |
| [Fuel](frames/116-1024.interactions.md) | Hit Train (`140:1345`) | Train (`116:770`) |
| [Fuel](frames/116-1024.interactions.md) | Hit Health (`140:1347`) | Health (`116:1295`) |
| [Fuel](frames/116-1024.interactions.md) | Hit Quick Add (`140:1351`) | Quick Add (`125:483`) |
| [Health](frames/116-1295.interactions.md) | Avatar (`116:1306`) | Profile (`134:1268`) |
| [Health](frames/116-1295.interactions.md) | Sleep (`116:1407`) | Sleep detail (`125:761`) |
| [Health](frames/116-1295.interactions.md) | Trends (`116:1452`) | RYFT Age (`134:1165`) |
| [Health](frames/116-1295.interactions.md) | Hit Today (`140:1353`) | Today (`116:494`) |
| [Health](frames/116-1295.interactions.md) | Hit Train (`140:1354`) | Train (`116:770`) |
| [Health](frames/116-1295.interactions.md) | Hit Fuel (`140:1355`) | Fuel (`116:1024`) |
| [Health](frames/116-1295.interactions.md) | Hit Quick Add (`140:1360`) | Quick Add (`125:483`) |
| [Quick Add](frames/125-483.interactions.md) | Dim (`125:678`) | Today (`116:494`) |
| [Quick Add](frames/125-483.interactions.md) | Close (`125:683`) | Today (`116:494`) |
| [Quick Add](frames/125-483.interactions.md) | Start workout (`131:500`) | Select activity (`133:1278`) |
| [Quick Add](frames/125-483.interactions.md) | Add activity (`131:506`) | Select activity (`133:1278`) |
| [Quick Add](frames/125-483.interactions.md) | Log meal (`131:513`) | Fuel (`116:1024`) |
| [Quick Add](frames/125-483.interactions.md) | Add sleep (`131:534`) | No device · Add sleep (`139:1376`) |

## Detail pages (batch 8)

All 45 taps use `ON_CLICK`. Back and Close layers navigate to the specific frames listed below.

| Frame | Source layer | Action | Destination frame | Transition type | Direction |
|---|---|---|---|---|---|
| [Recovery detail](frames/133-841.interactions.md) | Back (`133:852`) | `NAVIGATE_TO` | Today (`116:494`) | `SLIDE_IN` | `RIGHT` |
| [Recovery detail](frames/133-841.interactions.md) | Hit Today (`140:1372`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [Recovery detail](frames/133-841.interactions.md) | Hit Train (`140:1373`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [Recovery detail](frames/133-841.interactions.md) | Hit Fuel (`140:1374`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [Recovery detail](frames/133-841.interactions.md) | Hit Health (`140:1375`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [Recovery detail](frames/133-841.interactions.md) | Hit Quick Add (`140:1380`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
| [Sleep detail](frames/125-761.interactions.md) | Back (`125:956`) | `NAVIGATE_TO` | Today (`116:494`) | `SLIDE_IN` | `RIGHT` |
| [Sleep detail](frames/125-761.interactions.md) | Hit Today (`140:1362`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [Sleep detail](frames/125-761.interactions.md) | Hit Train (`140:1363`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [Sleep detail](frames/125-761.interactions.md) | Hit Fuel (`140:1364`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [Sleep detail](frames/125-761.interactions.md) | Hit Health (`140:1365`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [Sleep detail](frames/125-761.interactions.md) | Hit Quick Add (`140:1370`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
| [Train · Load](frames/133-956.interactions.md) | Calendar (`133:967`) | `NAVIGATE_TO` | Train (`116:770`) | `SLIDE_IN` | `RIGHT` |
| [Train · Load](frames/133-956.interactions.md) | Muscular load (`133:994`) | `NAVIGATE_TO` | Muscle groups (`133:1101`) | `MOVE_IN` | `TOP` |
| [Train · Load](frames/133-956.interactions.md) | Muscle freshness (`133:1057`) | `NAVIGATE_TO` | Muscle groups (`133:1101`) | `MOVE_IN` | `TOP` |
| [Train · Load](frames/133-956.interactions.md) | Hit Today (`140:1382`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [Train · Load](frames/133-956.interactions.md) | Hit Train (`140:1383`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [Train · Load](frames/133-956.interactions.md) | Hit Fuel (`140:1384`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [Train · Load](frames/133-956.interactions.md) | Hit Health (`140:1385`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [Train · Load](frames/133-956.interactions.md) | Hit Quick Add (`140:1390`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
| [Muscle groups](frames/133-1101.interactions.md) | Close (`133:1112`) | `NAVIGATE_TO` | Train · Load (`133:956`) | `MOVE_OUT` | `BOTTOM` |
| [Select activity](frames/133-1278.interactions.md) | Close (`133:1289`) | `NAVIGATE_TO` | Today (`116:494`) | `MOVE_OUT` | `BOTTOM` |
| [Select activity](frames/133-1278.interactions.md) | Most frequent (`133:1306`) | `NAVIGATE_TO` | Effort (`133:1415`) | `SLIDE_IN` | `LEFT` |
| [Effort](frames/133-1415.interactions.md) | Close (`133:1426`) | `NAVIGATE_TO` | Train (`116:770`) | `MOVE_OUT` | `BOTTOM` |
| [Effort](frames/133-1415.interactions.md) | CTA (`133:1451`) | `NAVIGATE_TO` | Train (`116:770`) | `MOVE_OUT` | `BOTTOM` |
| [Effort](frames/133-1415.interactions.md) | Quiet (`133:1454`) | `NAVIGATE_TO` | Train (`116:770`) | `MOVE_OUT` | `BOTTOM` |
| [Nutrition score](frames/134-914.interactions.md) | Back (`134:925`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `SLIDE_IN` | `RIGHT` |
| [Nutrition score](frames/134-914.interactions.md) | Nutrition score (`134:938`) | `NAVIGATE_TO` | Nutrition · Quality (`134:1024`) | `SLIDE_IN` | `LEFT` |
| [Nutrition score](frames/134-914.interactions.md) | Hit Today (`140:1392`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [Nutrition score](frames/134-914.interactions.md) | Hit Train (`140:1393`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [Nutrition score](frames/134-914.interactions.md) | Hit Fuel (`140:1394`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [Nutrition score](frames/134-914.interactions.md) | Hit Health (`140:1395`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [Nutrition score](frames/134-914.interactions.md) | Hit Quick Add (`140:1400`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Back (`134:1035`) | `NAVIGATE_TO` | Nutrition score (`134:914`) | `SLIDE_IN` | `RIGHT` |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Hit Today (`140:1402`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Hit Train (`140:1403`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Hit Fuel (`140:1404`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Hit Health (`140:1405`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [Nutrition · Quality](frames/134-1024.interactions.md) | Hit Quick Add (`140:1410`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
| [RYFT Age](frames/134-1165.interactions.md) | Back (`134:1176`) | `NAVIGATE_TO` | Health (`116:1295`) | `SLIDE_IN` | `RIGHT` |
| [RYFT Age](frames/134-1165.interactions.md) | Hit Today (`140:1412`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
| [RYFT Age](frames/134-1165.interactions.md) | Hit Train (`140:1413`) | `NAVIGATE_TO` | Train (`116:770`) | `DISSOLVE` | — |
| [RYFT Age](frames/134-1165.interactions.md) | Hit Fuel (`140:1414`) | `NAVIGATE_TO` | Fuel (`116:1024`) | `DISSOLVE` | — |
| [RYFT Age](frames/134-1165.interactions.md) | Hit Health (`140:1415`) | `NAVIGATE_TO` | Health (`116:1295`) | `DISSOLVE` | — |
| [RYFT Age](frames/134-1165.interactions.md) | Hit Quick Add (`140:1420`) | `NAVIGATE_TO` | Quick Add (`125:483`) | `MOVE_IN` | `TOP` |
