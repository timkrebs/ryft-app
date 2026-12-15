# Direction onboarding and Today, round 2 (owner's device findings, 2026-12-15 08:25)

Worktree `.worktrees/direction-ab`, `feat/direction-ab`, uncommitted (device first). Codex writes, lead verifies
(`codex-preamble.md` holds the traps and review classes every Codex task got).

| # | Point | Owner | Status |
|---|---|---|---|
| R3 | Today shows no Strain/Sleep: Direction required a scored row for the phone's today; flag-off Today borrows the earlier scored day while the night is scored. Direction now uses the same source day, labelled ("Yesterday"). | Codex + lead | done |
| R2 | "Data catching up" banner: `DirectionLiveCatchUp.derive` (upload running/queued, server `pending_days`/`scores_pending`); synced-to = max(`SyncStatus.latest`); ring fraction only from the backfill's `ImportProgress`, else indeterminate (static under Reduce Motion); offline/error/busy win. | Codex | done |
| 2 | No invite step in Direction; a 403 `invite_required` shows "Your access isn't active yet". Flag-off invite screen unchanged. | Codex | see review.md |
| R1 | Welcome carousel auto-advances every 4 s (no Figma timing), loops, swipe restarts, off with Reduce Motion or VoiceOver, TestClock. | Codex | see review.md |
| 3 | About you: weight is kg in every locale, so the units row reads Metric (never "Imperial" next to kg). | lead | done |
| 4 | Goal "Decide later" persisted per account (`onboarding.goalDeferred.<account>`), cleared with the account's tracker steps. | lead | done |
| 5 | Debug auth entry = `social` (Apple + Google, no email). Pins: `AuthServiceTests.debugBuildUsesTheReleaseEntry`, `scripts/check-release-auth-entry.sh` ("Debug defaults to social"). UI tests of the dead email screens launch with `-RyftAuthEntry legacy` (DEBUG-only override). | lead | done |
| 6 | `capturesLivePackageB` rendered `DirectionLiveRoot`, which since the 1:1 onboarding stops at the rig's first onboarding step; it now renders `DirectionLiveTabs` like the B suite. | lead | see review.md |
