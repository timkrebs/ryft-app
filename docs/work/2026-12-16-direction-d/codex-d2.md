# D2 · The live Profile pages, 1:1 with their frames, and pinned against the flag-off app

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it. D1 is already in the tree, uncommitted: keep
it.

**Pages:** Body and baselines `138:1122`, Goal `138:1175`, Account `138:1217`, Notifications `138:1261`, Units and
display `138:1306`, Bedtime and wake `138:1425`, Devices and sync `138:1508`, Privacy and data `138:1623`.

They are already live through `Ryft/DirectionLive/DirectionLiveProfile*.swift` and `DirectionLiveDevices.swift`, drawn by
`DirectionProfileLivePages.swift` and `DirectionProfileDataPages.swift`.

## Do
1. For each page, capture it live (EN and DE) and compare it with the frame PNG, row by row: titles, subtitles, value
   text, group headings, notes, row order, accessory and spacing. Make it 1:1. Where the live page has a row the frame
   doesn't draw, either:
   - remove it; or
   - keep it as exception 1, when the law or the brief needs it. That covers withdraw consent, Review and agree, Check
     with RYFT, the policy link, crash reports, the analytics detail and the delete account confirmation. Name each one.

   Where the frame has a row the live page lacks, wire it to its existing source or action. Examples:
   - Body: "Sex", with the existing `BodySettingsEditor.setSex` and the named-consent sheet round 4 built
     (`DirectionBodyDetailsConsentSheet`);
   - Notifications: "Wind-down reminder", through `BedtimePlanner`'s existing reminder, and "New data". "New data" has no
     event (G12): show it as the frame draws it, in the "Coming soon" row style with no switch. The reason is in the
     data map's row for "New data".
   - Devices: "Add a device", through the existing tracker selection path in Profile (`DevicesViewModel`), not the
     onboarding.
2. **Notifications** write only through the existing `NotificationSettingsViewModel.set` → `PATCH /v1/me/notifications`.
   Check that a toggle shows the server's value after a refresh, and that a failed PATCH puts the switch back with the
   existing error.
3. **Privacy** (class 7): withdrawal, deletion, the analytics opt-out, crash reports and export stay reachable and work.
   Do this whatever the beta flags say (`nutrition.enabled`, `plus.enabled` and `age.enabled` off must hide none of them).

## The lead's decisions per page (from a read-only diff of live against frame; apply these)
- **Body `138:1122`:**
  - Show the frame's subtitle when the source matches the frame's state: `estimated_from_your_age` for an estimated max
    HR, `adjusts_as_ryft_learns_your_nights` for a learned or default sleep need.
  - Keep the existing source-specific copy ("Set by you", "Default · add your birth year…") only for other sources. That
    is honest state, exception 2.
  - Add the frame's footnote `used_for_heart_rate_zones_your_sleep_need_an`. The body or rescore message stays below it,
    only when there is one.
  - Sex and Weight stay hidden when the server doesn't serve body fields (honest).
  - The title is "Sleep need", as the frame draws it.
- **Goal `138:1175`:**
  - Keep the **wire goals** (the API's `goal` enum, the same as the flag-off app). Figma's five labels have no honest
    mapping (G1 is open in `docs/API_REQUESTS.md`). Name this exception in the report as "data over copy, owner to
    decide G1".
  - Use the frame's intro `ryft_shapes_your_daily_recommendation_around` and its row style.
  - Remove "Skip for now": the frame doesn't draw it, and an unset goal simply shows no selection.
- **Account `138:1217`:**
  - Exactly Email, Time zone and Sign-in methods; then Log out and Delete account with the frame's subtitle
    `permanent_asks_you_to_confirm`. Drop the Name row.
  - Sign-in methods lists every linked identity (`AuthService` identities, as `SignInMethodsView` does), joined like
    "Apple, Google". If they aren't loaded, show the current provider.
  - The time zone's "Phone: …" line stays only when the zones differ (exception 2). The withdrawal hold message and the
    errors stay (exception 2).
- **Notifications `138:1261`:**
  - The frame's rows and copy, under its headings:
    - Daily: "Morning summary" → `MORNING_SCORE`, and "Wind-down reminder", "N min before bedtime" → `BedtimePlanner`'s
      reminder and `windDownMin` (hidden when there is no schedule);
    - Activity: "Workout summary" → `SESSION_SCORED`, and "New data" in the Coming-soon row style with no switch (no
      such event, G12).
  - Then the frame's iOS note.
  - **Exceptions, after the frame's rows:**
    - every other category the server can send to this account (the existing `shownCategories`, e.g. `SYNC_STALE`,
      `PR`) keeps its switch with its existing copy, because hiding a push's opt-out is class 7;
    - the iOS permission action or notice (exception 2).
  - Drop "Quiet hours". The server value stays as it is; list it as a removed control in the report.
- **Units and display `138:1306`:**
  - Units and Language as now.
  - The frame's "Large numbers" row in the Coming-soon row style, with no switch: Direction doesn't honour
    `Settings.heroNumerals`, and a switch that does nothing is wrong. Check that; if Direction does honour it, wire the
    switch to it instead.
  - Keep App icon (`134:1384`'s Units page has it in the prototype).
- **Bedtime and wake `138:1425`:**
  - The dial, Bedtime, Wake, the Wind-down reminder switch and the frame's note.
  - The dial's window length is the sleep need (bedtime = wake − need, as the planner computes it). Dragging either
    handle moves the window and writes the **wake** through the existing planner draft/save path. The Wake row edits
    the same value.
  - If the saved schedule has different wake times per day, the Wake row and the dial open the existing flag-off
    schedule editor as a sheet instead (exception 2) and never flatten the user's per-day schedule.
  - Keep "Turn off Bedtime & wake" (it stops reminders and the alarm, so it's an opt-out: exception). Drop "Same time on
    weekdays", "Aim for" and the alarm row from this page; list them in the report.
- **Devices and sync `138:1508`:**
  - The frame's card: the headline state ("All synced" from the live sync status; otherwise the existing honest state
    word), the caption "Last sync HH:MM · N sources", and Sync now.
  - Sources: one row per served source in the frame's row style, with one detail line (its origin: "Via Apple Health" or
    "Direct connection"). Drop the last-seen and sample-count lines.
  - Garmin: the frame's row with "Coming soon" (`comingSoon.contains(.garmin)`).
  - "Add a device" opens the existing Profile tracker selection (`DevicesViewModel`).
  - More: Apple Health with "Connected" per D1's source, and Advanced.
- **Privacy and data `138:1623`:**
  - Consent: "Health data processing" with the consent state as its value and a chevron. The tap opens a confirmation
    dialog with the available consent actions: Withdraw consent, Review and agree or Check with RYFT, and Read the policy.
    That keeps withdrawal one tap deeper and the frame 1:1. Exception 1: name it.
  - "Anonymous usage data" (the frame's title) bound to the analytics opt-in. Its existing detail text stays as the
    subtitle (exception 1, transparency).
  - The frame's note.
  - Your data: "Export my data" with `a_copy_of_everything_ryft_stores`, and "Delete account" with
    `permanent_asks_you_to_confirm`, through the existing actions.
  - "Crash reports" stays as a toggle (exception: the brief requires it reachable), placed after the analytics row.

## Class 2 gap the lead's trace found (fix it; it's in the shared models, so it fixes the flag-off app too)
- `NotificationSettingsViewModel` (~319–354): a PATCH reply adopts the repository snapshot and then sets
  `confirmed = saved` unconditionally. A **GET that completed after the PATCH was sent** is overwritten.
  - Fix: capture the fetch counter when the PATCH is sent. Apply the reply only if no newer GET landed; otherwise
    keep the newer GET's values and re-read.
  - Existing tests cover the rest: `overlappingTimesGoInOrder`, `aLateRefusalReadCannotUndoARetry` and
    `aLaterSuccessReadsTheSettingsBack` (`ProfileSubpagesWritesTests`, `NotificationsAccountTests`).
- `BodySettingsEditor` / `Repository.UserChange` (~`Repository.swift` 1010–1102): a late PATCH reply can overwrite body
  values from a newer GET (`fetchedUsers` advances, not `userChanges`).
  - Fix it the same way, with `fetchedUsers` compared at send and reply.
  - Keep `delayedBodyPatchKeepsTheRecognitionMemoryFromTheNewerGet` green.
- Tests: deliver PATCH-reply-then-GET and GET-then-PATCH-reply in both orders, for notifications and for body. Use
  `StubURLProtocol` or `MockPlatformAPI` and `TestClock(now: MockData.today)`. Name the flag-off behaviour change in
  the report.

## Tests (each must fail without your change; frozen day; stubbed client that records every call)
- **Same values in both apps:**
  - body values (birth year, sex, weight, max HR, sleep need, with their learned/override labels): the live Direction
    input and the flag-off `BodySettingsEditor`/`ProfileRows` show the same text for the same `User`;
  - notification toggles: the same on/off for the same `NotificationPrefs`.
- **Class 2:** a toggle PATCH answered after a newer GET doesn't overwrite the newer value. Deliver both answers in both
  orders (use the existing model's revision guard; if there is none, say so and add the test that shows it).
- **Class 1:** withdraw from Direction Privacy goes through `OnboardingCoordinator.withdrawConsent`. Afterwards, no
  upload starts (the stubbed client records no `POST /v1/sync`), and this survives sign-out and sign-in.
- **Class 3:** account A → B with each page open. Nothing of A shows (name, e-mail, body values, toggles), and no write
  goes out for A after the switch.
- **Class 6:** a failed notifications PATCH keeps the user's last confirmed value and shows the error. A failed export
  shows its error.
- **Class 7:** with every beta flag off or unknown, the Privacy page still offers withdraw, delete, export, analytics and
  crash reports.
- **Class 10:** German is complete on each page, and VoiceOver reads each value.

## Also in this task (from the lead's compare of the Profile root against 134:1268/134:1384)
- The identity card's sync caption uses carbon; the frame draws it in muted. Use `DirectionColor.muted`.
- The marketing version is `1.0.0` in the app target, while the frame shows "1.0" (More's What's new row, the What's new
  page and the sheet title). Display it without a trailing `.0` patch (`1.0.0` → `1.0`, `1.2.3` stays). Use one helper,
  used everywhere the version is shown in Direction. Test it.
