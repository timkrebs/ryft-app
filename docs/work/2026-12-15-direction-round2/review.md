# Review, round 2 (lead verification, 2026-12-15)

Gate on the working tree (lead, not Codex, whose sandbox can't run xcodebuild):
- `make lint`: passes (`Import fold: 1065 golden keys agree`; `ok: Debug defaults to social`).
- `make style`: `0/1322 files require formatting`.
- Strict build for testing (`RYFT_STRICT_WARNINGS=YES`): no errors, no warnings.
- 15 classes (the touched ones plus PresentedRootTests and ReduceMotionScanTests): `** TEST EXECUTE SUCCEEDED **`, 280 passed.
- `make direction-live-shots`: `** TEST EXECUTE SUCCEEDED **` (capturesLivePackageB passes again).

Lead fixes on Codex output: four `Text(verbatim:)` (DirectionStringTableTests), one unmarked `.precision` (check-rounding).
Codex added a stale-status guard in `AppState.setSyncStatus` (older `askedAt` never replaces a newer status);
HomeSyncModelTests and SyncCoordinatorTests stay green.

## Follow-up: a second Google account can't sign in (owner, 08:28–08:35)
- Shown: Google's catch replaced the hold's own text (`AuthMessage.signInHeld`) with "Sign-in didn't work".
  Apple's path (`run`) already kept it. Fixed; tests `SignInHoldTests.google…/apple…OverARefusedWipeShowsTheHold`.
- Logic with a wipe that finishes: `googleSignsInAnotherAccountAfterASignOut` passes (B published, nothing owed).
- So the device's sign-in is held because A's wipe is refused on the device, every time (it holds after a relaunch too).
  A held B stays the SDK's session, so a retry stops silently at `continueWithGoogle`'s owner guard. Not reproducible in
  the simulator. Reason codes now go to the device log (subsystem `dev.timkrebs.ryft`, category `auth`), at every hold
  (`sign-in held: …`) and failure (`google sign-in failed: …`). No ids, no emails.

Not yet seen on screen: the banner itself (no live sync in the simulator); preview and unit tests only.
Not run: code-reviewer / security-privacy-reviewer for this round (budget); due before the PR.
