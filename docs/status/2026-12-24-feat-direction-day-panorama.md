# Direction Today companion panorama · 24 December 2026

Branch `feat/direction-day-panorama` on `feat/direction-focus-signal` (#283)

### Done

- Replaced the optional illustrated Today briefing with native SwiftUI drawing and local daylight. Six character movements, five forms per character, six scenes and eleven palette stops. A running session takes precedence over the time-based message.
- Preserved the original briefing when unavailable. The companion selection is confined to the existing DEBUG pilot. Movement and water hints have no write action. Documented release requirements in docs/API_REQUESTS.md.
- Compared six simulator scenes with the supplied handoff, checked midnight and dusk, recorded a 05:00–23:00 pass using a temporary simulator clock and demo fixtures. No capture overrides in the app. Sampled the 180 CSV cases at six times. Inspected contact sheets at two times per case.
- Seven UI tests passed, including companion selection, bypass and profile navigation. Narrow and wide card tests use 320 and 420 pt. Checked larger text in English and German.

### Open

- Check continuous movement on a physical device including VoiceOver, Reduce Motion and low power. Still samples do not certify every animation frame. Xcode Canvas and real HealthKit readings were not verified.
- Recheck the branch base after the preceding PR is squashed.

### Blocked on Apple, Supabase or the owner

- Owner review and merge. Real accounts require eligibility, preference and verified progress contracts. No companion XP or health writes in this preview.
