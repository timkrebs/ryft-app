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

## Profile and its pages (batch 9)

| Frame | Source layer | Action | Destination frame | Transition type | Direction |
|---|---|---|---|---|---|
| [Profile](frames/134-1268.interactions.md) | Close (`134:1279`) | `NAVIGATE_TO` | Today (`116:494`) | `MOVE_OUT` | `BOTTOM` |
| [Profile](frames/134-1268.interactions.md) | RYFT Plus (`134:1291`) | `NAVIGATE_TO` | RYFT Plus (`134:1505`) | `MOVE_IN` | `TOP` |
| [Profile](frames/134-1268.interactions.md) | Hit Body and baselines (`140:1520`) | `NAVIGATE_TO` | Body and baselines (`138:1122`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Goal (`140:1523`) | `NAVIGATE_TO` | Goal (`138:1175`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | General (`134:1322`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Account (`140:1526`) | `NAVIGATE_TO` | Account (`138:1217`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Notifications (`140:1529`) | `NAVIGATE_TO` | Notifications (`138:1261`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Units and display (`140:1532`) | `NAVIGATE_TO` | Units and display (`138:1306`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Training (`140:1535`) | `NAVIGATE_TO` | Training (`138:1338`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Journal (`140:1538`) | `NAVIGATE_TO` | Journal (`138:1374`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit Bedtime and wake (`140:1541`) | `NAVIGATE_TO` | Bedtime and wake (`138:1425`) | `SLIDE_IN` | `LEFT` |
| [Profile](frames/134-1268.interactions.md) | Hit More (`140:1565`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Close (`134:1395`) | `NAVIGATE_TO` | Today (`116:494`) | `MOVE_OUT` | `BOTTOM` |
| [Profile · More](frames/134-1384.interactions.md) | Data (`134:1402`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit Devices and sync (`140:1544`) | `NAVIGATE_TO` | Devices and sync (`138:1508`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit Apple Health (`140:1547`) | `NAVIGATE_TO` | Apple Health (`138:1576`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit Privacy and data (`140:1550`) | `NAVIGATE_TO` | Privacy and data (`138:1623`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit What's new (`140:1553`) | `NAVIGATE_TO` | What's new (`138:1667`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit How RYFT scores (`140:1556`) | `NAVIGATE_TO` | How RYFT scores (`138:1698`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit Help and feedback (`140:1559`) | `NAVIGATE_TO` | Help and feedback (`138:1769`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Hit Legal text (`140:1562`) | `NAVIGATE_TO` | Legal text (`138:1827`) | `SLIDE_IN` | `LEFT` |
| [Profile · More](frames/134-1384.interactions.md) | Log out (`134:1501`) | `NAVIGATE_TO` | 1 · Welcome (`132:591`) | `DISSOLVE` | — |
| [RYFT Plus](frames/134-1505.interactions.md) | Close (`134:1516`) | `NAVIGATE_TO` | Profile (`134:1268`) | `MOVE_OUT` | `BOTTOM` |
| [RYFT Plus](frames/134-1505.interactions.md) | CTA (`134:1570`) | `NAVIGATE_TO` | Profile (`134:1268`) | `MOVE_OUT` | `BOTTOM` |
| [RYFT Plus](frames/134-1505.interactions.md) | Quiet (`134:1573`) | `NAVIGATE_TO` | Profile (`134:1268`) | `MOVE_OUT` | `BOTTOM` |
| [Body and baselines](frames/138-1122.interactions.md) | Back (`138:1133`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Goal](frames/138-1175.interactions.md) | Back (`138:1186`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Account](frames/138-1217.interactions.md) | Back (`138:1228`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Notifications](frames/138-1261.interactions.md) | Back (`138:1272`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Units and display](frames/138-1306.interactions.md) | Back (`138:1317`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Training](frames/138-1338.interactions.md) | Back (`138:1349`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Journal](frames/138-1374.interactions.md) | Back (`138:1385`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Bedtime and wake](frames/138-1425.interactions.md) | Back (`138:1436`) | `NAVIGATE_TO` | Profile (`134:1268`) | `SLIDE_IN` | `RIGHT` |
| [Devices and sync](frames/138-1508.interactions.md) | Back (`138:1519`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [Devices and sync](frames/138-1508.interactions.md) | Hit Apple Health (`144:3659`) | `NAVIGATE_TO` | Apple Health (`138:1576`) | `SLIDE_IN` | `LEFT` |
| [Devices and sync](frames/138-1508.interactions.md) | Hit Advanced (`144:3661`) | `NAVIGATE_TO` | Advanced (`144:3458`) | `SLIDE_IN` | `LEFT` |
| [Advanced](frames/144-3458.interactions.md) | Back (`144:3470`) | `NAVIGATE_TO` | Devices and sync (`138:1508`) | `SLIDE_IN` | `LEFT` |
| [Apple Health](frames/138-1576.interactions.md) | Back (`138:1587`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [Privacy and data](frames/138-1623.interactions.md) | Back (`138:1634`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [What's new](frames/138-1667.interactions.md) | Back (`138:1678`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [How RYFT scores](frames/138-1698.interactions.md) | Back (`138:1709`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [Help and feedback](frames/138-1769.interactions.md) | Back (`138:1780`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |
| [Legal text](frames/138-1827.interactions.md) | Back (`138:1838`) | `NAVIGATE_TO` | Profile · More (`134:1384`) | `SLIDE_IN` | `RIGHT` |

## Onboarding (batch 10)

| Frame | Source layer | Action | Destination frame | Transition type | Direction |
|---|---|---|---|---|---|
| [1 · Welcome](frames/132-591.interactions.md) | CTA (`132:647`) | `NAVIGATE_TO` | 2 · Account (`132:653`) | `SLIDE_IN` | `LEFT` |
| [1 · Welcome](frames/132-591.interactions.md) | Quiet (`132:650`) | `NAVIGATE_TO` | 2 · Account (`132:653`) | `SLIDE_IN` | `LEFT` |
| [2 · Account](frames/132-653.interactions.md) | Back (`132:664`) | `NAVIGATE_TO` | 1 · Welcome (`132:591`) | `SLIDE_IN` | `RIGHT` |
| [2 · Account](frames/132-653.interactions.md) | Sign in Apple (`132:708`) | `NAVIGATE_TO` | 3 · Consent (`132:749`) | `SLIDE_IN` | `LEFT` |
| [2 · Account](frames/132-653.interactions.md) | Sign in Google (`132:711`) | `NAVIGATE_TO` | 3 · Consent (`132:749`) | `SLIDE_IN` | `LEFT` |
| [3 · Consent](frames/132-749.interactions.md) | Back (`132:760`) | `NAVIGATE_TO` | 2 · Account (`132:653`) | `SLIDE_IN` | `RIGHT` |
| [3 · Consent](frames/132-749.interactions.md) | CTA (`132:789`) | `NAVIGATE_TO` | 4 · Goal (`132:795`) | `SLIDE_IN` | `LEFT` |
| [4 · Goal](frames/132-795.interactions.md) | Back (`132:806`) | `NAVIGATE_TO` | 3 · Consent (`132:749`) | `SLIDE_IN` | `RIGHT` |
| [4 · Goal](frames/132-795.interactions.md) | CTA (`132:844`) | `NAVIGATE_TO` | 5 · About you (`132:850`) | `SLIDE_IN` | `LEFT` |
| [4 · Goal](frames/132-795.interactions.md) | Quiet (`132:847`) | `NAVIGATE_TO` | 5 · About you (`132:850`) | `SLIDE_IN` | `LEFT` |
| [5 · About you](frames/132-850.interactions.md) | Back (`132:861`) | `NAVIGATE_TO` | 4 · Goal (`132:795`) | `SLIDE_IN` | `RIGHT` |
| [5 · About you](frames/132-850.interactions.md) | CTA (`132:895`) | `NAVIGATE_TO` | 6 · What do you wear (`132:898`) | `SLIDE_IN` | `LEFT` |
| [6 · What do you wear](frames/132-898.interactions.md) | Back (`132:909`) | `NAVIGATE_TO` | 5 · About you (`132:850`) | `SLIDE_IN` | `RIGHT` |
| [6 · What do you wear](frames/132-898.interactions.md) | CTA (`132:956`) | `NAVIGATE_TO` | 7a · Direct connection (`132:962`) | `SLIDE_IN` | `LEFT` |
| [6 · What do you wear](frames/132-898.interactions.md) | Quiet (`132:959`) | `NAVIGATE_TO` | 7b · No device (`132:1028`) | `SLIDE_IN` | `LEFT` |
| [7a · Direct connection](frames/132-962.interactions.md) | Back (`132:973`) | `NAVIGATE_TO` | 6 · What do you wear (`132:898`) | `SLIDE_IN` | `RIGHT` |
| [7a · Direct connection](frames/132-962.interactions.md) | CTA (`132:1022`) | `NAVIGATE_TO` | 8 · Apple Health (`132:1088`) | `SLIDE_IN` | `LEFT` |
| [7a · Direct connection](frames/132-962.interactions.md) | Quiet (`132:1025`) | `NAVIGATE_TO` | 8 · Apple Health (`132:1088`) | `SLIDE_IN` | `LEFT` |
| [7b · No device](frames/132-1028.interactions.md) | Back (`132:1039`) | `NAVIGATE_TO` | 6 · What do you wear (`132:898`) | `SLIDE_IN` | `RIGHT` |
| [7b · No device](frames/132-1028.interactions.md) | CTA (`132:1085`) | `NAVIGATE_TO` | 10 · Notifications (`132:1212`) | `SLIDE_IN` | `LEFT` |
| [8 · Apple Health](frames/132-1088.interactions.md) | Back (`132:1099`) | `NAVIGATE_TO` | 7a · Direct connection (`132:962`) | `SLIDE_IN` | `RIGHT` |
| [8 · Apple Health](frames/132-1088.interactions.md) | CTA (`132:1151`) | `NAVIGATE_TO` | 9 · Connected (`132:1154`) | `SLIDE_IN` | `LEFT` |
| [9 · Connected](frames/132-1154.interactions.md) | Back (`132:1165`) | `NAVIGATE_TO` | 8 · Apple Health (`132:1088`) | `SLIDE_IN` | `RIGHT` |
| [9 · Connected](frames/132-1154.interactions.md) | CTA (`132:1206`) | `NAVIGATE_TO` | 10 · Notifications (`132:1212`) | `SLIDE_IN` | `LEFT` |
| [9 · Connected](frames/132-1154.interactions.md) | Secondary (`132:1209`) | `NAVIGATE_TO` | 6 · What do you wear (`132:898`) | `SLIDE_IN` | `LEFT` |
| [10 · Notifications](frames/132-1212.interactions.md) | Back (`132:1223`) | `NAVIGATE_TO` | 9 · Connected (`132:1154`) | `SLIDE_IN` | `RIGHT` |
| [10 · Notifications](frames/132-1212.interactions.md) | CTA (`132:1256`) | `NAVIGATE_TO` | 11 · All set (`132:1262`) | `SLIDE_IN` | `LEFT` |
| [10 · Notifications](frames/132-1212.interactions.md) | Quiet (`132:1259`) | `NAVIGATE_TO` | 11 · All set (`132:1262`) | `SLIDE_IN` | `LEFT` |
| [11 · All set](frames/132-1262.interactions.md) | CTA (`132:1300`) | `NAVIGATE_TO` | Today (`116:494`) | `DISSOLVE` | — |
