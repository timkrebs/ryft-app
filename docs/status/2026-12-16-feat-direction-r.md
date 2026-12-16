## Package R: the app reads K1, K2 and K3 (2026-12-16, RFT-232)

- **PR.** Not opened yet: uncommitted in `.worktrees/direction-r` (`feat/direction-r`) until the owner's device test.
- **Done.**
  - Goal step and Profile → Goal: all five choices write `goal_detail` (D436) when the server serves it, and read it
    back from the cached user and from `GET /v1/me`. An older server keeps the old `goal` mapping.
  - Today · My Focus: the first recognised `focus_metrics` entry with "Based on your goals"; otherwise HRV without it.
  - Recovery detail: "Compared with your usual range" with rulers from `score.drivers` (D437). Resp. rate shows
    "Stable" only from `position: within`.
  - Connected: counts from `import_coverage` (D438), with "so far" while `complete` is false. A null field shows the
    receipts.
  - All of it sits behind `app.design_direction`. The local gate is green on the working tree.
- **Verified.** Unit tests, simulator shots (EN/DE, default and AX3) compared with the frames 132:795, 138:1175, 116:494,
  133:841 and 132:1154. Device: pending the owner's test.
- **Open.** The "so far" sentence is a proposal; frame 132:1154 draws only the finished import. The Connected poll does
  not back off on repeated 5xx while the page is open.
- **Blocked on the owner.** The device test (checklist in the lead's report).
