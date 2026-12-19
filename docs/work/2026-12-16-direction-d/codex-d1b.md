# D1b · Review fixes on D1

First read `docs/work/2026-12-16-direction-d/codex-common.md` and follow it. D1 is in the tree, uncommitted: keep it,
and fix these review findings (from `review.md`, D1). Each fix comes with a test that fails without it.

1. **Legal (`DirectionProfileResourcePages.swift`, `legal`).** In the live app (`profile.resources != nil`), don't draw
   Figma's "Placeholder" paragraph (`placeholder` / `this_page_stands_for_privacy_policy_terms_an`): it falsely claims
   the app loads the full legal text. Keep it in the Debug prototype. Paragraphs 1–3 and the policy link stay. Test:
   the live Legal page has no placeholder text.
2. **Apple Health "Connected" (`DirectionLiveProfileResources.swift`).**
   - Don't use `env.health.canWriteWorkouts`, which is the write permission.
   - "Connected" when the Health permission was asked (the existing `model.devices.healthStatus`, or what
     `healthStatusText` derives from) **and** the account has a `.healthkit` source with data (`user.sources`).
   - Otherwise show the existing `healthStatusText`.
   - Use the same rule on More's Apple Health row and on Devices and sync's Apple Health row.
   - Test: reads allowed with workout writes off → "Connected".
3. **"Share sync log"** copies the diagnostics, but nothing confirms it. Pass the existing `SyncDetailsModel.copied`
   state through and show the existing "Copied" text on the row while it's set. Keep the frame's label. Test: after the
   tap, the row says "Copied".
4. **Refused workout-write permission.** When iOS refuses, show the flag-off app's `HealthWriteAccessHint` copy below
   the switch (exception 2) instead of a silent flip back. Keep the refusal in the `DirectionLiveWorkoutExport` model
   (not per render). Test: a refusal shows the hint.
5. **Class 7: the Profile root behind a failing `/v1/me`.**
   - The root shows only the loading page while `state.user` is nil, so Log out, Privacy (withdraw, delete) and Help
     can't be reached when `/v1/me` keeps failing.
   - Show the loading frame only while the first read is in flight. After a failed read (the existing `refreshIssue`
     or the account error), show the root with "—" values, and keep every row reachable.
   - Test: `/v1/me` answers 503 → the root rows, Log out and Privacy are there.
6. **`ReportProblemView`:** base the "Request a feature" title on `model.category == .idea`, not on `initialCategory`,
   so an existing draft's category and the title agree. The flag-off app is unchanged. Adjust the test.
7. **Request ID:** add a context-menu "Copy" with the full ID, using the existing copy string if there is one
   (search the catalogs). The row shows the shortened ID as now.

8. **Rescore, cross-account (security review).** `DirectionLiveProfileResources.swift` `rescore` calls
   `editor.rescore()` without `env.auth.withBoundAccount(owner)`. Use the same `owner.demo ? … : withBoundAccount`
   split as `DirectionLiveProfileBody.swift` ~56. Test: a switch during the call sends no `POST /v1/recompute` under B.
9. **`WorkoutChoiceDefaults`.** Replace the `UserDefaults` subclass with a small seam: a `canWrite: @MainActor () ->
   Bool` (or a protocol) on `WorkoutHealthExport`, defaulting to the flag-off behaviour. Then no other `UserDefaults`
   method can bypass the check.
10. **Device ID** shows as `ABCD1234…` (with the ellipsis), like the flag-off `ProfileViewModel` ~477, so it isn't taken
    for the whole ID.

Don't touch the flag-off `WorkoutHealthExport.shared` account bug. The lead files it separately.

## Failing tests the lead ran on the simulator (fix these first; you can't reach the simulator from your sandbox)
- CRASH: `Ryft/DirectionLive/DirectionLiveWorkoutExport.swift:49: Fatal error: Use of unimplemented initializer 'init(suiteName:)' for class 'Ryft.WorkoutChoiceDefaults'` — kills `workoutChoiceUsesTrainingPreferenceAndOnePermissionRequest()` and `aLateWorkoutPermissionDoesNotReplaceANewerChoiceOrAccount(switchAccount:)` and the test process. Item 9 (replace the subclass with a seam) fixes it.
- `profileCarriesBundleAndAccountValues()`: line 31 `input.data.syncStatus?.contains("Account A sensor") == true` fails; line 33 `rig.screens.profileAccountSettings.goal == .strength && input.settings.goal == .strength` fails; line 34 `input.live?.goalSelection == DirectionProfileGoal.strength.rawValue` fails.
- `openProfilePagesDropOldAccountValues(_:)` (.advanced and .help): line 80 `before.resources?.requestID == "account-a-request"` fails; .help line 87 `!previousValue.contains("—")` fails.
- `profileControlsMeetHitSizeAndSpeakTheirReadouts()`: line 126 `request.label.contains("account-a-request") || request.value == "account-a-request"` fails.
Find whether the test rig or the code is wrong (e.g. the request ID gated on a loaded user the rig doesn't load; the sync line needing a source with data), fix the right side, and say which.

## Gate in this task (no simulator in your sandbox)
Run `make lint` and `make style` and the repo's typecheck you used before (build/scratch scripts are fine). Don't try xcodebuild against a simulator; the lead builds and runs the tests and sends failures back.
