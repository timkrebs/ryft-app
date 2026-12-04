# RFT-195 · PR #187 · Codex r1 fix round

Base: `b338b49`. Each finding was checked against that head with a test that fails there. Then came the fix.

| # | Finding | Holds? | Test (fails on `b338b49`) | Fix |
| --- | --- | --- | --- | --- |
| 1 | A stale local Release config archives `legacy` | yes: a stale `Release.xcconfig` resolved `RYFT_AUTH_ENTRY` to `''` | `make check-auth-entry` (in `make lint`): 5 of 8 checks failed on `b338b49` | `Production.xcconfig` keys the entry on `$(CONFIGURATION)` (Release `social`); the compile guard `ReleaseAuthEntryGuard.swift`; an archive `Info.plist` check in `make archive` and `_testflight.yml` |
| 2 | Log out can strand an email-only tester | yes | `LogOutSignInMethodTests` (11; new API, so they can't compile on `b338b49`) | In `social`, Log out on a session with no Apple or Google identity opens Sign-in methods first: link now, or Log out anyway with a plain warning, then the usual confirmation. Recovery for accounts already signed out: `docs/AUTH_ROLLOUT.md` (support, unverified) |
| 3 | A held recovery marker opens the password form in `social` | yes | `SignInHoldTests.aHeldRecoveryLinkIsSpentWithoutAskingInASocialBuild` | `publish` spends the marker without asking; `updatePassword` refuses in `social` |
| 4 | Google's identity-conflict redirect is rejected as an invalid callback | yes | `AuthServiceTests.googleLinkConflictRedirectShowsTheConflictMessage` (2 cases) | `GoogleOAuth.isIdentityConflict` on the validated return path: the existing message, no exchange |
| 5 | The reviewer's account can't sign in | yes | none (docs only) | Proposal (a) drafted in `docs/TESTFLIGHT.md`, pending the owner's answer; Supabase unchanged |

## Reviews of the fix (read-only)

**code-reviewer:** no blockers.
- Fixed: lint no longer fails when a local `Debug.xcconfig` sets a candidate's entry. It checks `RYFT_AUTH_ENTRY_Debug`.
- Fixed: Log out loads nothing for an account already known to have Apple or Google.
- Fixed: the session is re-checked after the load.
- Fixed: an empty value now gets a hint.

**security-privacy-reviewer:**
- Blocking, fixed: the support recovery proved ownership by the From: address alone. It now uses one-time codes sent in new emails to both addresses, copies the address instead of retyping it, and keeps an audit record. Privacy-policy line: owner.
- Should fix, fixed in the docs: the review invite code is limited to a few uses, expires and is revoked after the review.
- Should fix, **open, pre-existing**: if a Google link exchange returns a different user, `continueWithGoogle` signs that session out. The SDK has already replaced the email session, so in `social` the email account's session is lost. It's rare, it predates this PR, and changing it means restoring the old session (a design change).
- Nit, not taken: the publishable key is committed in `Production.xcconfig`, which predates this PR.

**Not done:** capturing the before-log-out screen. The shot test needs `TEST_RUNNER_PROFILE_SHOTS_DIR`, and headless runs refuse commands that set an environment variable. The previews exist (`Sign-in methods · before log out`, `· AX3`).
