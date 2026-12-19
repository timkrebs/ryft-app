## feat/direction-m0-refresh: pull to refresh that feels fluid (package M, slice M0)

PR: `direction: pull to refresh with the system control, one tick, no jump (M0)` (branch `feat/direction-m0-refresh`).
Device-tested by the owner on 2026-12-18 around 08:00 (bundle 16: Today, Recovery and Health, with and without Reduce
Motion): "passt".

**Cause** (measured before the change): S's pull was a custom overscroll detector. Nothing followed the finger, and
the refresh and haptic fired only on release. The page bounced straight back while about 1.2 s of refresh work ran on
the main thread, and then the banner appeared without animation and pushed the cards down.

**Done**
- The system `.refreshable` on every Direction pull: rubber band, an indicator that follows the finger, a trigger
  mid-drag. Refresh work waits until the finger is up (`DirectionPullGate`). The page holds while the refresh runs
  (capped at 3 s) and settles with the system's own animation.
- One light haptic per pull at the trigger (§0.6), through `sensoryFeedback`. The VoiceOver "Refresh" gives none.
- One indicator: while the system spinner shows, the pulled page's banner (and the glass's backdrop copy of it) hides
  its routine "Updating"; a banner already up goes when the spinner starts. Every other page, including one you
  switch to mid-pull, keeps its banner. Offline, error and catch-up still show. Values on screen are still kept
  during the refresh (`preserve` reads the raw line).
- VoiceOver hears the refresh again, as before this PR: "Updating" after a pull, then "Synced" when the pull brought
  new numbers (the presenter is fed the unfiltered line; `DirectionLivePullAnnouncementTests`).
- The banner slides in and out with §0.5 `banner` (0.25 s) only in the presenter's own change, so the cards below
  move with it. Under Reduce Motion nothing moves (§0.5 rule 2). An account switch or a dismissed cover removes it at
  once.
- `Ryft/Direction/Design/DirectionMotion.swift`: the M token file, holding the tokens this slice uses (`stateSwap`,
  `banner`, `collapse`).
- Measurement tools: Debug-only `-RyftFrameLog YES` (`DebugFrameLog`, os_log category `perf`), and the opt-in
  `DirectionPullPerformanceUITests`.

**Numbers** (simulator, iPhone 17 Pro, iOS 27.2, demo Today, XCUITest slow pull, 5 pulls). Before: 52 hitches and
1.58 s of hitch time per pull. After: 41 hitches and 1.09 s. Control (a short pull with no refresh, which is
XCUITest's own overhead): 13–14 hitches and 0.4 s in both runs. After the change, the remaining stall sits under the
held spinner and not in the bounce-back, and it ends about 2.5 s after the trigger, where it used to trail for up to
6 s.

**Open**
- About 0.7 s of main-thread work per refresh remains (the live root recomputes on every observable change): a job
  for package M with performance-profiler (§0.5 rule 5).
- `DirectionValueMotion.animation` (numbers, 0.24 s) is not yet §0.5's `value.change` (0.35 s ease-out). The other
  §0.5 tokens come with the slices that use them.
- Profile's own cover-header banner slides as well; Profile wasn't part of the owner's finding.
- Residuals from the reviews:
  - VoiceOver says "Synced" only when the pull changed the day's numbers. That was also the rule before this PR.
  - The pull target names a kind of page, not one instance. With Sleep open in both Today's and Health's stacks, a
    pull in one and a tab switch during it hides "Updating" in the other too. That takes a page-instance identity.
  - Held past the trigger, the drag shows the spinner and the banner together until release, because the run starts
    when the finger lifts (`DirectionPullGate`). Fixing it means signalling the trigger ahead of the run.
  - A hidden "Updating" leaves at once when the pull ends with nothing new; it returns at once if the sync continues.
  - Two older tests don't fully pin the live path, and the Debug frame log counts time in the background as well.

**Verified on the device:** the feel, the one tick and the settle, with and without Reduce Motion (D1, D2; owner).
**Verified only in the simulator and tests:** the hitch numbers above; Train and Profile's pages weren't walked on the
device.
