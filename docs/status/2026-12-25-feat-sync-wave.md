# Sync on Today
Branch `feat/sync-wave` from `7932cdbf`

## Done
- Direction renders the shared sync presentation in a collapsible signal card and header. The other tabs retain their banners. Daily uploads stay indeterminate. History coverage denotes days with data in the 90-day window.
- Kept the transport, anchors, background delivery, backoff, score waiting and pull ownership. Retry uses the existing shell refresh. No new API fields, packages or permissions.
- Compared Chromium and SwiftUI on iPhone 17e, iOS 27.3. Verified the full R, card size, 45 bars, collapse and failure/recovery. Kept the actual Today tiles, profile, units and sources. The initial prototype checks passed with normal and reduced motion.
- Expanded checks covered 292 tests in 16 suites. The offline layout test required an active hosted scene and passed in the eight-test follow-up. The separate platform seed check verified all 173 exercises. Two simulator tests cover dismissal, compact status, interruption, retry, success, reopening and large text in English and German. Debug replays use isolated fixtures. See [30 acceptance cases](../work/2026-12-25-sync-wave/Abnahme.csv).
- Reproduce with Debug arguments `-RyftDirection 1 -demoMode YES -SyncPulseStudio` or replace the studio switch with `-SyncPulseReplay -SyncInterrupt -SyncNewValues`. Omit the last two switches for a routine pass without a changed revision. Create a local build/Pulse folder before running SyncPulseUITests to capture screenshots.

## Open
- Native hardware checks for interruption during upload, background delivery, anchors, energy use, frame pacing, accessibility settings and VoiceOver focus. Xcode canvas was not separately checked.
- The personalized reaction is available only within the existing Debug companion gate. The replay has no live account, verified XP or level event. Check all figures and simultaneous level changes against the eventual live source.
- Simulator recordings are retained locally and contain fixtures only.

## Blocked on owner
- Physical device verification, rollout and merge.

## Review follow-up

- A failure first seen while covered now opens recovery once on return. A manual dismissal stays closed. 52 local tests passed across four suites.
