# RYFT app — instructions for Claude Code (Xcode)

You are the **app agent** for RYFT, working inside Xcode. The platform (Go services,
API) is built by a separate agent in VS Code under `../plattform`; you never edit files
there. Its API contract is `../plattform/docs/API.md` — read it at the start of every
session.

## What this folder is
`Ryft.xcodeproj` carries the development team and the app's package references.
It is the source of truth. Change targets, capabilities and packages in Xcode itself —
and do not edit the pbxproj by hand. Sources in `Ryft/`:
`App/` (entry, state, settings), `Auth/` (Supabase), `Design/` (theme, components),
`Features/<Tab>/`, `Health/` (HealthKit), `Sync/`, `Networking/`, `Preview/` (mock data),
`Resources/` (fonts, strings). The visual spec is `design/brand-board.png`. The roadmap
is `../ROADMAP.md`; the user pastes one milestone per session.

## Rules
- Swift 5.10, SwiftUI, iOS 18.6+ (ADR 0021), async/await, Swift Charts. Three dependencies are allowed.
  `supabase-swift`, `posthog-ios` (exact version, `Ryft` app target only, behind `AnalyticsSink`, ADR 0026)
  and `sentry-cocoa` (exactly 9.36.1, `Ryft` app target only, behind `CrashReporting`, ADR 0028).
  Light and dark, following the system appearance, with no in-app switch (ADR 0030, which supersedes ADR 0016's
  dark-only rule). Palette and type live in `Design/Theme.swift` and `Design/Typography.swift`, with values from the Figma
  collection "Nocturne", modes "Dark" and "Hell" (`docs/work/2026-12-08-light-mode/tokens.md`). Brand colours are
  the same in both modes; only the neutrals swap. Camera screens and the widget stay dark.
- Analytics: events only through `Analytics.track` with token-only `AnalyticsEvent`s; nothing is
  sent before the opt-in. Sentry is the only crash SDK. PostHog is the only analytics SDK. Tracking SDKs are prohibited.
- Wire models in `Networking/Models.swift` mirror `docs/API.md` exactly (snake_case via
  the shared decoder). For every new shape add a fixture-decoding test using the JSON
  example from `API.md`. If you need data the API does not provide, write the request
  into `docs/API_REQUESTS.md` — do not invent fields.
- Keep the sync design: anchored HealthKit queries, page → upload → persist anchor,
  background delivery, `BGAppRefreshTask`. Extend `HealthKitManager` only for new types.
- Every screen and component gets a `#Preview` with mock data in dark and in light (ADR 0030; files that still have
  dark-only previews get the light one when they are touched).
  **Before committing UI, capture the screen in both modes and compare it with its Figma frame** (page "Prototyp" for
  dark, "Hell · App" for light; index in `docs/work/2026-12-08-light-mode/frames.md`): spacing, sizes, radii, type,
  colours. A screen without a frame is captured in both modes and checked against the tokens, the components and
  ADR 0030's rules. Fix what differs, then commit. Text contrast is at least 4.5:1 in both modes.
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
- End each session with a status fragment in `docs/status/` (done / open / blocked-on-Apple-or-Supabase
  config, shown by `make status`) and a commit per milestone.

## Workflow
Build → run in simulator → open the Preview of the changed view → capture → compare →
iterate. Device test for HealthKit, push and Sign in with Apple. Note in the status fragment
what was only simulator-verified.

## Git: branches and pull requests (never push to `main`)
`main` is protected and always releasable (`docs/RELEASING.md`). Every session:
1. Starts from an up-to-date `main` on a short branch: `feat/…`, `fix/…`, `chore/…`,
   `ci/…`, `docs/…`, `test/…`, or `release/X.Y` for a hotfix.
2. Commits there, pushes, and opens a PR with `gh pr create --fill`. The **PR title** is
   the squash commit (`area: what changed`, checked by `pr-title.yml`).
3. Waits for the required checks (`gh pr checks --watch`) and fixes until they're green.
4. Asks the user to merge, or runs `gh pr merge --auto --squash` only if he said so for
   that session.

Never commit to `main` directly, never force-push, never bypass the ruleset. An
unfinished feature ships dark behind a remote flag (`GET /v1/config`), not on a
long-lived branch. Add a fragment in `changelog.d/<branch-slug>.md` for anything users notice.
Never edit `CHANGELOG.md` or `docs/STATUS.md` in place. `make lint` fails such edits, and the release PR
folds the fragments into both files.
