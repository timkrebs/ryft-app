## fix/direction-night-and-skip: a night added on a tracker morning shows on Today; Skip today keeps Add sleep

PR: see the branch `fix/direction-night-and-skip` (opened 2026-12-18).

**Done** (owner's iPhone, bundle 15, 2026-12-18: steps 1–4 "passt"; tests on the simulator)
- A tracker morning without a night (`recovery_missing: no_night`): a night entered with Add sleep (kept on this
  iPhone) is Today's night when the tracker served none: duration and clock times on the Sleep card and its detail.
- Skip today on the check-in offer: the offer goes for that wake day (`RecoveryCheckinStore.card == .skipped`), the
  Recovery tile's helper says "Wear your device tonight.", and the Sleep card keeps "Add sleep".
- Both hold across a relaunch on the signed-in path (tests T4, T5: two app graphs on one store file). Demo data keeps
  both in memory only, by design; the Debug toggle's footnote says so.

**Open**
- An entered night has no sleep score: the card's numeral is a dash, as for a tracked night without a score (VoiceOver:
  "Not available"). An "entered" caption would be a design call (C/T).
- Debug flag sheet: the row is one combined accessibility element, so an accessibility-driven tester activates "Use the
  platform's value" instead of the switch; by touch, two taps give Local override on.

**Blocked on the owner**
- Nothing.
