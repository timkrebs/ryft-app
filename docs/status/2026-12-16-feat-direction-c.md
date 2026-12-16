# feat/direction-c: Direction live, package C (W4 + W5)

PR: not opened yet (uncommitted until the owner's device test).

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

## Blocked on Apple, Supabase or the owner
- The owner's device test (checklist in the lead report).
