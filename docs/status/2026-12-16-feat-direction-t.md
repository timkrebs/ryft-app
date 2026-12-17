## feat/direction-t: Today's headline, the Strain tap, the check-in offer, the beta's welcome card (package T, RFT-226)

PR: not opened yet (device first; branch `feat/direction-t`).

**Done** (simulator-verified 2026-12-16; owner's device test pending)
- Morning briefing from the day's Recovery band (High from 67, Moderate 34–66, Low under 34; the band pill's
  thresholds): three fixed sentences (D1), English and German; hidden without a Recovery number, while calibrating and
  for a check-in estimate. The coach's daily brief wins when `today.recommendation` is on and today's brief is served.
  Recovery detail banner by band (`133:841`). Tap → Recovery detail.
- Strain tile → Train · Load (`.trainLoad`; the live page is whatever Train · Load shows today).
- No-night morning on a device account (`recovery_missing: no_night`, kept in the day cache now): the Recovery tile says
  "No night data" with a helper; with `GET /v1/recovery/status` `needs_checkin` for today and `recovery.checkin` on
  (remote or local override), the check-in banner of `139:1231` takes the briefing's place and opens the morning
  check-in. Flag off: no offer, helper "Wear your device tonight." The Sleep card says "No sleep recorded" (no bare
  dash) and, with the offer, "Add sleep", which opens Add sleep (follow-up 2026-12-16).
- Head architect D9: the welcome card opens the live Help and feedback page as wired; Train · Load's live page comes
  with package C.
- Welcome card (D8) in the announcement slot of `157:1782`, opens Profile → Help and feedback; closed per account on this
  iPhone (`Settings`, key `direction.welcome.closed.<account>`). The live Help and feedback page's rows now work (mail to
  support with the row's title as subject; share the sync log = Copy diagnostics' text).
- Debug: Feature flags → "Demo data: a morning without a night (relaunch)" (`RyftDemoNoNight`, demo platform
  `.noNight`).

**Open**
- Strain's target band shows "Not available" in demo data (no `strain_target` served); unchanged.
- The mock sleep range without today's night crashed the flag-off check-in UI walkthrough once; kept to the Debug
  toggle's `.noNight` demo only. Root cause not found.

**Blocked on the owner**
- Device test (checklist in the lead's report).
