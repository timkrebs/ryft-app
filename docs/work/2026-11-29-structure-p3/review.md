# P3 review

One code-reviewer pass (read-only, behaviour first) on the Codex draft (43a52d1). No blockers. Flag off == main
(the pushed diary and Quick log make only the daily and meals reads), no day-switch loop, account switch and Demo hold,
`navigationDestination(isPresented:)` isn't in a lazy container, strings en + de with positional specifiers, nothing
re-serialised.

| # | Finding | Decision |
|---|---|---|
| 1 | Targets saved in the editor or Settings don't reach the tab until pull to refresh | Fixed: the tab root refreshes the goals when it reappears (`refreshTargets`) |
| 2 | A failed goals or summary read counted as loaded and was cached; back online only reloaded the diary | Fixed: only successes count/cache; `scenePhase`/online call `loadDay` (flag off: still only `model.load()`) |
| 3 | After a write, the week wasn't refetched (a meal moved to another day kept the old cell); an in-flight read from before the write still showed | Fixed: `reload()` then `overview.load()`; a read from an older generation is dropped |
| 4 | The window slid one day per step back (8 reads for 14 days) | Fixed: fixed 7-day blocks ending today, today − 7, … |
| nit | Flag-off test only covers the static helper | Kept; the guard in `loadDay` is one line, read in review |
| nit | Previews have no API, so the add rows and quick actions don't render there | Kept; the UI test and the simulator screen show them |
| nit | `consumedAt` defaults to the model's creation time of day (since #155) | Out of scope; noted in the PR |

## Codex adversarial review (static), verified

| Finding | Verdict | Fix and test |
|---|---|---|
| [high] An in-flight week read blocks the refresh after a write | Confirmed (`aWriteDuringAWeekReadStartsAFreshRead` failed before) | Reads are keyed by end + generation; a write starts a new generation, so the replacement starts and the old result is dropped |
| Pending retry and Coaching saves skip week invalidation | Confirmed by reading: only the editor invalidated | Every write path already ends in `model.reload()`; it bumps `writes`, and the tab calls `overview.dataChanged()` + `load()` (targets included, so the targets editor/Settings need no `onAppear` refresh). `reloadSignalsAWrite…` |
| Stale diary totals override a fresh summary | Confirmed by reading (`reload()` keeps `daily` on failure) | `dailyIsStale` from `reload()` until a read lands; the week cell then uses the summary. `staleDiaryTotalsDontOverrideTheSummary`, `…MarksFailedTotalsStale` |
| A failed overview read suppresses recovery | Confirmed for a failed targets refresh (`aFailedTargetsRefreshIsRetriedOnTheNextLoad` failed before) | A failed read clears "loaded", keeps the last good targets. The summary part: rejected; a failed week read is never cached and retries on reconnect, foreground, day switch and pull to refresh; the strip hides by design (no extra error UI on a secondary section) |
| No week refresh at local midnight | Confirmed by reading (no trigger while open) | The tab listens for `.NSCalendarDayChanged` and runs `loadDay()`. `aReadAcrossMidnightGivesWayToTheNewBlock` pins the model side (it passed before; the trigger is view-level) |
| Meal and section kcal shown as totals when partial; paged meals | Confirmed by reading | `Energy(kcal, complete)`: an item without energy, a meal without energy or more meal pages → "· Partial" (shown and spoken); no "Nothing logged" while pages remain. `addsKnownEnergy…`, `moreMealPages…` |
