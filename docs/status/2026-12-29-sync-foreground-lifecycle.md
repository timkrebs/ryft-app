# 2026-12-29 · Foreground sync lifecycle

Branch: `fix/sync-foreground-lifecycle`

**Done:** Close the gap between a foreground eligibility check and the home-run admission when the scene moves to the background. Cancel the check synchronously, reject a stale revision before emitting sync events or starting the pull, and retain the established background wind-down for work already admitted. Existing analytics tokens, opt-in and payload are unchanged. Add synthetic regression tests for a delayed status read, reactivation and automatic admission while backgrounded.

**Open:** Exact-head iOS CI and a signed iPhone run: trigger a due automatic sync, immediately background during the eligibility check, reopen and verify the next eligible run completes; repeat while a page is already in flight and verify it settles through the existing background path. No local Xcode or paired device was available for this change. The production failure's exact cause is not established by analytics alone.
