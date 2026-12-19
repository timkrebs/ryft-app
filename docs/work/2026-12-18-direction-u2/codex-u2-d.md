# U2-D: Direction confirm sheet and three dialogs

Read `docs/work/2026-12-18-direction-u2/codex-common.md` first and follow it.

## Frames
- `Log out · Confirm` 253:3592 (its sheet is the component `Log out sheet` 253:3640; also read 240:3418, an older
  `Log out sheet`, only to see what differs)
- `Journal · Discard changes` 253:3661
- `Bedtime and wake · Turn off` 253:3766

## Build
1. A Direction confirm sheet in `Ryft/Direction/Components/` (plain inputs: title, optional message, action title,
   cancel title, closures): grabber, title left, round close button (44 pt), a full-width action in the destructive
   tint the frame uses, a text button below. Presented as a bottom sheet over the page (detent fits its content; grows
   with Dynamic Type), `presentedRoot()`. Swipe-down or × or the text button = cancel.
2. **Profile → Log out (plain confirm).** Where the Direction Profile asks to log out (find the path from
   `profileLogOutConfirmation` in `Ryft/Features/Profile/ProfileAccountPresentations.swift` and the Direction Profile
   pages), show the Direction sheet when nothing is unsent (`prompts.unsentAtLogOut == 0`). The Log out action runs
   exactly what the current button runs (`Task { if isCurrent() { await model.logOut() } }`). When something is unsent,
   keep the current system dialog unchanged (frame 240:3373 is a later package). Flag-off: unchanged.
3. **Journal → Discard changes.** Replace the `confirmationDialog` in `Ryft/DirectionLive/DirectionLiveJournal.swift`
   with the sheet. Frame copy: "Discard your answers?", "Discard", "Keep editing". Discard runs exactly
   `if current, await model.discard(pending), current { finish(false) }`; Keep editing runs `model.cancelDiscard` and
   keeps the user's changes. Swipe-down = Keep editing.
4. **Profile → Bedtime and wake → Turn off.** Replace the `confirmationDialog` in
   `Ryft/Direction/Screens/Profile/DirectionProfileLivePages.swift` (`turnOffSchedule`). Frame copy: title "Turn off
   Bedtime and wake?", the message as in the frame, "Turn off", "Cancel". Confirm runs `turnOff.action.run`.
5. Sweep: move "Profile Log out: Confirm", "DirectionLiveJournalPage: Discard changes" and "Profile Bedtime: Turn off
   schedule" to Direction. "Profile Log out: Uploads pending" stays old.

## Tests
- Component: renders title/message/buttons; cancel paths call cancel, action calls action once (a double tap acts once).
- Journal: Keep editing keeps the edit (the model's pending changes survive); Discard discards. Log out: confirm calls
  log-out once and only for the current account (account switch class); with unsent uploads the system dialog path is
  used. Bedtime: confirm turns the schedule off.
- AX5 German for the sheet with each of the three contents (the Bedtime title is the longest).
