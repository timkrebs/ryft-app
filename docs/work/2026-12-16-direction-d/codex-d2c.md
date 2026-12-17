# D2c · Review findings on D2 (code-reviewer, read-only)

First read `codex-common.md` (incl. the Update). Everything so far is in the tree uncommitted: keep it. Fix, each with
a test that fails without it:

1. **`NotificationSettingsViewModel.swift` ~366 (class 2/6).** On `newerRead` the reply's own keys are dropped, so the
   switch the user just flipped flickers back to the GET's (older-than-the-PATCH) value, and if the read-back then
   fails it stays wrong with no error although the server confirmed the save. Fix: on `newerRead`, set
   `confirmed = patch.overlay(on: confirmed)` (the reply owns its keys), then read back. Update
   `DirectionProfileReplyOrderTests.swift:65`, which asserts the flicker.
   Also add the third order: a GET **asked before** the PATCH that **lands after** its reply must not revert the switch
   (the notifications PATCH may need to note a user change like the body path's `noteUserChange`).
2. **`DirectionLiveProfileNotifications.swift` ~22–27 (honest state).** While `push.enabled` is off for the account
   (`mode == .rollingOut`) every category now gets a live switch and the "Notifications are being rolled out" note is
   gone: beta users see "on" switches that never deliver. Restore the flag-off rule: `isOn` only for
   `showsSwitches || rolloutSwitches.contains(category)`, others as readouts, and the rollout note (exception 2).
   Root row and page must agree.
3. **Bedtime: the alarm opt-out (class 7).** With the alarm row removed, a uniform schedule with `alarmOn` can only be
   stopped by "Turn off Bedtime & wake". Keep the existing alarm row as an exception while `planner.draft.alarmOn` is
   true (it's an opt-out), with its existing copy.
4. **Dial drag end (`DirectionSleepDial.swift` ~220, `DirectionProfileLivePages.swift` ~338).** `onEditEnded` fires only
   from `.onEnded`; a cancelled drag leaves `draftDialWake` set. Also call it when the gesture state resets
   (`initialTime` back to nil). Add a hosted test: increment the wake handle (accessibility adjustable action) and check
   `planner.schedule.wake` was written for the bound account.
5. **COACH_GUARDRAIL copy** says "Not sent during quiet hours" while Quiet hours is no longer reachable in Direction:
   only in Direction's notifications page, show the detail without that sentence if a matching string exists; otherwise
   leave the copy and say so (don't add flag-off string changes).

Gate: `make lint` as far as your sandbox goes plus the later checks by hand (`check-rounding`, strings), `make style`,
your typecheck. Finish within 12 minutes.
