## 2027-01-01 · Daily rituals and discoveries by the lake

PR #402 · `feat/companion-rituals`

### Done

- Opt in on a Debug build under Profile → Devices & sync → Advanced → Companions & rituals, or launch with `-RyftCompanionRituals`. A demo launch also takes `-demoMode YES -RyftTab today`. The public beta and TestFlight Release build do not expose this pilot.
- Integrated Pli, Zip, Loop, Bloc, Moa and Pip on Today, Training, Nutrition and Health. Tap the name to change companions, revisit a ritual, pause motion or forget one companion's preferences. Tap the character for its own response. The small object near the shore opens a naming choice, its return at night and the companion's constellation.
- Added a shared illustrated album with swipe navigation, favorites, unread status and confirmed single-entry deletion. The selected character, personal choices, named finds, constellations, album and weekly journey live in an account-bound local document. Sign-out wipes that document. Synthetic demo sessions use a separate local file. No calls to the platform, analytics, workout log, HealthKit or water diary originate from a ritual.
- Reused the local weekly journey for up to three active days per week. A manual run confirmation can earn progress once per day. The seven-second lap previews the next level without changing the album, XP or any health data. Existing workout, diary and breathing actions remain separate.
- Added English and German strings, accessible controls, an explicit motion pause and the shared scene clock. Reviewed simulator captures against the approved prototype, Direction tokens and the surrounding frames 148:1649, 148:1774, 148:1864 and 148:1958. The ritual views have no dedicated Figma frame.
- Verified 42 scene pairs rendered in SwiftUI across six companions and seven moments. Tested daily boundaries, preferences, duplicate protection, week rollover, archive isolation, corrupt data and wipe. Verified discovery, night, favorite persistence across relaunch, a switch to Moa, all four tabs and an unflagged demo launch on the simulator.
- Passed 129 targeted tests in 15 suites and three end-to-end UI tests, including no progress after a preview. Debug simulator and Release simulator builds passed. Checked pilot markers were absent from the compiled Release executable. Inspected German and large English layouts, the opt-in switch across launches, and a switch to each companion across all four tabs. Manually checked water undo, breath cancellation, breath completion and deletion in the simulator. `make lint` passed, with the builtin exercise platform comparison skipped in the isolated worktree. SwiftFormat and SwiftLint passed on the touched files, with existing line-length advisories.
- Addressed the first CI run's two findings by using the shared motion policy for text and level transitions and descriptive keys for the twelve touch responses. Both source scans passed locally. No scan exceptions added. The UI tests start from a known switch value even on previously opted-in test devices.
- Moved journal changes, encoding, decoding, document reads and demo file access to a worker actor. The account check and final SwiftData commit are serialized with sign-out. The pilot checks the owner again before publishing the new book. A regression test changes ownership at the save boundary and verifies the wiped document stays absent.

### Open

- Verify touch, screen reader, frame pacing and energy use on a physical iPhone, plus sign-out and offline relaunch with a real internal test account. The local demo uses synthetic data. The simulator tests do not establish device performance.
- Keep this experiment local. A public release would need a separate rollout decision and an agreed journey, persistence, export and deletion contract in `docs/API_REQUESTS.md`. No silent import of these internal test entries.

### Blocked

- No Apple, Supabase or owner dependency for this opt-in local build.
