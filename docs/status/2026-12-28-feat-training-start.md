## 2026-12-28 · Training start and sport favorites

Branch `feat/training-start`

### Done

- Started [A1](../work/2026-12-28-training-delivery/README.md) with separate permissions for starting and logging. Keep the existing strength paths and return to a running workout. Hide empty starts when only logging is available.
- Grouped 23 existing sports in ten categories. Show the recording mode on start, keep recent choices separate from favorites, and use local account preferences for pinned sports. The strength start sheet includes up to three other quick choices, favorites first.
- Wrote the [platform assignment](../work/2026-12-28-training-delivery/Plattformauftrag.md) for P1–P3. No platform, network model or rollout changes.
- Compared the German and English previews in a 393 × 852 simulator window with frame 133:1278. The new mode subtitles and separate 44 pt star controls extend those rows. Hosted tests cover manual-only entry, pin/unpin, plan, free start, repeat and resume.

- PR #322 follow-up. The picker observes a presentation revision and reads account preferences directly. Moved the interactive sample to Preview. The two captures still match byte for byte. All 78 focused tests passed including the live state guard and the previously timed-out pull test. The earlier isolated eight-suite run passed the workout finish flow.

### Open

- A-01/A-02 still need device acceptance and the remaining 35 catalog decisions. A2 and A3 depend on the platform contract and fixtures. A-03/A-04 require the Padel and watch-import integration run on two devices. No live backend, HealthKit, background GPS or physical device verification in this change.

### Blocked on Apple, Supabase or the owner

- None for this picker change. Keep rollout closed pending P1, platform support and A4 acceptance.
