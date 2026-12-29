# Training consent and keypad dismissal

Branch `fix/train-dispatch-consent` from `f90c0645`

## Done

- P0 account, consent and offline strength training. Reproduced 12 failed assertions with synthetic accounts and a local URL protocol. A custom exercise POST went out with the gate closed. Withdrawal during token lookup could still dispatch exercises, workout writes, completions, plan saves and enrolments. A session conflict could send another PUT after withdrawal.
- Applied the current D338 contract (`docs/API.md` at `e0adee68`). Exercise writes now wait with session writes. The shared transport checks the original binding and current grant after token and attestation waits and before each retry. Imports keep their own job checks. Reads and erasures remain independent of health consent. Queued work survives a hold, as D338 requires. Online plan actions need a fresh attempt.
- Verified withdrawal and a store wipe across all five writes, 401 and 409 retries, policy refresh, erasure and ordered replay without duplicate sends. No live server requests or schema changes.
- P1 workout controls. The capture initially checked an empty row while a confirmation moved the table. The test now waits for four rows and enters 50 kg and 8 reps. Both languages then reproduced a tap on the close button leaving the keypad open. Made the full 44 pt frame tappable and verified dismissal before completing the first set.
- Xcode 27.2 on iOS 27.3 Simulator. Final Full plan selection passed 1,286 tests in 72 suites and four UI paths with zero build warnings. Included the hosted keypad preview in German and English, two complete workout captures, the week, library and review path and a process restart preserving a checked set and unfinished weight. Core Data diagnostics came from intentional storage failures. `make lint` passed including 173 exercises.
- Compared the two `build/captures/r5/226-2726-*.png` captures and workout and summary screens with 226:2726, 176:1897 and 176:2324. The keypad retains the grid and lime Next action. The current Direction layout uses the strength timer and illustrated exercise header. Both languages showed the expected 1,600 kg total across four sets. No artwork or layout changes. The preview ran in the simulator host, not Xcode Canvas.

## Open

- Build 20261229.075641 predates this work. Repeat offline finish, withdrawal and reconnect on hardware with a test account. A request already delivered to the service cannot be recalled here.

## Blocked on Apple, Supabase or the owner

- Physical device, real network and HealthKit checks remain with the owner. No signing, platform or release changes.
