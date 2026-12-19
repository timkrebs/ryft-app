# U3 review log

## Slice A: Codex adversarial review on the uncommitted tree (19 Dec), verdict needs-attention

| # | Finding | Class | Decision |
| --- | --- | --- | --- |
| 1 | Discard offered during an active upload; `discard(savedJob:)` can't retract an accepted request | 6 | **Fixed** (A-fix1 §1): only in the legacy states, only on a quiescent job |
| 2 | `checkExisting` reads can run with another account's credentials after a switch, and without the consent check | 3, 1 | **Residual, pre-existing** (shared uploader, not in this diff): its own ticket |
| 3 | A paused import can't be reached again with Direction on: no import or resume entry in the Direction tree | 6 | **Owner decision** (the brief: draw no entry). Debug-only row for the testers (A-fix1 §5). A production entry needs a Direction Profile row and Train's resume rows (frames 259:4256 ff. exist) |
| 4 | Embedded legacy fallbacks (bodyweight question, match rows, paused/rejected results) at ~1.1:1 on Direction white | 10 | **Fixed** (A-fix1 §2): their own Nocturne surface |
| 5 | A refused job save at start is reported as a successful start | 6 | **Residual, pre-existing** (shared start path): its own ticket |
| 6 | An older file read can supersede a newer replacement | 2 | **Residual, pre-existing** (load ordering): its own ticket |
| 7 | Open history / Open plan only dismiss in Direction (`requestedRoute` not read) | 10 | **Residual, pre-existing** (already noted in the sweep; N14 not built) |
| 8 | "Keep on this iPhone" hides the later-upload sentence at default sizes | 10, 1 | **Fixed** (A-fix1 §3) |
| 9 | Sheet controls below 44 pt after iOS 26's floating-sheet scale | 10 | **Fixed** (A-fix1 §4) |

Flag-off path: no behavioural regression found (the review, and `ImportCoordinatorTests`, `TrainImportFlowModelTests`,
the uploader suites and the Nocturne import tests are green).
