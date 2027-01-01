## 2027-01-01 · Four animated tab landscapes

PR #398 · `feat/filigree-landscapes`

### Done

- Bundled the four full-resolution illustrations from the approved filigree prototype. Ported its 12-second animation to SwiftUI Canvas at 30 fps. The original drawing and its highlights share one crop. No video files, new packages, data access or remote calls.
- Added birds, moving highlights and lake reflections to Today, a light along the lime running lane to Training, a falling leaf and pollen to Nutrition, and breathing arcs and concentric ripples to Health. Preserved the existing companion and diary gates. The Nutrition preview remains read-only. Reused the local breathing exercise on Health without a tracker.
- Kept the clock scoped to the illustration. Offscreen tabs, covered screens, inactive scenes, Reduce Motion, VoiceOver and the shell's Low Power Mode policy pause playback. Large text gets separate space above the illustration.
- Reviewed the German tab captures against the approved artwork and the surrounding Direction frames 148:1649, 148:1774, 148:1864 and 148:1958. The older frames predate the new landscapes.
- Passed 148 targeted tests in 16 suites on an iPhone 17 simulator, including the no-tracker breathing sheet, diary gating, accessibility layouts and the exact loop endpoint. Debug and Release simulator builds and project lint passed. The narrower crop was verified in the final Debug run.
- Added previews for birds and water reflections and for all four narrow cards. Both use the shared Direction theme. Reran the preview catalog and retired token scan alongside the landscape tests after addressing CI findings.
- Each landscape's first frame differed from the corresponding 0.02-second prototype reference by less than one 8-bit value per RGB channel on average. Checked all four animated drawings together in a 360-frame local preview.

### Open

- Check animation smoothness, energy impact and visual contrast in sunlight on a physical iPhone.

### Blocked

- No Apple, Supabase or owner dependency for the visual change.
