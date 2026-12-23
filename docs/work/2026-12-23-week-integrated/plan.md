# Integrated Direction week

The candidate starts at 4f26640f (#275 and #276). The immutable local snapshot from cd5e391b includes the approved outdoor recording work. The patch, file list, snapshot and SHA-256 manifest are under `build/integration`. Keep the older week plan and coverage report as a record of that input.

| Work | Owner | Acceptance |
| --- | --- | --- |
| Integrate and verify | iOS lead | All 41 tracked changes and 52 new files accounted for. Preserve D13, navigation, Effort, Garmin and accessibility. Verify the generated catalog and both signed-out and first-run routes. |
| Account gates | iOS lead | No automatic goal write after provider cancellation or on a previously customized account. Defer the standalone analytics decision while the account is unknown. A phone-only choice survives session expiry before the crash decision. |
| About You | Profile developer | Keep unsaved answers in the same session through Goal, protect body fields across consent changes, restore estimates and distinguish explicit clearing from Skip. The lead owns the coordinator and Gregorian year calculations. |
| Device selection | Connections developer | Show retry, reconnect, capacity and successful completion. Match disclosed readings to the offer. Require data or confirmation for a declined fallback. |
| Live motion | Interaction developer and iOS lead | Animate intentional selection, Manage and fixed options. Cover Today, Recovery and Health with no change to score, sync, gesture, timer or presentation timing. Keep the four real Today controls accessible. |
| Validation | iOS lead and root | Strict build and focused tests on one synthetic simulator, with root handling visual review and CI. Preserve evidence and keep changes uncommitted. |

The primary risks are state crossing a session boundary, false claims about direct connections, and the shared build cache running out of space. The build monitor samples free space every three seconds. No production service is needed.
