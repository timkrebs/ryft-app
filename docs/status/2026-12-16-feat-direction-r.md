## Package R: the app reads K1, K2 and K3 (2026-12-16, RFT-232)

- **PR.** `feat/direction-r` → `main`: "direction: goals, usual ranges and import counts from the platform (K1–K3)".
- **Done.**
  - Goal step and Profile → Goal: all five choices write `goal_detail` (D436) when the server serves it, and read it
    back from the cached user and from `GET /v1/me`. An older server keeps the old `goal` mapping. The Goal step lists
    round 4's five choices; a saved goal outside them is not pre-selected.
  - Today · My Focus: the first recognised `focus_metrics` entry with "Based on your goals"; otherwise HRV without it.
  - Recovery detail: "Compared with your usual range" with rulers from `score.drivers` (D437). Resp. rate shows
    "Stable" only from `position: within`.
  - Connected: counts from `import_coverage` (D438), with "so far" while `complete` is false. A null field shows the
    receipts, in round 4's rows.
  - Merged with round 4 (#249): round 4's layout and copy, R's data. All of it sits behind `app.design_direction`.
- **Verified.** Unit tests, simulator shots (EN/DE, default and AX3) compared with the frames 132:795, 138:1175, 116:494,
  133:841 and 132:1154. Device: the owner tested R alone (bundle 3) and the merge with round 4 (bundle 4) on
  2026-12-16, both "passt".
- **Open.** The "so far" and "Still importing…" sentences are the lead's proposal; frame 132:1154 draws only the
  finished import. The Connected poll does not back off on repeated 5xx while the page is open.
- **Blocked on.** Nothing.
