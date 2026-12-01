# RFT-127 (#164): Codex round 1

Base: #164 at `8cefb71`. #163 (RFT-124, `fix/train-op-owner`) wasn't merged when this round started, so its branch is
merged into #164 (`9cbe590`): #163's ownership rules apply here and #163 merges first.

Rule (#163's): recovery uploads an older build's orphan only with positive evidence of its binding (owner on record, the
demo list, the account's session list read this launch). If the evidence is ambiguous, the session is kept locally,
quarantined and never sent.

| # | Sev | Finding | Fix | Owner |
|---|-----|---------|-----|-------|
| 1 | high | O1b sent pre-#121 demo workouts to the account | O1b re-queues only sessions with a known owner; owner-less ones take #163's adopt-or-quarantine path | sync-engineer |
| 2 | high | A surviving legacy `complete` overwrote newer local sets | Legacy queues are reconciled by op kind: `PUT` of the current document before any completion; the recovered ops are saved in one save | sync-engineer |
| 3 | medium | Recovery re-`POST`s custom exercises (an upsert that un-archives, T12) | `POST` only when the exercise is known to be missing; otherwise no `POST` and the workout is held with a local reason | sync-engineer |
| 4 | medium | Retry-After bypassed by an edit, Retry or relaunch | Server-directed deadlines persisted per binding; a binding-wide 429 deadline that edits and Retry don't reset | sync-engineer |
| 5 | medium | A transport error after a timed 5xx retry ended the retries | Capped retries on the app clock while the path is satisfied | sync-engineer |

Acceptance: every finding has a test that fails without its fix (older-build fixtures for 1–2, `TestClock` for 4–5).
The Train test classes pass locally, with zero warnings, and `make lint` passes. CI is green on #164. No merge.
