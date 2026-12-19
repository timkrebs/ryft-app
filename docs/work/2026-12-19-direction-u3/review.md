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

## Slice B: Codex adversarial review on the uncommitted tree (19 Dec), verdict needs-attention

| # | Finding | Class | Decision |
| --- | --- | --- | --- |
| 1 | The erasure warning comes from a cached grant; a newer grant elsewhere can leave the old text | 2, 1 | **Fixed** (B-fix1 §1): erasure text if any known version (grant, agreement, policy in force) is ≥ 2026-12-22 |
| 2 | A late sign-out completion can wipe the incoming account (and now its journal) | 3 | **Residual, pre-existing** (`AuthService.signOut` applies the wipe after the SDK call without a generation check): **its own ticket, high** |
| 3 | A failed journal deletion can drop off the wipe ledger | 6 | **Fixed** (B-fix1 §2): a persisted obligation |
| 4 | Removing the journal at sign-out loses pending Apple Health undos | 6 | **Fixed** (B-fix1 §3): outstanding deletes first, bounded |
| 5 | A remote sticker lookup is allowed under an unresolved policy | 1 | **Fixed** (B-fix1 §4): remote only with an open gate; local tags still queue offline |
| 6 | An NFC write can finish after consent closes | 1 | **Residual, pre-existing** (local write, nothing leaves the phone) |
| 7 | A signed-out sticker scan is lost during sign-in | 6, 1 | **Fixed** (B-fix1 §5) |
| 8 | Open scan prompts act on a stale sticker/drink snapshot | 2 | **Residual, pre-existing** (the coordinator's presentation snapshot, legacy too) |
| 9 | Hydration export pagination is unbounded | 6 | **Fixed** (B-fix1 §6) |

Flag-off path: no behavioural regression found (the review, and `ImportCoordinatorTests`, `TrainImportFlowModelTests`,
the uploader suites and the Nocturne import tests are green).
