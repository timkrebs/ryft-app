# Show both ends of a manually entered night

Branch `feat/sleep-entry-dial` from `6da1bacf`

## Done

- Quick Add, a missing night on Today and editing a manual night use the same entry view. Morning check-in shares the new clock. The profile schedule keeps its existing face and write timing.
- The owner's reference moves the two clock readings above the ring. Manual entries include the local dates. The dial marks midnight at the top and noon at the bottom, with a white ribbed arc and separate bed and alarm handles. Dragging snaps to five minutes. Tap a time for minute precision. Save waits for Done or Cancel. Editing the times does not schedule an alarm.
- Show elapsed time in bed, including the spring and autumn offset changes. A skipped local time stays editable and blocks a manual save. Moving a single endpoint preserves the other endpoint's repeated hour. No new API, storage, HealthKit, consent or scoring paths.
- Compared against the supplied dial and Direction frames 139:1376, 248:3119 and 139:1318. The new clock replaces the smaller violet ring and separate tiles. Retained the close action, rating controls, local storage notice, fixed Volt buttons, light palette and System type.
- Verified in the iPhone 16 Pro simulator on iOS 27.3 with synthetic data. The strict Debug run passed 188 unit and hosted tests plus three UI tests. Xcode reported 191 passes, zero failures and zero skips. Captured both languages, the 22:30–07:00 example, large type, the check-in and both drags. A German UI run moved 23:00–05:39 to 21:40–04:35 and the interval changed from 6h 39m to 6h 55m.
- Fixed a crash when the keyboard read a dismissed optional edit, expanded the handle targets to 46 pt and moved the skipped-hour draft to the account-bound model. The state ownership and hit-area checks pass. Both forms resolve time validation messages in the language of the dial. Checked the minimum-duration message in a German check-in capture. Lint and the separate platform seed check passed. SwiftFormat and SwiftLint checked the changed sources explicitly because the worktree is under build/.

## Open

- Verify touch precision and spoken VoiceOver on a physical iPhone. The two Debug scenario navigation tests still log the same SwiftUI attribute cycle messages as the pre-change baseline. Both pass. No HealthKit device test or TestFlight delivery in this change.

## Blocked on Apple, Supabase or the owner

- None for this UI change.
