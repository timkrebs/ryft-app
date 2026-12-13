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
