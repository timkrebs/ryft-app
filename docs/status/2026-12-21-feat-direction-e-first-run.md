## 2026-12-21 · Direction E: the first run

PR: `onboarding: the first run (E)`

- Done. Setup interlude, Reading your data (8b), the score introduction (4 or 5 pages, Close (X), Profile replay), the
  reworked notification step, Apple Health "Not now". Three Codex review rounds (`docs/work/2026-12-20-direction-e/review.md`),
  regression tests in `DirectionFirstRunETests`. Owner's device test on his iPhone, 21 Dec: first run on a new account,
  German AX5 hyphenation, RYFT's "Not now" on Apple Health, "Don't Allow" in the iOS sheet, and the Close (X) in the
  introduction (a frame exception he approved).
- Open.
  - Arriving Health data closes an open check-in overlay and drops its unsent draft (owner not asked yet).
  - `readingDataOfflineShowsOfflineLineAndFinishes` timed out at 60 s once in a combined local run; 15.9 s alone.
  - The Intro's pending wording (plan.md, R8) stays with the owner.
- Blocked on Apple/Supabase/owner. None.
