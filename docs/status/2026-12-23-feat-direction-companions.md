## 2026-12-23 · Direction companions

Branch `feat/direction-companions` on #279

### Done

- Added six native SwiftUI characters with five visual stages and six daytime scenes each. The opt-in DEBUG entry offers a choice or skip before the first week. Existing accounts keep their direct path.
- Demo Profile and Today share the same in-memory sample, with illustrated, text-only and off settings. The simulated move from level 9 to 10 never reaches a signed-in account. The Today card reuses the visible briefing and recovery action.
- Verified 180 CSV rows across seven reference times, including edge and loop checks. Compared contact sheets at 3.8 seconds and iPhone 18 Pro simulator captures with the HTML and PNG studies. Hosted tests cover both languages, selection labels, large text and the disabled state. The final run on 9fa5b7c5 reported 165 tests in 13 suites. Three UI tests passed, including the unmodified first-week journey. Lint and the unsigned Release simulator build passed.
- [Reproduction steps and boundaries](../work/2026-12-23-companions/README.md) and [platform questions](../API_REQUESTS.md#optional-direction-companions-open-2026-12-23) are in the app repo.

### Open

- The CSV records manual approval separately. Review movement on device, battery and foreground changes, VoiceOver gestures, Reduce Motion and Low Power Mode. Preview declarations were built. Visual verification used the simulator.
- The debug draft ends at the authentication boundary. Restore, account linking, real missions, synchronized progress and independent notifications require a contract.

### Blocked on Apple, Supabase or the owner

- Product and platform approval is needed for pre-auth availability, account preferences, award semantics and delivery. The owner handles device acceptance and the merge. Production flags and signing were unchanged.
