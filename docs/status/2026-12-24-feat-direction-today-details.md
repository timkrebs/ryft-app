# Direction Today details · 24 December 2026

Branch `feat/direction-today-details` on `feat/direction-day-panorama` (#284)

### Done

- Today opens native companion, recovery, daily strain, sleep and focus pages. Direct tile transitions use the existing stack and zoom namespace. Other entries push normally. Vertical pulls stay with the scroll view. Temporary focus choices leave Health and the profile alone.
- Reused the daily scores, measured nights and training adapters. Strain keeps its 0–21 scale and day-specific target when available. Coverage and quality remain distinct. The stage denominator is recorded phase time including wake. Weekly load and existing manual sleep paths remain reachable.
- The DEBUG companion pilot uses the selected character, local clock and Train's existing step goal. XP is illustrative. Water entry, failure and undo are preview-only. See docs/API_REQUESTS.md.
- Compared against the supplied detail references and the prototype in three motion modes. See docs/work/2026-12-24-direction-today-details/ABNAHME.csv. Captures are local, with demo data, outside Git.
- 369 tests in 36 suites passed, then 57 targeted tests in eight suites on the revised layout and navigation. Checked the five pages on the iPhone 18 Pro simulator, narrow layouts and AX3 in hosted views, and real gestures on the 17e simulator. All nine UI tests and make lint passed.
- PR #285 review. Reproduced the stale Sleep selection on the iPhone 18 Pro simulator at `c747c15c`. Explicit links to a focus metric already on the stack now renew only that destination in its tab. Ordinary Back keeps the local selection. The new UI regression and 14 tests across DirectionNightAndFocusDetailTests and DirectionMotionATests passed. The existing linked-details UI test initially timed out reopening Recovery, then passed in isolation on the same simulator and binary.

### Open

- The hosted harness logs appearance and navigation diagnostics, also seen before these pages. Recheck on physical hardware with VoiceOver, low power, real HealthKit readings, backgrounding mid-transition and frame pacing. Xcode Canvas and an external deep link were not exercised.
- After the preceding squash, compare the effective diff against main and repeat checks.

### Blocked on Apple, Supabase or the owner

- Owner device review and merge. Companion release, account-specific goals and confirmed XP require platform support.
