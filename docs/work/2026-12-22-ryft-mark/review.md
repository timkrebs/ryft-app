# Review · RYFT mark and cold start (2026-12-22)

Reviewers: code-reviewer, security-privacy-reviewer (both read-only), the lead (diff and simulator frames).
ui-validator and performance-profiler did not run; the lead compared the hosted frames by eye and the exit's cost
was judged by reading (finding 4).

## Findings and what happened to them

| # | Severity | Finding | Outcome |
|---|---|---|---|
| 1 | should fix | The misconfigured-build screen opened the startup barrier (`first-screen`, `afterFirstFrame`), which it never did before. Both reviewers. | Fixed in round 2: that screen delivers readiness only. |
| 2 | should fix | Legacy launches emitted the two new signposts and the log line, and legacy skips started a 10 s task. | Fixed: only a Direction or pending launch reports. |
| 3 | should fix | `LaunchHost` built new environment closures on every launch event, re-running `DirectionLiveShell` and `AppRootContent` bodies in the busiest second. | Fixed: both actions are created once on the model. |
| 4 | nit, taken | The root sat in a `TimelineView` for the life of the process and its scale followed the model's phase while the overlay faded by date (a late wake-up snapped it). | Fixed: no `TimelineView` around the root; one implicit ease-out on the hand-off; the cloud backing only while the reveal is on screen. |
| 5 | should fix | Tests restated the code: readiness wiring by source scan only, the morph by its end points only, a test named "…ThenLegacy" that never resolved to legacy. | Fixed: hosted readiness tests, control-point and lock-up geometry tests, the legacy case. |
| 6 | note | A background launch logged `-1 -1`. | Fixed earlier: a background launch reports nothing. |
| 7 | lead | Codex added a Welcome auto-advance to the Debug prototype. Not asked for. | Removed; the prototype's Welcome stays on its page. |
| 8 | lead | Debug startup could consume the entire animation budget before the first frame. | Explicit Debug `-RyftLaunchSequence play` now previews from the first frame with launch measurements disabled. Release uses the real process origin for measurements and the reduced playback budget. |
| 9 | follow-up | Late starts could exit during the morph. | The second iPhone review superseded the two-second ceiling for full motion. Play 2.96 s from the first visible frame. Preserve the 1.5 s readiness target and the reduced path's 1.8 s budget. |

## Verdicts
- Security and privacy: nothing blocking. `sysctl(KERN_PROC_PID, getpid())` and `ProcessInfo.environment` are not
  required-reason APIs; the privacy manifest needs no entry. The log line holds two integers. No auth bypass: the
  bound uncovers the splash, never a personal screen. No personal data in the added files; the PNGs carry no text or
  EXIF chunks.
- Code review after round 1: rules 1, 2, 4, 7, 9, 11 met; 3 not met (findings 1 and 2); 5, 6, 8, 10 partly
  (findings 3 to 5). Round 2 was not re-reviewed by the code-reviewer; the lead read its diff.

## Initial simulator test failures
All four were on the test side: a scan that flagged reading the wordmark's path for geometry; an accessibility dump
that listed views under a hidden container; two cases that advanced the test clock before the model's deadline was
registered. The product code was right in each.
