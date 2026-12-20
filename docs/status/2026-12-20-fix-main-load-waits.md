## fix/main-load-waits: main red under load: Direction's re-tap test and PlusStore's waits

PR: see the branch `fix/main-load-waits` (opened 2026-12-20).

**Done** (simulator only; test-only change, nothing reaches the iPhone)
- `DirectionStateFlowTests.loadingVisits` hung under load (`.recoveryDetail`, `.ryftAge`: "populated today" / "left
  ryftAge" never came). Cause: the test. `selectTab` tapped in the same run loop turn as the accessibility read that made
  SwiftUI apply the pushed page's loading-to-content swap, and `NavigationStack` drops a pop written into that commit.
  A touch is its own turn, so the shell's re-tap pop is fine. `selectTab` now pauses one poll before it taps.
- `reselectTodayRightAfterLoading` (new): re-taps Today in the turn right after the commit that applied the page, the
  earliest a touch can land, and Today's root comes back. The same tap inside that commit was red 5 of 5.
- `plusEventually` waits up to 30 s (was 4 s): it took 3–4 s routinely under load on CI.

**Open**
- The shell keeps a NavigationStack limitation: a pop written in the middle of a commit that applies a pushed page's
  update is lost. A dock tap can't land there. One programmatic pop is unproven: Health's path is reset from
  `.onChange(of: age?.visibility)` (`DirectionAppShell.swift:282`) when RYFT Age turns unavailable while open; it needs a
  hosted test of its own (Codex review 2).
- Residual short waits left as they are (brief): `StoreResetTests:833`, `ViewModelTests:1110`, `PlusStoreTests:949`,
  `PostHogSinkTests:633` and `:1017`.

**Blocked on the owner**
- Merge: the owner's word.
