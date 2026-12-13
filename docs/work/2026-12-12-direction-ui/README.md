# Direction prototype

## Getting it on the iPhone

Open `Ryft.xcodeproj` from this worktree. Select the **Ryft** scheme, set Run to **Debug** in Edit Scheme, pick the iPhone as the destination, and choose **Run**. Xcode installs over the RYFT app already on the phone because the bundle ID is the same. A side-by-side installation would require a different bundle ID in Signing & Capabilities. This worktree uses the existing ID.

## Using the prototype

Shake the iPhone to open the controls. Choose a scenario, start location, or typeface (System or Inter). Open **Specimen** to inspect the design components or **Reset the prototype** to restore the defaults. **Open the current app** takes you back to RYFT. In that app, use **Profile → Debug** to return to the prototype.

Tap a tab to switch journals. **+** opens Quick Add over the current tab. **Log meal** opens Fuel and dismisses Quick Add. Close, tapping the dimmed area, or swiping down returns to the current tab. In Health, tap a focus chip to change the selection. The measurements below show the frozen fixture.

Each tab remembers its detail page. Tap the selected tab to return to its journal, or use the upper-left button or the system back swipe to go back one page.

## Not yet built

Until onboarding arrives in slice 6, both start options, including **Start at onboarding**, open the tabs.

## Inert controls

| Screen | Control | Reason |
| --- | --- | --- |
| All four tabs | Avatar | Opens Profile in slice 5. |
| Today | Strain and My Focus / HRV | The tap read supplies no destination. |
| Fuel | Breakfast, Lunch and Dinner rows, Scan, Search, Add food and AI log | The tap read supplies no destination. |
| Health | My Focus heading and chevron, Sleep row in Measurement timeline | The tap read supplies no destination. |
| Quick Add | Add sleep | Opens No device · Add sleep in slice 7. |
| Quick Add | Describe a meal or workout, Send, Scan barcode, Journal, both Recent rows and their + controls | The tap read supplies no destination. |
| Recovery detail | Briefing | The frame supplies no destination. |
| Sleep detail | Bedtime recommendation and chevron | The frame supplies no destination. |
| Train · Load | More, Cardio dial and its chevron, both Edit controls | The frame supplies no destination. |
| RYFT Age | Info and How RYFT Age works | The frame supplies no destination. |
| Nutrition score | Calendar, My foods and Daily targets | The frame supplies no destination. |
| Nutrition · Quality | Info | The frame supplies no destination. |
| Muscle groups | More, previous day, date pill, calendar, next day and sort | The frame supplies no destination. |
| Select activity | Search activities, Indoor run, Trail run, Track run, Outdoor ride, Indoor ride, Indoor walk and Hike | Only the three Most frequent rows open Effort. |
| Effort | None | The ruler changes the local rating. Close, Save and Skip return to Train. |

[Tap destinations for tabs, Quick Add and details](figma/connections-batch-4.md#tabs-and-quick-add-batch-7)
