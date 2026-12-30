## 2026-12-30 · Companion journey

PR #368 · `feat/companion-journey`

### Done

- Updated [API requests](../API_REQUESTS.md) and weekly acceptance examples for individual targets, exact shares, preserved awards and private visits.
- Specified the [isolated demo path](../work/2026-12-30-companion-journey/README.md) for a first goal, a missed response over the week boundary and a return to the lake.
- Built the Debug-only reference week with activation, Monday scheduling, explicit rest, pause, exact XP and retained high-water marks. A durable synthetic queue models an offline restart and receipt loss.
- Added local companion choice, shared progress, a Today entry, an optional Pli visit and per-character recall in English and German. The existing level animation runs only after a confirmed simulation result.
- Checked the initial German simulator screen and first confirmation against Direction components and tokens. No dedicated journey frame in the Figma index. Project lint, SwiftFormat for the touched files and the separate platform seed check passed.
- Added six individual, tap-directed greetings to the illustrated week. The animation samples the existing 2D rig. A new target blends from the current pose and has no effect on XP or history.
- Verified 116 focused tests in 18 suites and a German simulator walkthrough on iPhone 17. Reviewed the weekly goal, the saved lake choice after relaunch and two poses of each character. No real device or production writes.
- Addressed both CI findings. The live sheet uses the shared presentation root and the weekly counter stays still under Reduce Motion. The simulator passed 119 focused tests, the separate presentation scan and the German walkthrough again. Reviewed the updated weekly card after confirmation.

### Open

- Verify the signed-in flow on two test devices once the platform supports it. The simulator models distinct senders and provider imports locally.
- Follow-up work includes private albums, deletion, habit reset, other locations, character-specific visits and the post-level-30 journey.

### Blocked on Apple, Supabase or the owner

- Platform agreement on eligibility, onboarding handoff, weekly writes, replay, progression and private visits. No production authorization, signed-in writes, HealthKit changes or platform edits.
