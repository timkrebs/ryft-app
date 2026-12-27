# Beta workout recovery and data integrity

Branch `fix/beta-offline-recovery` from `3fd02c7c`

## Done

- Saved the final session state, exercise dependencies, document write and completion in one SwiftData transaction. Retained queued PUT coalescing, in-flight ordering, ownership and consent checks. The disk test observed two saves before the change and one after it, with and without a pending PUT.
- Isolated replacement tests from concurrent demo resets. Added a reset between PUT and readback after Undo. No production data was used.
- iPhone 17e simulator, iOS 27.3. 164 tests in four training suites passed with three iterations. Direction UI test terminated the process with a checked set and an unconfirmed weight on the keypad, relaunched, verified both and finished. This used an in-process demo account. Separate file-backed transport tests cover interruption, missing acknowledgements and retry.
- The keyboard probe now sizes its host to the actual scene. The fixed 874-point host changed bottom inset after keyboard dismissal on the smaller simulator. All seven navigation tests passed twice with the same assertions.
- Lint and the explicit 173-exercise platform seed comparison passed. Style reported existing advisories.

## Open

- Run the full suite on the final revision. Device checklist remains open, including a signed offline launch, account isolation and a real reconnect. No change to release flags.

## Blocked on Apple, Supabase or the owner

- Owner device access and dedicated test accounts for signed checks. No platform writes or production replay.
