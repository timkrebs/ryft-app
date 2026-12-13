# Direction prototype

## Getting it on the iPhone

Open `Ryft.xcodeproj` from this worktree. Select the **Ryft** scheme, set Run to **Debug** in Edit Scheme, pick the iPhone as the destination, and choose **Run**. Xcode installs over the RYFT app already on the phone because the bundle ID is the same. A side-by-side installation would require a different bundle ID in Signing & Capabilities. This worktree uses the existing ID.

## Using the prototype

Shake the iPhone to open the controls. Choose a scenario, start location, or typeface (System or Inter). Open **Specimen** to inspect the design components or **Reset the prototype** to restore the defaults. **Open the current app** takes you back to RYFT. In that app, use **Profile → Debug** to return to the prototype.

Tap a tab to switch journals. **+** opens Quick Add over the current tab. **Log meal** opens Fuel and dismisses Quick Add. Close, tapping the dimmed area, or swiping down returns to the current tab. In Health, tap a focus chip to change the selection. The measurements below show the frozen fixture.

## Not yet built

Until onboarding arrives in slice 6, both start options, including **Start at onboarding**, open the tabs.

## Inert controls

| Screen | Control | Reason |
| --- | --- | --- |
| All four tabs | Avatar | Opens Profile in slice 5. |
| Today | Morning briefing and Recovery card | Both open Recovery detail in slice 4. |
| Today | Sleep card | Opens Sleep detail in slice 4. |
| Today | Strain and My Focus / HRV | The tap read supplies no destination. |
| Train | Today activity card | Opens Effort in slice 4. The check and run chevron sit inside this card. |
| Train | Strain performance | Opens Train · Load in slice 4. The frame supplies one period. |
| Fuel | Daily balance | Opens Nutrition score in slice 4. |
| Fuel | Breakfast, Lunch and Dinner rows, Scan, Search, Add food and AI log | The tap read supplies no destination. |
| Health | Sleep tile | Opens Sleep detail in slice 4. |
| Health | Trends / View all metrics | Opens RYFT Age in slice 4. |
| Health | My Focus heading and chevron, Sleep row in Measurement timeline | The tap read supplies no destination. |
| Quick Add | Start workout and Add activity | Both open Select activity in slice 4. |
| Quick Add | Add sleep | Opens No device · Add sleep in slice 7. |
| Quick Add | Describe a meal or workout, Send, Scan barcode, Journal, both Recent rows and their + controls | The tap read supplies no destination. |

[Tap destinations for all five frames](figma/connections-batch-4.md#tabs-and-quick-add-batch-7)
