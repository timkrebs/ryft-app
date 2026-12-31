## 2026-12-30 · Companion illustration and motion

PR #380 · `feat/companion-ink-motion`

### Done

- Based this change on the merged companion journey in PR #368. Rebuilt the six cartoon portraits in SwiftUI Canvas with projected joints, headwear clipped to the silhouette, separate gaze and body tracking, and individual gestures. Shared the new drawing with the day poses and staged forms. Kept Pli's jumping jack timing.
- Today retains its briefing action and gains a sparkle button. The lake is a local preview with greeting, listening, celebration, touch tracking and pause. Listening is a gesture. There is no audio capture. The unranked illustration uses the prototype's signature look (stage 10). The journey keeps its actual level.
- Updated the welcome carousel and reduced-motion behavior. Checked German simulator captures against the approved prototype and Direction tokens. The older Today design frame has no corresponding lake view.
- Added regression coverage for motion, clear frame edges, separate stages and access to all six characters through Today. The test gallery renders the same Canvas drawing as the app.
- Verified 119 focused tests across 19 suites and four UI tests on the iPhone simulator. All 180 day poses, 30 stage portraits and 390 jump samples passed. Adjusted the framing for Loop and Moa at level 30 after catching two cropped details. The simulator Release build, project lint, changed-file SwiftFormat and manual seed check (173 exercises) passed.
- Reproduced the app-icon source scan failure from CI, renamed two ambiguous portrait helpers and left the scan intact. The expanded run passed 172 tests in 21 suites and four UI tests, including the profile form that had timed out. The rendered animation and three stills matched byte for byte.
- Integrated #375, checked the exact union of 3,525 keys and repeated the 172 focused tests and four UI tests successfully.
- Integrated Today choices from #379 after the profile identifier timeout in CI. Verified 3,553 strings, 181 focused tests and six UI tests. The profile identifier case also passed three isolated repetitions. The animation remained byte-identical.
- CI passed for fe1bf1b8. Reconciled the three new strings in #376 and verified the merged catalog contains exactly the union of 3,556 keys.

### Open

- Verify touch response and frame pacing on a physical iPhone, including Low Power Mode.

### Blocked on Apple, Supabase or the owner

- Account-level companion choice, XP, and memories remain subject to the existing platform agreement in docs/API_REQUESTS.md. Trying a character at the lake has no effect on a profile or awards. No platform changes.
