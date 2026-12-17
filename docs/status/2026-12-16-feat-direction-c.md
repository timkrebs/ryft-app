# feat/direction-c: Direction live, package C (W4 + W5)

PR: #252 (`18bf549c` as device-tested 2026-12-16, merge with `main` `84f85254`; review fixes after that).

## Done
- W4: Train tab, Train load, Muscle groups, Select activity, Profile · Training on live data; the Direction active
  workout over `SessionController` (start sheet 226:2127, strength, rest, keypad, add/replace/custom exercise, reorder,
  notes, rest length, finish, summary, not-synced states). Start from Quick Add, Select activity, the quick action and
  the App Intent; flag off still presents `SessionView`.
- W5: morning check-in (5 steps write 2/4/6/8/10; read back as the lower nearest step; soreness true ↔ "a little"), the
  journal and habits on `JournalSheetModel`/`JournalStore` (online save, like flag off), the no-device Today, sleep
  detail and Health, Add sleep kept on this iPhone with a line that says so.
- `DailyScore.recoveryMissing` (D434) decoded; "No night data" in Direction Recovery detail and the flag-off Today.
- Package B nits: SDNN wrap, the iPhone source icon.
- Figma: 34 new frames read (C1–C120 in `figma/calls.md`), build spec `figma/package-c-frames.md`.

## Open
- Simulator captures against the frames (EN/DE) were not taken in this session; the device test is the first visual check.
- Today frames for this package's flows (176:2404 workout running, 178:2156 journal prompt, 236:3031 / 238:2528 no night)
  belong to the Today owner (round 4 follow-up).
- Timed (outdoor) activity 176:2118: no live recording session in the Train model; preview only.
- Journal has no offline queue (like flag off): offline shows the failure and keeps the answers on screen.
- Direct account switch: the existing wipe drops A's queued check-in and unsent sets (unchanged behaviour).

- Not yet checked (packages M and H): every §0.4 state per screen, motion, haptics and Reduce Motion; Train and Train
  Load still differ from 116:770/133:956 with demo data; the R5 captures predate the R5 fixes.
- Review residuals (on `main` before C): check-in PUT and draft after withdrawal (RecoveryCheckinStore), journal habit
  conflict retry across accounts, `train.enabled` not gating uploads, Direction Privacy without check-in deletion,
  Train finish's non-atomic ops, refused workout DELETE dropped, journal and Train stale responses, check-in estimate
  hidden by "No night data".
- Second review, residuals: a finished workout handed to Apple Health before sign-out can still be written after it; with a
  tracker and no night, Today's Add sleep keeps the night on this iPhone while Today still says "No sleep recorded";
  with a tracker, "Skip today" doesn't hide Today's check-in offer. The last two come from joining C with #253.

## Second review's fixes (after `b4f8f0da`)
- An edited synced night whose write the disk refuses is no longer reported as saved (also on the flag-off sheet).
- Demo data on during a running workout: Resume opens the account's workout in Direction, as with the flag off.
- The check-in's dial names its time zone when it isn't the phone's ("Times in …").

## Blocked on Apple, Supabase or the owner
- Nothing. The owner tested both rounds of review fixes on his iPhone on 2026-12-17 ("passt" each time; round 2 at 15:15). The second merge with `main`
  (#251, #253) came after that test: with a tracker and no night, Today's check-in offer now opens the real check-in
  and Add sleep pages. That combination is simulator-tested only.
