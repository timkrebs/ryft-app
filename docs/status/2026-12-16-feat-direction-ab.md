## 2026-12-16 · Direction round 4 (R4, RFT-221): onboarding and Today 1:1, Connect pages Coming soon, Today shows today

PR: the round 4 PR from `feat/direction-ab` (plan `docs/work/2026-12-15-direction-round4/plan.md`).

- **Done (device-tested by the owner, "passt"):** Consent and About you 1:1 with the just-in-time sex-and-weight consent
  sheet; step 6 picks one wearable; Garmin 7a and Suunto Connect 1 cards with a dimmed button, "Coming soon" and "Use
  Apple Health instead"; Today's Recovery and Strain tiles 1:1; Today shows the current day only, without the
  "Calibrating · 0 of 7 nights" and date lines (cherry-picked from `fix/direction-today-only`).
- **Open:** every spec state per screen (loading, empty, missing, error, offline, calibrating), motion, haptics and
  Reduce Motion are not all seen yet: packages M and H. The real connect flow (`GET /v1/me/connections`, OAuth) is a
  later round.
- **Blocked on Apple / Supabase / owner:** nothing.
