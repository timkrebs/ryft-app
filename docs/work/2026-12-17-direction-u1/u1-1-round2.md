# U1-1/U1-2 round 2 · review findings to fix (2026-12-17)

Simulator: build green (strict warnings), `make lint` and `make style` green, N15/N16 hosted captures match the frames
(banner y164 × 58, progress line y203, cards y232/y298, Sleep y422). Lead changes since round 1: German retry copy is now
"Nicht aktualisiert · tippe zum Wiederholen" (catalog, extra json, `DirectionSyncLineTests`); the rounding lint wanted
`// rounding: not a served value` on the catch-up percentage. Keep both.

A code review found these. Fix each, with a test that fails without the fix.

1. **Pending tracker Today with no values shows the empty page.** `DirectionMeasurements.swift:71`,
   `DirectionLiveCatchUp.swift:5`. Before, a pending day made `read.catchUp` non-nil and drew the skeleton with
   "Updating". Now `catchUp` exists only during the first import, so after backfill, while today is still being scored
   and has no values yet, Today falls to `DirectionUnwiredTab(connected: true)` → `.empty`. Spec §0.4: the loading state
   applies when nothing is cached; §0.3: `scoring_state: pending` → "Updating your scores", `waiting_for_sleep` →
   "Waiting for last night's sleep". Give Today its own "today is pending" input from DirectionLive (separate from the
   banner) that keeps the skeleton / the honest status, and restore coverage like the deleted
   `pendingDaysShowWithoutHealthUpload` / `pendingTodayMustMatchTheShownDay` (hosted test).
2. **The no-night card invites a check-in the user can't reach.** `DirectionLiveNoDevice.swift:550-552`. The "or check in
   for an estimate" copy shows while the status hasn't loaded, the read failed, offline, `needs_checkin: false` or skipped
   — with no check-in banner and no route to it. Use that copy only when the check-in is due (the banner is shown);
   otherwise `no_night_wear_device`. Fix the test that expects the "or check in" copy with `needsCheckIn: false`, and add
   a failed-read case.
3. **Recovery detail contradicts the estimate.** `DirectionMeasurements.swift:88` with `DirectionToday.swift:92`. After a
   check-in, Today shows the estimate; tapping opens `DirectionRecoveryDetail(noNightData: true)` saying "No night data …
   check in for an estimate". Show the estimate state there (the no-device Recovery detail already does it for no-device
   accounts; reuse it) or at least not the no-night invitation. No new frame: the Recovery detail's existing estimate
   treatment.
4. **The check-in load's task id isn't bound to the account.** `DirectionLiveRoot.swift:130`: `.task(id: checkInRead)` is
   keyed on `reads.key` only; A → B on the same no-night day can keep the id and never load B's status. Put the
   `AccountBinding` into the id. Test through the id, not by calling `loadStatus` directly.
5. **Offline banner drops the date.** `DirectionCatchUpBanner.swift:262` via `line.text`: "Offline · data from 19:10" for a
   sync days ago reads as today. When the last sync isn't today (in the shell's clock and time zone), show the locale's
   short date and time (S's old `shortTime` did this). Adjust `DirectionSyncLineTests.swift:487`.
6. **`#Preview` for every new view** (CLAUDE.md): `DirectionTodayNoNightRecovery`, `DirectionTodayNoNightSleep`,
   `DirectionCheckInBanner`, `DirectionCheckInBadge`, `DirectionAddSleepPill`, and a tracker no-night Today preview (due,
   and after check-in), light, mock data.

Not to change: the 0.4 s/0.6 s presenter timing on retry (spec), the "Updating" that replaces catching-up during a pull.

Rules as in `codex-u1-1.md` (Traps; files you don't touch: the workout files, `DirectionLiveWorkout.swift`,
`DirectionOldLookSweepTests.swift`). You own the strings catalog again for this round: in-place edits, update the pinned
key count in `DirectionStringTableTests` (now 898), and add every new key to `scripts/direction-strings-extra.json` too.
Your sandbox can't build or run the simulator: type-check against `build/DerivedData`, run `make style`, and I run the
rest. Return: what changed per item, tests added, review classes 2/3/6/7/10, any new string keys.
