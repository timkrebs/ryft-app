# RYFT app — instructions for Claude Code (Xcode)

You are the **app agent** for RYFT, working inside Xcode. The platform (Go services,
API) is built by a separate agent in VS Code under `../plattform`; you never edit files
there. Its API contract is `../plattform/docs/API.md` (about 500 KB): read its changelog
and the sections your change touches.

## What this folder is
`Ryft.xcodeproj` carries the development team and the app's package references.
It is the source of truth. Change targets, capabilities and packages in Xcode itself —
and do not edit the pbxproj by hand. Sources in `Ryft/`:
`App/` (entry, state, settings), `Auth/` (Supabase), `Design/` (theme, components),
`Features/<Tab>/`, `Health/` (HealthKit), `Sync/`, `Networking/`, `Preview/` (mock data),
`Resources/` (fonts, strings), `Direction/` (the UI's views), `DirectionLive/` (their live inputs). The visual spec
is the Figma file of ADR 0032 (the Direction frames, read into `docs/work/2026-12-12-direction-ui/figma/`);
`design/brand-board.png` is the old Nocturne board. The roadmap
is `../ROADMAP.md`; work arrives as a brief from the head architect.

## Rules
- Swift 5.10, SwiftUI, iOS 18.6+ (ADR 0021), async/await, Swift Charts. Three dependencies are allowed.
  `supabase-swift`, `posthog-ios` (exact version, `Ryft` app target only, behind `AnalyticsSink`, ADR 0026)
  and `sentry-cocoa` (exactly 9.36.1, `Ryft` app target only, behind `CrashReporting`, ADR 0028).
- Design: **Direction** is RYFT's only UI (ADR 0032, which supersedes ADR 0031 except its app-icon amendment).
  - Tokens and components only from `Ryft/Direction/Design` and `Ryft/Direction/Components`; the **System** typeface;
    light scheme. Figma's Direction frames (`MAChpyOXAIV6loMbRtzZx4`, with `handover.md` v7 and `strings.json` under
    `docs/work/2026-12-12-direction-ui/`) are the visual spec.
  - One `App` (`RyftApp`). Direction is the only live root, including offline launches and signed-out sessions.
    The retired rollout flag and stored overrides cannot select another design. The old root is for isolated
    Debug regression tests only. Shared sheets use the light Direction palette. Do not extend ADR 0031.
  - `Ryft/Direction/` is views on plain inputs and action closures, with no app types; only `Ryft/DirectionLive/` maps
    `AppState` and the models to them, and actions to the existing write paths. No second network stack, and no
    account state in Direction.
  - Outside the beta scope only the Fuel tab (an honest empty state with its tiles) and the Plus page stay visible and
    say **"Coming soon"**; any other row that would only say "Coming soon" is hidden, never the way to a real setting
    (D13, 2026-12-21). Figma's numbers are sample data: show what
    the API serves, keep an honest state where it doesn't, and file the gap in `docs/API_REQUESTS.md`.
  - Icon buttons are 44 pt, chips and text links get a 44 pt hit area, and text contrast is at least 4.5:1.
- Analytics: events only through `Analytics.track` with token-only `AnalyticsEvent`s; nothing is
  sent before the opt-in. Sentry is the only crash SDK. PostHog is the only analytics SDK. Tracking SDKs are prohibited.
- Wire models in `Networking/Models.swift` mirror `docs/API.md` exactly (snake_case via
  the shared decoder). For every new shape add a fixture-decoding test using the JSON
  example from `API.md`. If you need data the API does not provide, write the request
  into `docs/API_REQUESTS.md` — do not invent fields.
- Keep the sync design: anchored HealthKit queries, page → upload → persist anchor,
  background delivery, `BGAppRefreshTask`. Extend `HealthKitManager` only for new types.
- Every screen and component gets a `#Preview` with mock data, in light (ADR 0032).
  **Before committing UI, capture the screen in the simulator and compare it with its Figma frame** (index in
  `docs/work/2026-12-12-direction-ui/figma/frames.md`): spacing, sizes, type, colours, lines. A screen without a frame
  is checked against the Direction tokens, the components and ADR 0032. Fix what differs, then commit.
- Build must succeed with zero warnings in our code; HealthKit only works on a device,
  so previews and the simulator must work from `Preview/MockData.swift` without a server.
- Accessibility: dynamic type, VoiceOver labels on rings and charts, reduced motion.
  RYFT is English and German (no other language): every string goes into the appropriate string catalog with
  its English source and a German translation, and `make lint` checks both are complete.
- Signing: capabilities are added only through Signing & Capabilities → + Capability,
  never by editing `Ryft.entitlements` by hand, and every key in it must have a matching
  capability (`make check-entitlements`, part of `make lint`). No `associated-domains` key
  until the AASA on ryftlab.de lists the app's paths — an empty array once stopped iOS from
  launching the app.
- Never put keys in Swift: Supabase URL/anon key come from git-ignored xcconfig files.
- End each session with a status fragment, `docs/status/<yyyy-mm-dd>-<branch-slug>.md` (a heading, a `PR #n` or
  branch line, then Done / Open / Blocked on Apple, Supabase or the owner), and a commit per milestone. Never edit
  `docs/STATUS.md` in place.

## Workflow
Build → run in simulator → open the Preview of the changed view → capture → compare →
iterate. Device test for HealthKit, push and Sign in with Apple; note in the status fragment
what was only simulator-verified.

## Git: branches and pull requests (never push to `main`)
`main` is protected and always releasable (`docs/CI.md` → Versions and build numbers). Every session:
1. Starts from an up-to-date `main` on a short branch: `feat/…`, `fix/…`, `chore/…`,
   `ci/…`, `docs/…`, `test/…`, or `release/X.Y` for a hotfix.
2. Commits there, pushes, and opens a PR with `gh pr create --fill`. The **PR title** is
   the squash commit (`area: what changed`, checked by `pr-title.yml`).
3. Waits for the required checks (`gh pr checks --watch`). If a check fails, read its log first. Fix it only if
   your change caused it; report runner, disk or queue failures instead of pushing again.
4. Asks the user to merge, or runs `gh pr merge --auto --squash` only if he said so for
   that session.

Never commit to `main` directly, never force-push, never bypass the ruleset. An
unfinished feature ships dark behind a remote flag (`GET /v1/config`), not on a
long-lived branch. For anything users notice, add a changelog fragment, `changelog.d/<branch-slug>.md`
(Keep a Changelog `### Added` / `### Changed` / `### Fixed` / `### Security` headings and `- ` lines); never edit
`CHANGELOG.md` in place.
