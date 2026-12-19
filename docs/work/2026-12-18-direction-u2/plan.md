# U tier 2: the Missing-screens frames a beta account reaches (Add activity, dialogs, Splash)

Branch `feat/direction-u2` in `build/wt-direction-u2`, at `feat/direction-c` f9ed6ae2 plus U1's uncommitted tree
(copied from `.worktrees/direction-u1`, `git stash create` 65f720a8, U1's worktree untouched). Uncommitted until the
owner's device test.

## Frames (read 2026-12-18, file `MAChpyOXAIV6loMbRtzZx4`, section `Missing screens` 226:2126, matched by name)

| route (old-look.md) | frame | node |
| --- | --- | --- |
| DirectionLiveShell log activity (AddActivitySheet) | Add activity | 253:3094 |
| same, sport Strength (Train suggestion) | Add activity · Strength | 253:3208 |
| AddActivitySheet: Change sport (SportPicker) | Add activity · Change sport | 253:3281 |
| same, search without hits | Add activity · Change sport · No results | 253:3429 |
| Add activity: issue under the times, Save off | Add activity · Invalid time | 255:3148 |
| Add activity: speed warning, Save on | Add activity · Too fast | 255:3230 |
| Edit of a recorded activity (times/distance locked) | Add activity · Measured | 255:3312 |
| Profile Log out: Confirm | Log out · Confirm (sheet component "Log out sheet" 253:3640) | 253:3592 |
| DirectionLiveJournalPage: Discard changes | Journal · Discard changes | 253:3661 |
| Profile Bedtime: Turn off schedule | Bedtime and wake · Turn off | 253:3766 |
| AppRootContent restoring or waiting for the account (SplashView) | Splash / Splash · Checking your account | 253:3876 / 253:3890 |
| AppRootContent incomplete configuration (MisconfiguredBuildView) | Misconfigured build | 253:3908 |

No route of C, D or E is without a frame.

## Tickets (Codex writes, lead verifies; one worktree, sequential, no two writers)

1. **U2-D dialogs** — a Direction confirm sheet (title, close ×, one destructive-tint action, a text Cancel/Keep editing,
   optional message) and the three dialogs on it. Log out: only the plain confirm; "Uploads pending" (240:3373) stays
   the system dialog (not in this brief).
2. **U2-C Add activity** — a Direction Add activity sheet and sport picker on `AddActivityModel` as it is (issues,
   `isTooFast`, `measured`, `suggestsTrain`, `recents`, `sports`), mapped in `DirectionLive/`; flag-off path unchanged.
3. **U2-E system** — Direction Splash (plain and "Checking your account…") and Misconfigured build on the flag-on root.
4. Each ticket moves its rows in `DirectionOldLookSweepTests` + `old-look.md` (+ `missing-frames.md` rows) to Direction,
   adds an AX5 German hosted/snapshot check per new view, and a test per state.

## Acceptance steps → proof
T1 `DirectionOldLookSweepTests`; T2 the AX5-German tests; S1–S8 verify run; D1 owner; D2 see risks.

## Risks / decisions
- **D2 (Measured)**: with Direction on, no route opens Edit activity (the activity card opens Effort; activity detail
  is N13, not built). The state is built and tested, but the owner can't reach it on the device. Reported, not built
  around.
- Copy: the frames' wording wins over the old strings ("Discard your answers?", "Keep editing", "Turn off Bedtime and
  wake?"); German added for each new key; no other new copy.
