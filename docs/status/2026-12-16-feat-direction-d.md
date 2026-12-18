## feat/direction-d: RYFT Age, What's new, the remaining Profile pages, Fuel and Plus as "Coming soon" (package D)

Branch `feat/direction-d`. The owner tested it on his iPhone on 2026-12-17: steps 0–12 of the device checklist passed.
Plan, briefs, reviews and captures are in `docs/work/2026-12-16-direction-d/`.

**Done**
- Every Profile page in the live Direction shell shows the account's values or works through the existing paths, 1:1
  with its frame:
  - Profile, More and the loading frame;
  - Body and baselines, Goal, Account, Notifications, Units, Bedtime and wake, Devices and sync, Apple Health and Privacy;
  - What's new, How RYFT scores, Help and feedback, Legal and Advanced.

  The exceptions are listed in `review.md`. Withdrawal, deletion, export, the analytics opt-out and crash reports can
  be reached whatever the beta flags say.
- Class 2, in the shared models (so in the flag-off app too): a late body or notification PATCH reply no longer
  overwrites a newer GET.
- RYFT Age (`134:1165`, loading `144:2054`) from `GET /v1/age` through `RyftAgeViewModel`:
  - the locked, limited and unavailable states;
  - a bare 404 hides it;
  - reads only under a consent that names RYFT Age;
  - no countdown.

  `age.enabled` now defaults to off when the server omits it, as the contract says.
- Added after the device test, so covered by tests only: in Direction, RYFT Age is read once a burst of syncs has settled
  (5 s without a new page), and a 503 with `Retry-After` gets one quiet retry before the page changes.
- What's new in Profile and as a sheet on Today, once per installed build after an update. A fresh install doesn't show
  it. The entry covers 1.0 and 1.1 and shows the bundle's version; a later version needs its own entry in
  `DirectionReleaseNotes`. Debug builds can show it again from Feature flags.
- Fuel and RYFT Plus are built as their frames with "Coming soon". Nothing is fetched and nothing is purchased.

**Open**
- The merge of `main` (packages R and T) changed what the owner had tested, so the merged tree goes back to his iPhone:
  - Goal shows R's five goals with "Skip for now", the only way to clear a goal (this settles G1);
  - Help keeps D's form for Report a problem and Request a feature, and Share sync log copies.

  `review.md` lists how each conflict was resolved.
- The second merge of `main` (package C, 2026-12-18) goes back to his iPhone with the first: C's no-device check-in and
  Train pages now sit beside D's Fuel, What's new and Profile pages.
- Fixed after the merge review, covered by tests only: a goal save no longer delays a pending profile refresh, and the
  coach brief, What's new and the push prompt stay away while Fuel shows over Today.
- A flag-off follow-up: a workout-write permission answer for account A that arrives after a switch to B is saved under
  B (`WorkoutHealthExport.shared`).

**Verified only in the simulator and in unit and hosted tests:**
- the HealthKit write permission;
- the push permission;
- Rate RYFT (`requestReview`);
- Mail for Contact support.
