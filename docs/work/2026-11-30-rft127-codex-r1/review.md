# RFT-127 Codex round 1: review of the fixes

code-reviewer, on `e70ecef`. Fixes 1, 2 and 4 hold. The decision on each finding:

| ID | Sev | Finding | Decision |
|----|-----|---------|----------|
| B1 | blocking | An exercise missing from a list read this launch was still held, so a workout whose exercise the platform never got waited forever (Train has no Retry in the UI yet) | **Fix.** `GET /v1/exercises` includes archived exercises (`ExerciseMatcher` filters them on the client), so an id absent from the binding's list read this launch is known missing: `POST` it. Hold only when no list has been read, or when the exercise is listed archived. That's automatic recovery (O1b, the demo list); what the user asks for (Retry, a claim: "Send to my account") may `POST`, as Retry already did. A "Send anyway" action is new UI: it goes to O2 ("Couldn't sync" + Retry). |
| S1 | should | Server holds compare wall time; setting the clock back stretches a 120 s Retry-After to hours | **Fix.** Within a launch, compare on `AppClock.uptime()`. Persist when the hold was set; on load, drop a hold whose set time is in the future or whose remaining time is over the cap. |
| S2 | should | A timeout with the path up reads "offline" | **Fix.** With a transport retry armed and the path up, `state(of:)` returns `.retrying(at:)`. Add a test that no timer is armed when the monitor reports the path down. |
| N1 | nit | The Sync details copy claims the library "doesn't list" the exercise | **Fix** the copy (en+de), after B1. |
| N2 | nit | The demo's exercise list survives a demo restart | **Fix.** Drop it in `demoModeChanged(false)` and `discardDemoSessions`. |
| N3 | nit | CHANGELOG says "RYFT asks" and mentions a Retry the UI lacks; STATUS says Retry claims | **Fix** the docs. |

Open (for O2): a workout held for an archived custom exercise waits until a Retry or "Send anyway" exists in the UI.
Open (platform): there is no create-if-absent call for exercises. A request in `docs/API_REQUESTS.md` would make the
archived case resolvable without the user.
