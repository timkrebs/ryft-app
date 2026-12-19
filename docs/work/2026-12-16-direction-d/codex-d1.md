# D1 · Profile root, More and the resource pages, live

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it.

**Context.** Under `app.design_direction`, Profile is built by `Ryft/DirectionLive/DirectionLiveProfile.swift` into a
`DirectionProfileInput`, and drawn by `Ryft/Direction/Screens/Profile/` (`DirectionProfile.swift`,
`DirectionProfilePage.swift`, `DirectionProfileLivePages.swift`, `DirectionProfileDataPages.swift`,
`DirectionProfileResourcePages.swift`).

Today the live input still passes placeholders: `version: 0`, `build: 0`, `syncTime: nil`, `sourceCount: 0`,
`healthReads: []`, `requestID: ""`, `deviceID: ""`, `reminder: 0`, `syncSources: ""`. `liveContent` draws
`DirectionUnwiredNotice` ("Not connected yet") for `.advanced`, `.whatsNew`, `.scores` and `.help`, and only a link for
`.legal`. `.training` and `.journal` belong to package C: leave them exactly as they are.

Data map rows: `docs/work/2026-12-12-direction-ui/data-map.md`, section "Profile and settings" and "Announcements and
What's new". Quote the row for each value.

## Do
1. **Profile root `134:1268`, More `134:1384` and loading `144:2569`.** Compare `DirectionProfile.swift`'s live render
   with the frames and make it 1:1:
   - The identity card's sync line ("Synced 07:12 · Apple Health, Garmin"): use the existing live sources, the same ones
     `DirectionLiveDevices` uses for Devices and sync (`/v1/me/sync` `last_sync_at`, `/v1/me` `sources[].name`). If
     there is no sync yet, hide the line (honest state).
   - The row values: Goal (current goal title), Notifications (On or Off from the existing `notificationsEnabled`),
     Units (Metric or Imperial), Bedtime and wake (the existing range), Devices and sync's subtitle ("Last sync 07:12 ·
     2 sources", from the same live sources), Apple Health ("Connected" only when Apple Health is authorised in the
     existing `DevicesViewModel`/`HealthKitManager` facts; otherwise the frame's style with the honest value), What's
     new ("1.0", `AppInfo.marketingVersion`).
   - The rows the frame draws and the live list lacks: **Rate RYFT** (the existing rate path the flag-off Profile uses:
     find `rateApp` in `Ryft/Features/Profile/`), **Terms** and **Licences** (the existing flag-off destinations: find
     them in `Ryft/Features/Profile/` and `Ryft/Features/Legal*`, or wherever terms/licences live; if no terms URL
     exists, say so and keep the row going to the page that exists).
   - **Advanced** isn't a row in `134:1384`: Figma reaches it from Devices and sync. Remove it from Resources if the
     frame doesn't draw it there.
   - The loading frame `144:2569`: show it while the account (`state.user`) hasn't loaded yet, if the current render
     doesn't already.
   - The RYFT Plus banner stays, with its "Coming soon" (package D5 makes it open the Plus page; leave the tap alone here).
2. **What's new `138:1667` (the Profile page).**
   - Add a bundled source: a small `DirectionReleaseNotes` value in `Ryft/Direction/` (plain data) keyed by marketing
     version. It holds the release month and the three highlights the frame shows (keys `a_lighter_design` /
     `cards_type_and_colour_reworked`, `quick_add` / `log_a_workout_meal_or_note_from_any_tab`, `muscle_groups` /
     `load_and_freshness_per_muscle`, which already exist).
   - The live side passes `AppInfo.marketingVersion` and `AppInfo.build`.
   - For a version with no bundled notes, show the version card only (honest state).
   - Replace `version: Double`/`build: Int`/`policyDay` for this page with what the input needs. Keep the Debug
     prototype rendering as it does now.
   - D4 builds the Today sheet on the same source, so make it reusable: one function that returns the notes for a
     version.
3. **How RYFT scores `138:1698`.**
   - The rows and note are bundled copy. Each row opens the existing explanation the flag-off app shows for that score
     (find the score guide, `ScoreGuide`/`HowScoresWork`, RFT-194). If there is none for a row, it's a readout without a
     chevron, and you say so.
   - The Nutrition score row: Nutrition is out of the beta (`nutrition.enabled` off). Show it as the frame draws it with
     the existing "Coming soon" row style (`DirectionSettingsRow(…, comingSoon: true)`), with no tap.
   - The RYFT Age row opens RYFT Age's explanation only once D3 exists. For now, the "Coming soon" style when
     `comingSoon` contains `.ryftAge`.
4. **Help and feedback `138:1769`.**
   - Report a problem and Request a feature use the existing `ReportProblemModel`/feedback path (find what the flag-off
     Profile presents). It is a sheet from the existing app, presented with `presentedRoot()`.
   - Contact support uses the bundled support e-mail, opened with `mailto:` through `openURL`.
   - Request ID is the last request ID the app has (the existing diagnostics source, `ProfileViewModel.diagnostics` or
     `APIStatus`). If there is none, show "—".
   - Share sync log uses the existing share/copy-diagnostics path.
   - Class 8: what is shared is what the flag-off app already shares. Add nothing.
5. **Legal `138:1827`.**
   - Build the page as the frame draws it: title, version line and the paragraphs.
   - The policy version and date come from `/v1/config` `privacy_policy_version` (the existing source the onboarding
     uses).
   - The frame's "Placeholder" paragraph stands for the real policy. Render the frame's paragraphs, and make the policy
     link the existing `policy` action, which opens the real policy.
   - If the frame has no link, keep the existing "Read the policy" link as exception 1 (the law requires the real text
     to be reachable), and name it.
6. **Advanced `144:3458`.**
   - Last sync: the same live source as Devices.
   - Sync details opens the existing `SyncDetailsView`.
   - Device ID: `Settings.deviceId`, shortened as the frame shows it.
   - Recalculate scores runs the existing `BodySettingsEditor.rescore`, with its existing busy and error state.
   - The "Debug builds only" group exists only under `#if DEBUG`:
     - demo data: the existing demo transition, or a readout if it can't be switched safely here (say which);
     - feature flags: the existing `developerFlags` action;
     - catalogues: the existing catalogue refresh.
7. **Apple Health `138:1576`:** the "RYFT writes · Strength workouts" toggle runs the existing `WorkoutHealthExport`
   turn-on/turn-off path, per account, as the flag-off Training settings do.

## Tests (each must fail without your change; frozen day; no network)
- **Values.** The live Profile input carries the same values the flag-off `ProfileViewModel`/`ProfileRows` show for:
  - version and build;
  - the source count and last sync;
  - Notifications On/Off;
  - the goal title.
- **No placeholders.** No live page draws `direction.notConnected`, for every route except `.training` and `.journal`.
- **Class 3.** Account A → B with Profile and Advanced open: no value of A (name, sync line, request ID) is shown.
- **Class 7.** With `nutrition.enabled` off, the Nutrition score row is "Coming soon" and does nothing. An unknown flag
  is off.
- **Class 10.** Each new control has a 44 pt hit area, and VoiceOver reads each row's value.
