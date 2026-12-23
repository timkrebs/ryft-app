# HS6a: an empty anchored read commits no anchor (late Apple Health access)

## Problem
`SyncEngine.drain` commits every anchored page once `upload` returns `true`, and `upload` returns `true` for an empty
screened delta (`SyncService.swift:1105`, `:1023`). Live `commit` stores `archive(result.newAnchor)`, which HealthKit
returns for an empty read too (`HealthKitManager.swift:188/204/215`). A read made without read access gives an empty
page whose anchor is the end of the store, so a grant afterwards reads only what is newer. Installs already caught keep
that anchor for good.

Refinement: without read access HealthKit still hands an app **its own** samples. A workouts read can therefore be
non-empty (RYFT's strength workouts) and still be blind. The decision has to ignore own workouts.

## Constraints
Sync design unchanged (anchored queries, page → upload → commit, delivery, BG tasks). Change only `Ryft/Sync/`,
`Ryft/Health/`, `Ryft/Environment/HealthStore.swift` and tests. No strings, no UI, no pbxproj. `SyncIndicatorState`
lives in `Ryft/StateMachines/`, which is out of scope, so the new constant goes on `HomeSyncModel`.

## Options
1. **Brief's rule (chosen).** Skip the commit only while the stream has never returned anything. There is one
   persisted predicate, and anchors of streams with records behave as before.
2. **Never commit a page with no foreign record and no deletion.** No predicate is needed, and it also covers access
   revoked later (today that commits the end anchor, so data written in the gap is lost when access comes back). The
   cost: an anchor stays older while nothing arrives, and more test expectations change. A follow-up if the lead wants it.
3. **Read anchors from `HealthProbe.visibleTypes` (proof of access).** That is a second read path per run and still
   only a heuristic. Rejected.

## Design
**A. The decision in `drain`.** It sits at `:1013–1027`, inside `if case .anchored = mode`. Before `upload` (`:1006`),
capture `let firstRecords = !(state.streams[id]?.hasReturned ?? false)`, then:
```swift
let foreign = Self.withoutOwnWorkouts(page.delta)          // raw read minus RYFT's own workouts, NOT the screened delta
let blind = firstRecords && foreign.isEmpty && page.deleted.isEmpty
if !blind { health.commit(page, for: stream, account: account) }
```
- `StreamProgress.hasReturned` is `records > 0 || recentRecords > 0 || invalid > 0`. Invalid records are other apps'
  data, so they prove access. They also keep the migration from re-reading such a stream and counting its `invalid`
  twice.
- The decision keys on `foreign` (before `SyncScreen`). A page of only invalid records is not blind: it commits, and
  `invalid` counts it once. A page of only own workouts is blind: it is read again next run, which costs one query.
- `page.more` plays no part. A blind page with `more` (a full page of own workouts) still hands its anchor to the
  in-run cursor (`:996`), and the next foreign page's commit covers it.

**B. Progress.** On `!page.more`, a blind page still sets `backfilled = true`, so an empty-for-good stream (SpO₂ on a
Garmin) counts as drained and `backfillDone`, `remaining` (`:219`, `:929`) and the sync line close as today. Two
changes ship **now**:
1. Drop the `!state.backfillDone` guard at `:1024` and write `p.backfilled = !page.more ? true : (firstRecords ? false : p.backfilled)`.
   A stream whose history arrives after `backfillDone` counts as not drained until its last page.
2. `stopped()` (`:928`) computes `backlogBytes` when `!backfillDone || !remaining.isEmpty`.

With both, a background stop mid-history gives `backlogBytes` an honest estimate, and `BGProcessingTask` waits for
power. **Known residual:** the phase stays `.incremental`, so Profile does not say "Importing the last 90 days" and
Today's first-import row does not reopen (`TodayViewModel.isImporting` keys on `backfillDone`). Fixing that is a UI
change, for the later PR on the hook (§F).

**C. One-time migration.** New field `SyncEngineState.blindAnchorsDropped: Bool`, read with `decodeIfPresent ?? false`
so older states decode. It runs in `SyncEngine.run` right after `load` and before the `recentDone`/`hasAnchors` line
(`:863`). By then `SyncService.run` has already called `migrateLegacyAnchors()` (`:305`), so legacy anchors are in the
account's keys, and `resetForFullResync()` (`:307`). The step:
```swift
if !state.blindAnchorsDropped {
    for s in health.streams where !(state.streams[s.anchorID]?.hasReturned ?? false) {
        health.dropAnchor(for: s, account: account); state.streams[s.anchorID]?.backfilled = false
    }
    state.blindAnchorsDropped = true; persist()
}
```
- `recentDone` is persisted as `true` on caught installs, so dropping their anchors does not reopen the first-score
  window.
- `resetForFullResync` keeps the flag, and a wipe clears it, which is harmless because nothing is left to drop.
- Iterate `health.streams` and not every `SampleType`. A body-mass anchor left from sharing that is now off stays where
  it is (residual). Iterating every type would also drop the synthetic `.sleep` seeds that a dozen tests rely on.
- New protocol method `func dropAnchor(for stream: HealthStream, account: String)`. Live, it removes
  `anchorKey(stream.anchorID)` after the scope guard (D).

**D. Account guard.** `commit(_:for:account:)` and `dropAnchor(for:account:)` get an explicit account. Live checks
`AccountScope.current(defaults)?.caseInsensitiveCompare(account) == .orderedSame` (as `stopBodyMass(for:)` does) and
does nothing otherwise. The engine passes `context.account`. This closes "a late upload stores A's anchor under B".
Reads are already fenced by `declined` (`owner.isCurrent`, `:333`). `hasAnchors` and `nextPage` stay call-time-scoped
(residual, same fence). `MockHealthStore` needs the account dimension for an honest test: `var scope: String?`
(nil = one shared bucket, so the existing tests stay as they are), with `position` keyed `[scope ?? "": [HealthStream: Int]]`.
A commit or drop for another account is a no-op. Keep `commit(_:for:)` as a mock-only convenience in the current scope.

**E. Mock fidelity.** Add `var unreadable: Set<HealthStream>`. For such a stream, `nextPage` returns
`HealthPage(delta: HealthDelta(), anchor: Self.anchor(queue.count - 1), more: false)`, the end of the store. A commit
of it moves `position` to `queue.count`, so the scripted pages are never handed out after the stream becomes readable.
With today's engine the trap test fails, as it should. Exhausted readable streams also return the end anchor and not
`nil`, as live does: commit lands on the same position, so the existing tests are unaffected.

**F. Starved foreground.** `SyncService.healthStarved: Bool` is computed, never stored. It is
`!env.isDemo && !settings.healthIntroDeclined && health.streams.filter { $0 != .workouts }.allSatisfy { !(engineState.streams[$0.anchorID]?.hasReturned ?? false) }`.
It is also the hook asked for in rule 5. `checkForeground` evaluates it after `accessStatus`, which `checkForeground`
already performs:
```swift
let age = lastSync.map { now.timeIntervalSince($0) }
let starvedDue = access == .asked && upload.healthStarved && (age.map { $0 > Self.starvedFloor } ?? true)
let recent = !starvedDue && (age.map { $0 <= SyncIndicatorState.foregroundInterval } ?? false)
// … and `if starvedDue { return .foregroundDue }` before the final check
```
- `starvedDue` skips `refreshHomeStatus`, so the due run does not read the status twice.
- `access == .asked`: a grant in Settings needs the prompt to have run first.
- `static let starvedFloor: TimeInterval = 30` goes on `HomeSyncModel`.
- An empty pass updates `settings.lastSync` (`:377`), so the floor holds. `lastSync` here is
  `appleHealthLastSync` (`max` of the phone's and the server's), which suits it.
- Nothing in the way swallows the run: `foregroundBinding` only blocks the bootstrap re-entry (`checkedSince != nil`),
  `active` and `foregroundCheck` join a run that reads HealthKit anyway, `runHomeSync(.appActive)` joins an uploading
  run or queues one rerun, and `enterForeground` clears `inBackground` first.
- **On 30 s:** a due foreground run is not "local queries only". It goes through `pullToRefreshRun`, which makes about
  six GETs (today, history, me, readiness week, insights and the coordinator's status read) and two tracked events
  (`sync_triggered`/`sync_completed`, `.autoForeground`). 30 s is still fine, because each activation already costs
  about that much at the 5-minute cadence and a person who never grants foregrounds a few times an hour at most. Do not
  go lower. Go to 60 s if the analytics volume matters more than a quick Settings round trip.

## Migration steps
1. Add `hasReturned`, the field, the decode and the drop to `HealthStore`, the live store and the mock.
2. Add the `commit` account parameter and the guard.
3. Add the blind skip and the `backfilled`/`stopped()` changes.
4. Add the migration.
5. Add `healthStarved` and `checkForeground`.

## Tests
New:
- The trap: sleep is unreadable, run, then readable, run, and the history is uploaded. Fails on `main`.
- An empty-for-good stream: `backfillDone`, `backlogBytes == nil`, no anchor.
- Own workouts only: no commit.
- A deletions-only page commits.
- The migration drops only anchors without records, once, and does not reopen `recentDone`.
- A commit or drop for account A under scope B does nothing.
- A late history after `backfillDone` that is stopped in the background gives `backlogBytes > 0`.
- `checkForeground`: due after 30 s while starved, not before, not when declined or `.notAsked`.

Expectations that change:
- `SyncSeamTests.drainsEveryStreamAndCommitsAfterUpload`: `committed == [hr, hr]`.
- `SyncEngineTests.aFirstSyncSendsTheLastDaysFirst…`: `[hr, hr, .sleep]`.
- `SyncEngineTests.anAccountWithAnchorsSkipsTheRecentWindow`: the seeded `.workouts` anchor is dropped. Seed
  `blindAnchorsDropped` (or a record).
- Check `TodayPendingPathTests.anUploadThatEndsAfterTheAccountWentKeepsNoneOfItsDays` and the setup at
  `DirectionLiveRefreshTests:281`. Both seed a zero-record anchor on an in-stream heart-rate stream, so the first run
  now reads the (empty) recent window first.
- Unchanged by design: `SyncDetailsTests.streamsComeInDrainOrder…` (sleep still `backfilled`), the SyncScreen tests,
  `workoutsRYFTWroteAreNotUploadedAgain` and the declined and attest tests.

## What could go wrong
- An account that is empty for good runs one 90-day empty query per blind stream per run. That covers deliveries too,
  which only fire for observed types. Negligible.
- Sleep whose HealthKit values all map to `nil` (`sleepStage` default) counts as blind and is re-read each run. Harmless.
- The read-ahead is unaffected: cursors carry uncommitted anchors (`:996`), the next stream starts at `after: nil`, and
  a 413 re-read never involves an empty page.
- `hasAnchors` stays `false` for an account whose every read is blind. Its only reader (`:863`) is moot once
  `recentDone` is persisted.
- Outcomes become `.nothingNew` more often in logs. Delivery completion is unchanged.
