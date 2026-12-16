# #243 review: Codex adversarial review against origin/main (2026-12-15, lead triage)

Codex reviewed `e3304f73` against `origin/main` and reported 8 blockers and 4 residuals. The lead's triage under the
stop rule (fix: an open F2 finding, a defect, a wrong number or a privacy issue; a fix that changes the iPhone waits for a
device round):

## Fixed in `659f454f` (no visible change)
- **2: privacy, class 8.** The rejected Google callback's log line logged any short word in a name's place: a bare
  fragment, an unknown item name, the path, an unknown `error_code`. It now logs only allow-listed words (Supabase's
  parameter names and error codes, the expected scheme, host and path) and `?` for anything else. Test:
  `AuthServiceTests/rejectedGoogleCallbackShapeLogsOnlyKnownWords`.
- **6: flag-off defect, class 2.** A detail requested before a range read always took the range's score, even when the
  detail's own score was computed later, so a rescore between the two reads was lost (on `main`, the later detail
  wins). The range's score is now kept only when the detail's isn't newer by `computedAt`. Test: `LateDetailScoreTests`.

## Open: needs a fix and a device round (next session)
- **4: defect.** Consent's Back signs out an email-only account without the add-a-method warning, and Account offers no
  email. This is behind the flag (Debug only). Fix: the guard that invite and account-hint already use.
- **7: defect, class 2.** After the first save, an open Effort model ignores newer server ratings (`hasWritten`), so
  reopening Effort shows this phone's older value. Fix: seed only from a rating newer than the acknowledged write.
- **10: wrong number, class 10.** When Today has no HRV, Health's HRV trend can join SDNN and RMSSD days into one line.
  Fix: one metric per series (the latest known), and break the line at a switch.

## Residuals (not blocking)
- **1:** a HealthKit page that passed the sync gate can still leave after a withdrawal starts (encoding, App Attest or
  a 503 retry in between). The code is shared and already on `main`, not this diff. Ticket for sync-engineer and
  ios-architect: recheck consent at dispatch for every stream.
- **3:** neither Consent nor About you shows the policy version it records. The coordinator records the server's
  current version and rejects a version change on screen. Showing the version is a design decision (the Figma frames
  have no caption); the head architect decides.
- **5:** the account-recovery hint shows the last sync date from B's own `/v1/me` (a server hint, already on `main`).
  It shows no ID, email or health value. Whether the server should serve it is a platform question.
- **8:** a 429's `Retry-After` doesn't hold Effort's Save; it says "try in a minute" and allows a retry at once.
- **9:** after a failed online refresh, recent cached values carry no "last updated" label until the cache is old enough
  (shared status policy).
- **11:** history plots (HRV and RHR trends, sleep and oxygen bars, recovery history) are hidden from VoiceOver, with no
  summary in their place.
- **12:** in Demo data across midnight, Today maps measurements by the app clock, while Train and Health use the frozen
  mock day.

## Q1, F2's first-review findings: all hold
Privacy controls are reachable from Profile; Log out uses the guarded prompt with queued records; the tab date follows
the local calendar, with a midnight test.
