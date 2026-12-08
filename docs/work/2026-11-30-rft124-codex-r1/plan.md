# RFT-124 (#163) — Codex round 1 on `03220a5`

Rule (head-architect): when ownership of a persisted op from an older build is ambiguous, never send it anywhere;
quarantine it (kept on disk, shown as needing attention, recoverable). Prefer a full PUT before a COMPLETE over
trusting old queue state.

## Verified (before fixing)

| # | Finding | Verified in `03220a5` |
|---|---------|-----------------------|
| 1 | Ownerless legacy op replayed to the signed-in account | `queues()` lets `owner(of:) == nil` go through any non-demo binding; `belongs()` treats `account == nil` as the account's. A pre-list demo session (not on the list, `uploadedTo` nil) has its nil-tagged PUT/COMPLETE sent to the account. |
| 2 | `uploadedTo == demo` taken as the owner | `owner(of:)` falls back to `uploadedTo`. An account session that an older build PUT to demo (Demo data on mid-workout) resolves to demo: its demo-tagged ops are dropped at Demo off and the workout never reaches the account. |
| 3 | Migrated COMPLETE without a PUT of the final revision | A COMPLETE from an older build whose PUT was dropped or sent to another binding is replayed alone; the platform completes an older copy, and `apply(done)` overwrites newer local sets. |
| 4 | Custom exercise created mid-workout during Demo follows Demo | `queueExercise` tags the POST with the binding (`owner()`), not the workout's owner. The account workout's PUT then goes to the account without the exercise (422), and the demo op is dropped at Demo off. |

## Design

**Owner resolution** (`owner(of:)`): `s.owner`, else the demo list → demo, else nil (unknown). `uploadedTo` is
only where a copy went (the DELETE target); never the owner.

**Adoption of legacy sessions** (`s.owner == nil`, with a queued put/complete op or `pendingCompletion`): positive
evidence only: the demo list → demo; the account's session cache (`train.sessions`, only while the binding is an
account, never inside `demoModeChanged`, where the cache is still the other side's) → that account. Resolved:
`s.owner` is written; all of its put/complete ops (any binding, not one in flight) are replaced by a PUT then a
COMPLETE (when it was pending; body weight from the old op, else the session) for the owner; a custom exercise it
uses that is queued only for another binding is queued for the owner too, ahead. Unresolved: **quarantined**.
Runs at launch (the deferred step), at the start of every drain, and in `demoModeChanged` / `discardDemoSessions`
before anything is dropped.

**Quarantine**: never sent through any binding; its ops are kept (Demo off doesn't drop them); `state(of:)` is
`.failed` with a local "owner unknown" attempt; `quarantinedCount` is observable; Sync details → Workouts says so
and offers to send them to the signed-in account (`claimUnownedSessions()`, an account binding only, never demo or
signed out). `retry(sessionID:)` on one claims it the same way. A claim is the user's positive evidence.

**Completion answer**: sets are merged with `SessionMerge` (the later `updated_at` wins, local on a tie); the
platform's fields come from the answer. A local set newer than the answer's (or missing from it) queues a PUT.

**Exercises**: `queueExercise(_:forSession:)` / `TrainLibrary.createExercise(_:forSession:)`: the POST is tagged
with the session's owner, queued ahead of its PUT. The session's add and replace sheets pass the session's id.

## Tickets
One owner (sync-engineer): the service, the plumbing, the Sync details line, strings (EN + DE), tests. Reviewers:
code-reviewer, security-privacy-reviewer (data reaching the wrong account).
