# Launch controls (D469)
Branch feat/launch-controls

## Done
- Decode optional config controls, distinguish enforced invites from hints, and retain account-specific restrictions across launches. Keep the existing validated build header on both hosts.
- Suspend affected requests before ordinary network retries, keep the queues and anchors, and resume through their existing owners. Check config and profile in order after an account hold.
- Offer account actions and support on the hold and update screens. Open the owner-confirmed App Store listing. Show a dismissible soft notice once per minimum.
- Added synthetic response-loss tests for activity, strength completion and HealthKit ingestion. Tested the launch controls in the simulator with synthetic fixtures.

## Open
- No device or production test of operator controls. Verify with a controlled test account before enabling enforcement. The simulator tests model server deduplication.
- The existing export and deletion features retain their current coverage. The separate privacy release and Garmin delivery-state work are outside D469.

## Blocked on Apple, Supabase or the owner
- Owner review and merge. No operator settings changed.
