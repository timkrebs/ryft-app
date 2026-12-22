# HS6a: access granted late must bring the history

Brief: head architect, 22 Dec (health-sync, urgent). Branch `fix/sync-late-access-no-anchor`, from `origin/main`
`e3a35434`. Design: [design.md](design.md) (ios-architect). One ticket, one draft PR.

## Source check of the brief's claims (lead, at `e3a35434`)
| Claim | Source | Holds |
|---|---|---|
| `upload` returns `true` for an empty delta | `SyncService.swift:1105` | yes |
| the page's anchor is committed and the stream marked `backfilled` afterwards | `:1023–1024` | yes (`backfilled` only while `!backfillDone`) |
| live `commit` stores whatever anchor the page carries | `HealthStore.swift:349–352`; `HealthKitManager.swift:188/204/215` (`result.newAnchor`) | yes |
| deletions before an anchor are kept | `:1019–1022` | yes |
| "Not now" reads nothing | `:267–270` | yes |
| a foreground entry syncs only when due (5 min) | `HomeSyncModel.swift:146–163` | yes |
| Resync forgets the anchors | `:464`, `:543–555` | yes |

Not in the brief, found on the way:
- `MockHealthStore.nextPage` returns `anchor: nil` for an empty read, so no test on `main` can reproduce the trap. The
  mock gets an "unreadable" stream (design §E).
- Without read access HealthKit still returns an app's own samples: a workouts read with only RYFT's strength workouts
  is non-empty and proves nothing (design §A).
- A due foreground sync is not local-only: about six GETs and two analytics events (design §F). The floor stays 30 s.
- This Mac has Xcode 27.3; `.xcode-version` and CI say 27.2.

## Ticket HS6a-1 (owner: Codex writes; lead verifies; reviewers read)
Goal: a stream that has never handed RYFT a record keeps no anchor, installs already caught recover on their own, and
the app tries again on the next foreground entry.

Acceptance criteria (each has a test that fails without the fix):
1. Sleep and the quantities read empty (unreadable); the store then holds a night and samples older than that run;
   the next run uploads them.
2. A stream that is empty for good: `backfillDone` is set, `backlogBytes` is nil, no upload starts, no anchor is kept.
3. A read of only RYFT's own workouts commits no anchor; a deletions-only page still commits.
4. Migration, once per account: a stream with an anchor and no record ever loses the anchor; a stream with records
   keeps it; a second run drops nothing.
5. Account switch: a commit or a drop for account A while B is signed in changes nothing of B's; A's empty streams
   don't make B skip.
6. Foreground: empty first read, entry 60 s later, the read runs again; not before the 30 s floor; not when declined or
   never asked.
7. A stream with records behaves as before (existing suites stay green; three expectations change, design → Tests).

Decisions (lead):
- "Never returned a record" is `records == 0 && recentRecords == 0 && invalid == 0` (the brief's two counters plus
  invalid records, which are other apps' data and prove access).
- Floor 30 s, on `HomeSyncModel`, measured from the last complete pass. Lower costs requests on every activation for
  an account with no data; higher fails a quick Settings round trip.
- `commit` and the new `dropAnchor` take the run's account and do nothing under another scope. This closes the 19 Dec
  residual for anchors.
- Design options 2 and 3 are not taken. The phase label and Today's import row for a late history are HS6b.

Risks: the engine's commit path is the app's most sensitive line; the change is one condition, with the mock made
honest first. Three existing expectations change by design.

Out of scope: any string, `Direction/`, `DirectionLive/`, the catalogs, the pbxproj, `SyncDetailsView`.

## Order
1. Seams and red tests (mock, protocol, tests; behaviour as on `main`), run red, quote the lines.
2. The fix, run green, gate.
3. Reviews: Codex adversarial, code-reviewer, security-privacy-reviewer; fixes; second read of the fix only.
4. Push after the gate, draft PR with the device cases.
