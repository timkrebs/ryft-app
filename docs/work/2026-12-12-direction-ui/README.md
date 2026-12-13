# Direction prototype

## Getting it on the iPhone

Open `Ryft.xcodeproj` from this worktree. Select the **Ryft** scheme, set Run to **Debug** in Edit Scheme, pick the iPhone as the destination, and choose **Run**. Xcode installs over the RYFT app already on the phone because the bundle ID is the same. A side-by-side installation would require a different bundle ID in Signing & Capabilities. This worktree uses the existing ID.

## Using the prototype

Shake the iPhone to open the controls. Choose a scenario, start location, or typeface (System or Inter). Open **Specimen** to inspect the design components or **Reset the prototype** to restore the defaults. **Open the current app** takes you back to RYFT. In that app, use **Profile → Debug** to return to the prototype.

Tap a tab to switch journals. **+** opens Quick Add over the current tab. **Log meal** opens Fuel and dismisses Quick Add. Close, tapping the dimmed area, or swiping down returns to the current tab. In Health, tap a focus chip to change the selection. The measurements below show the frozen fixture.

In the **Announcement** scenario, tap the Today card to open **Bedtime and wake**, or close the card to dismiss it for this run. In **What’s new**, tap **Continue**, close the sheet, or tap the dimmed area to return to Today.

Each tab remembers its detail page. Tap the selected tab to return to its journal, or use the upper-left button or the system back swipe to go back one page.

The avatar at the top of any tab opens **Profile** full screen; **×** returns to that tab. Scroll, or tap **General**, to reach Data, Resources and Legal; tap **Data** to go back up. Each row opens its page; go back with the upper-left button or the back swipe. The **RYFT Plus** banner opens the Plus page; ×, **Continue** and **Restore purchases** return to Profile and buy nothing. Switches, choices and the bedtime dial keep what you set until the app is closed or you choose **Reset the prototype**. None of them changes your iPhone's settings, language, account or Apple Health.

## Onboarding

The first launch opens Welcome. Shake and choose **Reset the prototype** or **Start → Onboarding** to begin again. At **What do you wear?**, Continue follows the Garmin and Apple Health screens. **I don’t have a device** takes the shorter route to Notifications. **Open Today** finishes either route. Later launches open Today. **Profile → Log out** returns to Welcome for this run.

## No device

After **I don’t have a device**, finish Notifications and All set to open morning Today. Its check-in banner and Sleep card open the two entry forms. Save either entry to see the checked-in Today fixture. Close and Skip today return to morning Today. The three answers and sleep controls retain their selections in memory until a prototype reset.

## States

Choose **Start → App** and then **loading**. Each journal, detail or cover with a loading frame shows its placeholders for 1.6 seconds on its first visit. Revisiting a finished page shows its content immediately. Reduce Motion keeps the placeholders still.

Choose **calibrating**, **offline**, **syncError** or **busy** on Today. Tap the sync-error banner to retry. Busy counts down from 30 and retries Today through its loading screen at zero, keeping the signed-in tabs available. Choose **pageError** and open Recovery. **Try again** opens Recovery’s loading frame. The Details card on both error pages shows the request ID above **Copy details**.

Choose **empty** on the page you want to inspect. On Train, **Start workout** opens Select activity. On Fuel, **Log meal** opens the populated Fuel journal. On Health, **Check devices** opens Devices and sync. From Today, open Sleep to try **Sync now**, or open **Quick Add → Start workout** to see the no-results search. **Use Other** opens Effort. **Close** on no results returns to Today.

Choose **signedOut** to see the session-ended page. Either sign-in button opens Today. **signInError** opens onboarding Account with the error message. Back opens Welcome and either provider opens Consent. Sign-in error deliberately keeps the onboarding start even if the launch requested App.

Close on loading Profile or Select activity returns to Today. Close on loading Muscle groups returns to Train · Load. On loading RYFT Plus, Close, **Loading prices…** and **Restore purchases** all return to Profile.

## Inert controls

| Screen | Control | Reason |
| --- | --- | --- |
| Profile | Rate RYFT | The frame supplies no destination. |
| Welcome | Page dots | The frame draws one page. |
| Onboarding Account | Terms and Privacy Policy line | The frame supplies no destination. |
| Consent | Read the privacy policy | The frame supplies no destination. |
| About you | Birth year, Sex, Weight, Units | The frame supplies values and no editor. |
| Onboarding Apple Health | Turn On All and the five switches | These are part of the Health Access drawing. |
| RYFT Plus | Renewal notice, Terms and Privacy Policy | The frame supplies no legal destination from Plus. |
| Body and baselines | Birth year, Sex, Weight, Max heart rate and Sleep need | The frame supplies no editor. |
| Account | Email, Time zone, Sign-in methods, Log out and Delete account | The frame supplies fixture values and no account action. |
| Units and display | Units and Language | The frame shows Metric and English as read-only values. |
| Training | Session layout | The frame shows Compact and supplies no selector. |
| Journal | Reminder | The frame supplies no time picker. |
| Bedtime and wake | Bedtime and Wake rows | The dial handles edit these values. |
| Devices and sync | Sync now, Garmin, Apple Watch, Add a device | The frame supplies fixture sources and no sync or setup action. |
| Advanced | Sync details, Recalculate scores, Feature flags, Catalogues | The frame supplies no destination or platform action. |
| Apple Health | Open Health | Permissions are fixture readouts. The button has no external action. |
| Privacy and data | Health data processing, Export my data, Delete account | The frame supplies no consent editor, export or account action. |
| How RYFT scores | Recovery, Sleep, Strain, Nutrition score, RYFT Age | The frame describes the inputs and supplies no drill-down. |
| Help and feedback | Report a problem, Request a feature, Contact support, Share sync log | The frame supplies no contact, mail or sharing action. |
| Today | Strain and My Focus / HRV | The tap read supplies no destination. |
| Fuel | Breakfast, Lunch and Dinner rows, Scan, Search, Add food and AI log | The tap read supplies no destination. |
| Health | My Focus heading and chevron, Sleep row in Measurement timeline | The tap read supplies no destination. |
| Add sleep | Bedtime and Wake time tiles | No typed-time editor is drawn. Drag either dial handle or adjust it with VoiceOver. |
| No-device Today | Morning Readiness, Strain, checked-in banner | Readouts. Only the checked-in Readiness card reopens the check-in. |
| No-device Sleep detail | Sleep need, sleep debt, consistency and unavailable measurements | Readouts. The duration card opens Add sleep. |
| No-device Health | Entry trends, unavailable measurements and RYFT Age | Readouts. Add a device opens Devices and sync. |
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
| Train and Fuel · Empty | Steps, Active time, Strain performance and the meal-row Add labels | Fixture readouts. Each frame has one primary action. |
| Sleep · No data | Add sleep by hand and the last-recorded-night row | The only content destination in the read is Sync now. |
| Select activity · No results | Category chips, search field and clear icon | The query comes from the fixture. The frame links Use Other and Close. |
| Recovery · Error and Error · Busy | Copy details | The ID is already visible. The prototype supplies no copy destination. |
| Select activity and Profile · Loading | Search, filter and list placeholders | The frames link Close. |
| Muscle groups · Loading | More, segment switch, day controls and sort | The frame links Close. |
| RYFT Plus · Loading | Plan placeholders, renewal notice, Terms and Privacy Policy | The frame links the three actions below or above the price cards. |
| Detail loading frames | Nutrition calendar, Age info, Train · Load More and Edit | The frames supply no content for these controls. |

[Tap destinations for tabs, Quick Add and details](figma/connections-batch-4.md#tabs-and-quick-add-batch-7)
