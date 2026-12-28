# First review after a disconnect or a withdrawal

Branch `fix/review-reconnect-guard` from `619214fc`

## Done

- Reproduced the old review surviving a changed grant, delayed requests writing after a wipe or withdrawal, and the loading state surviving a disconnect. The review now checks the signed-in session, consent generation and storage epoch before reading or publishing. The existing withdrawal hook clears the in-memory and saved review. A legacy cache is valid only before the first withdrawal.
- A disconnect stops the loading state. Reconnecting can start a fresh read of the original date range. Previously confirmed values, the last successful read time and a failed metric's retry option survive reopening. A failed series without data no longer claims there were zero observed days. No change to import anchors, permissions, server contracts or scoring.
- Xcode 27.2, iOS 27.3 simulator RYFT Sync UX 317. The final run passed 466 tests across 57 suites and four UI tests covering the import, return, analysis, focus, retry and Today. German and English copy tests cover loading, failed, cached and empty states. Compared the simulator review scenes against Direction and the review matrix. The English large-type retry capture originally paired a failed request with zero days and an empty-period message. The updated capture shows an unknown sample and one failure message with retry. German analysis and return retain the original layout. Lint passed including all 173 exercises. The UI test target emitted the App Intents metadata tool notice. No Swift code warnings.
- Verified against synthetic data. No production data was accessed.

## Open

- Repeat the disconnect and restart checks on a signed candidate containing this change. The internal upload from `9bafb218` predates it. Xcode Canvas and actual HealthKit delivery were not verified.

## Blocked on Apple, Supabase or the owner

- A signed device and approved test account are required for live acceptance of revocation, reauthorization and fresh import. No changes to the platform or signing.
