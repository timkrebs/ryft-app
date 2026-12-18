## fix/direction-night-and-skip: a night added on a tracker morning shows on Today; Skip today keeps Add sleep

PR: see the branch `fix/direction-night-and-skip` (opened 2026-12-18).

**Done** (owner's iPhone, bundle 15, 2026-12-18: steps 1–4 "passt"; tests on the simulator)
- A tracker morning without a night (`recovery_missing: no_night`): a night entered with Add sleep (kept on this
  iPhone) is Today's night when the tracker served none: duration and clock times on the Sleep card and its detail.
- Skip today on the check-in offer: the offer goes for that wake day (`RecoveryCheckinStore.card == .skipped`), the
  Recovery tile's helper says "Wear your device tonight.", and the Sleep card keeps "Add sleep".
- Review round 1: Health's Sleep and a sleep Focus read the added night as Today does (one night per morning); the
  added night stands in only on a `no_night` morning, never on a provisional row during a sync; deleting it shows at
  once even while the sync line says updating.
- Review round 2 (Codex): a `no_night` morning that turns pending during a sync drops the entered night on Today and in
  Health alike (the preserved layout compares the stand-in, not the raw entry); the week's sleep bars keep an earlier
  day's entered night under the same rule after midnight.
- Both hold across a relaunch on the signed-in path (tests T4, T5: two app graphs on one store file). Demo data keeps
  both in memory only, by design; the Debug toggle's footnote says so.

**Open**
- An entered night has no sleep score: the card's numeral is a dash, as for a tracked night without a score (VoiceOver:
  "Not available"). An "entered" caption would be a design call (C/T).
- Debug flag sheet: the row is one combined accessibility element, so an accessibility-driven tester activates "Use the
  platform's value" instead of the switch; by touch, two taps give Local override on.

**Blocked on the owner**
- Nothing.
