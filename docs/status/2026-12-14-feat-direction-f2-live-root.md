## Direction F2, live root (#243)

**Done**

- Direction runs inside `RyftApp` behind the launch-latched `app.design_direction` flag. The live shell uses the
  existing auth, onboarding, workout and navigation paths and shows live status alongside unwired content.
- Retired the separate prototype host and its stored switches. Debug fixture scenarios and shake controls remain available.
- Owner's device test of the first tree passed (2026-12-14).
- First review fixes: Direction's Profile opens the existing Account and Privacy and data pages; Log out uses the
  existing guarded prompt; the live tabs attach the hydration scan surface; the tab date follows the local calendar;
  Profile and Add sleep have headings; a stale timestamp reads as the last update.
- Packages A (account) and B (the day: Today, Recovery, Sleep, Effort, Health, Devices & sync), the onboarding rebuilt
  from Figma (rounds 1–3), Apple and Google sign-in, and Today's loading state and catch-up banner, all behind the flag.
  Owner's device test passed after round 3 (2026-12-15). Details: `docs/status/2026-12-15-feat-direction-ab.md`.

**Open**

- Device check of the review fixes.
- Residuals from the first review: a superseded Today flight can overwrite the read record (late 503 after a newer
  success); a pending read-record save across an account switch; `/v1/me/sync` holds without a countdown; the Quick Add
  Start workout callback across an account switch.
- W1–W8. PR CI has no Release build (a CI change).

**Blocked**

- None.
