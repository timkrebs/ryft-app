## feat/direction-cutover: the cutover checklist, the kill switch proven (package X, RFT-228)

PR: `direction: read the design fresh at launch, Cloud launch screen, 1.1.0` (branch `feat/direction-cutover`).

**Done** (plan in `docs/work/2026-12-16-direction-cutover/plan.md`)
- Kill switch (D7): the design is chosen once per launch from a fresh `GET /v1/config` (≤ 1.5 s including session
  restore), else the account's cached answer, else the compiled default (off). A fresh answer without the key is off.
  A Debug launch argument or Developer override decides at once. A running app never changes design; a late answer is
  cached for the next launch. Before: the cache decided, and an off took two cold launches.
  `DirectionKillSwitchTests` (cached on + served off, cached off + served on, absent key, offline, slow server, mid-session
  flip, signed out, Demo data, restore, account change, cold auth link, Release fallback).
- Launch screen colour Cloud (`LaunchCloud`, #F2F2F4) for the system launch screen, the wait before the root and the
  armed launch overlay (`LaunchScreenColorTests`).
- App icon: already the Direction wordmark since #234; "Include All App Icon Assets" already on. No change.
- `VERSION` 1.1.0.

- Signed out (D9, head architect, 2026-12-16): the last value a signed-in launch or refresh saw (a device-scoped boolean,
  `design.direction.lastKnown`, which survives sign-out), else Direction, so a fresh install opens Direction's
  onboarding. UI tests pass `-RyftDirection 0` explicitly (`launchWithDirectionOffByDefault`).

**Open**
- The old Nocturne launch animation is skipped on launches that wait for the config.

**Blocked on the owner:** device test of the kill switch with the per-account `adm` flip. Merging this PR raises
`VERSION`, so `release.yml` tags v1.1.0 and uploads it to TestFlight Internal.
