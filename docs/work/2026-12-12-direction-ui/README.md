# Direction prototype

## Getting it on the iPhone

1. Open `Ryft.xcodeproj` from this worktree. Pick the **Ryft** scheme.
2. In **Edit Scheme → Run**, use **Debug**. Select your iPhone as the destination and choose **Run**.

Xcode installs over RYFT because both builds use `dev.timkrebs.ryft`. If you are replacing a TestFlight build,
install over one no newer than this branch’s starting `main` (`3514b601`). A newer build may have already
upgraded the data on your phone. Use a side-by-side installation in that case.

For a separate installation, select the **Ryft** target in Xcode and open **Signing & Capabilities**. In the
**Debug** configuration, append something like `.direction` to **Bundle Identifier**. Enable **Automatically
manage signing** and let Xcode create a profile. Keep the Release identifier as it is and leave your local signing
change out of the commit. The separate build of the current app cannot reach your existing account. App Groups,
push, Sign in with Apple and HealthKit need to be set up for the new App ID. The prototype uses sample data and
needs none of those capabilities.

- **Open the current app** launches the branch’s Debug build. Keep `Config/Debug.xcconfig` on the production
  settings so your account and uploads reach the right service. Debug can register a development push token.
- While Direction is open, health uploads, sync and score updates wait. The backlog and any pending account wipe
  or privacy cleanup run on the next normal launch. A long pause can expire your session. Pushes and reminders
  can still arrive and open Direction.
- Share files to RYFT after reopening the current app. A CSV shared while Direction is open can remain in RYFT’s
  Inbox.
- After an iPhone restart, unlock before opening RYFT. If it says it started before unlock, close it and reopen.
- Save **Resume my RYFT workout** for the current app. Using it from Siri, Shortcuts, Spotlight or the Action
  Button while Direction is open can crash the prototype.
- If Direction stops with “Direction prototype made a request”, report it. For the phone check, turn on
  **Settings → Privacy & Security → App Privacy Report** before opening Direction. Check for no RYFT network
  domains during the session. In Xcode’s console, filter to subsystem `dev.timkrebs.ryft`. Direction’s own logs
  use `dev.timkrebs.ryft.direction`. Background and reopen Direction, then switch to the current app and check
  that you are still signed in. [Device acceptance and risks](entry.md#readme-notes-carry-into-readmemd-at-finish)

## Using it

Shake to open the controls. Pick a **Scenario**, **Start** (**App** or **Onboarding**) and **Typeface**
(**System** or **Inter**). **Specimen** shows the components. **Reset the prototype** restores its defaults.
To return to RYFT, tap **Open the current app → Close now**, then reopen RYFT. To return to Direction,
choose **Profile → Debug → Open the Direction prototype**, close RYFT and reopen it.

### Navigation

Tap a tab to switch journals. **+** opens Quick Add over that tab. **Log meal** opens Fuel. Close, tapping the
dimmed area or swiping down returns to the current tab. In Health, the focus chips change the selection and the
measurements keep their sample values. Each tab remembers its detail page. Tap the active tab to return to its
journal, or use Back or the system back swipe to go back one page.

The avatar opens **Profile**. Tap **×** to return. Scroll or tap **General** to reach Data, Resources and Legal.
**Data** scrolls back up. The rows open their pages. The **RYFT Plus** banner opens Plus. **×**, **Continue** and
**Restore purchases** return to Profile without a purchase. Switches, choices and the bedtime dial use sample data
and hold their changes until you close or reset the prototype.

In **Announcement**, the Today card opens **Bedtime and wake**. Close dismisses the card for this run.
In **What’s new**, **Continue**, Close or tapping the dimmed area returns to Today.

### Onboarding and launch

First launch opens Welcome. Recovery, Sleep and Strain assemble into a dial around the RYFT wordmark.
Once the launch cover clears, the dial holds for 1.5 seconds after assembly, then unwinds into the
opening pills. The 9.5-second loop continues while Welcome stays active. Both buttons open Account immediately.
Returning to Welcome, Reduce Motion, VoiceOver and Low Power Mode show the finished dial. Sign in with Apple and
Continue with Google advance the preview to Consent using sample data.

At **What do you wear?**, **Continue** follows Garmin and Apple Health. **I don’t have a device** goes straight
to Notifications. **Open Today** finishes either route. Later launches go to Today. **Start → Onboarding**,
**Reset the prototype** or **Profile → Log out** brings back Welcome.

To preview the cold start in Debug, pass `-RyftLaunchSequence play`. The process overlay shows the rings
forming RYFT in dark ink on the light launch surface. The full sequence takes 2.96 seconds from its first
visible frame, even after a slow start. Reduce Motion, VoiceOver and Low Power Mode use fades only.
Returning from the background or resetting does not replay the logo. The explicit Debug preview emits no
launch content or removal measurements.

### No device

After the shorter onboarding route, morning Today offers check-in and Add sleep. Saving either form opens the
checked-in view. Close and **Skip today** return to morning Today. The three answers and sleep controls keep their
selections until you reset the prototype.

### States

Choose **Start → App** and **loading**. The placeholders show for 1.6 seconds on a page’s first visit. A completed
page shows its content on return. Reduce Motion keeps the placeholders still.

- **Calibrating**, **offline**, **syncError** and **busy** show on Today. Tap the sync-error banner to retry. Busy
  counts down from 30, then retries Today and keeps the tabs available. With **pageError**, open Recovery and tap
  **Try again** to see it load. Both error Details cards show the request ID.
- **Empty** shows the selected page’s empty state. Train opens Select activity, Fuel’s **Log meal** opens populated
  Fuel, and Health’s **Check devices** opens Devices and sync. Today’s Sleep page offers **Sync now**. From
  **Quick Add → Start workout**, **Use Other** opens Effort and **Close** returns to Today.
- **Signed out** shows the session-ended page. Either provider opens Today. **Sign-in error** starts at onboarding
  Account even if **Start** is App. Back returns to Welcome and either provider opens Consent.
- On loading Profile or Select activity, Close returns to Today. From loading Muscle groups it returns to
  Train · Load. On loading RYFT Plus, Close, **Loading prices…** and **Restore purchases** return to Profile.

## Inert controls

| Screen | Control | Reason |
| --- | --- | --- |
| Profile | Rate RYFT | The frame supplies no destination. |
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

## The comparison in numbers

All 83 drawn screens were compared. The earlier reviews recorded 11 matching and 72 with remaining differences.
All nine German example frames were compared and have differences. These include native text, shadows, glass,
system sheets and the state dots. The undrawn App icon page was checked against the components. Of 31 component
comparisons, 17 match and 14 have accepted differences. In this session, 236 of 241 captures were byte-identical
to the previous set and five changed. [Full comparison and reasons](compare.md#slice-10--the-full-set-2026-12-13)

## The decisions to look at first

- Try it locally on your iPhone before deciding whether to push. [D-A0](decisions.md#head-architect-2026-12-12)
- Statuses and changes use Carbon text with a small coloured dot for legibility. [D-L6](decisions.md#lead-slice-0-2026-12-12)
- Sign in with Apple is a replica that advances onboarding. [D-L9](decisions.md#lead-slice-0-2026-12-12)
- Resume Workout can crash Direction. The shortcut guard needs to move before integration. [D-L10](decisions.md#lead-slice-0-2026-12-12)
- The prototype uses its own Volt colour. [D-L12](decisions.md#lead-slice-0-2026-12-12)
- Saved vector artwork supplies the wordmark, body figures and extra icons. [D-L14](decisions.md#lead-slice-0-2026-12-12)
- The earlier prototype used a tile handoff. The current [process reveal](../../adr/0017-launch-sequence-is-a-root-overlay-that-never-gates-startup.md#direction-amendment--2026-12-22) replaces it. [D-L60](decisions.md#owner-follow-up--2026-12-13)

## Earlier simulator verification

Before the looping Welcome update, the iPhone 15 Pro simulator with iOS 27.2 captured the full 241-PNG set, including the English and German
Welcome pages and the launch stills. All three German Welcome pages fit. The scoped test run covered carousel
accessibility, Profile navigation and the launch clock. The Debug build for iPhone succeeded.

On your iPhone, check the system launch screen colour and the live launch movement, timing and Reduce Motion
fade. Try both Welcome buttons during playback, the back swipe and a real drag on the bedtime dial. Check the shake controls
and haptics, and confirm the Dark and Tinted Home Screen icons below. Run the privacy and return-to-RYFT checks
from the installation section. [Gate and remaining checks](../../status/2026-12-12-direction-ui.md)

<a id="app-icon"></a>

## The app icon

**Built into the app, device test pending.** Commit `270cc357` enabled **Include All App Icon Assets** for
Debug and Release. The built app’s `CFBundleAlternateIcons` lists `AppIconDark` and `AppIconTinted`, and
`Assets.car` contains all three sets.

Open **Profile → Units and display → Display → App icon**. Choose **Default**, **Dark** or **Tinted** and
acknowledge iOS’s confirmation if it appears. Check the icon on the Home Screen, then reopen the picker to
check the selected choice. iOS controls whether the row is available.
[Current icon checksums](../../brand/ryft/AppIcon.appiconset/SHA256SUMS) ·
[Direction wordmark](../../brand/ryft/RYFT-Ink.svg) · [Archived Figma checksums](figma/app-icon/SHA256SUMS)

## The integration items

- Move the Resume Workout guard ahead of the shared Train coordinator so the shortcut can exit before it opens a store. [D-L10](decisions.md#lead-slice-0-2026-12-12)
- Exclude the Direction string catalog and font from Release unless they become production resources. [D-L13](decisions.md#lead-slice-0-2026-12-12) · [Direction font](decisions.md#head-architect-2026-12-12)
- Revisit the tab-label cap at `.xxxLarge` with larger accessibility text. [D-L35](decisions.md#lead-slice-3-2026-12-12)
- Carry over and verify the shared hosted-window queue change with the normal app’s test suite. [Slice 8 round 2 review](review.md#round-2-findings)
- **Done 2026-12-14.** ADR 0031 §5 records the approved wordmark icons. [ADR 0031 §5](../../adr/0031-ryft-light-system.md#5-logo-the-pixel-r-and-the-wordmark-ryft-owner-decision-5)
- **Done 2026-12-14.** The system launch screen uses `Background` again and the launch test matches `main`. In the prototype, the system shows `Background` before the Direction Cloud overlay. [App plist](../../../Ryft/Info.plist)
