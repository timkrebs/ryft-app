# 0028 — Opt-in crash reports with Sentry, gated by the privacy version

- Status: accepted by the owner on 2026-12-07
- Applies to `Ryft/CrashReporting/`, Profile → Privacy and data, the privacy manifest and TestFlight builds.

## Context

RYFT needs symbolicated crash and hang reports and error diagnostics. PostHog remains the separate opt-in usage
analytics service under ADR 0026. The platform already stores the account's accepted privacy version. Crash reporting
is optional, so storing and reading reports on the device requires the user's consent. [§ 25 TDDDG](https://www.gesetze-im-internet.de/ttdsg/__25.html)

## Decision

- Use sentry-cocoa 9.36.1 in the `Ryft` app target only. The project is `ryft-ios` in the `ryft-lab-x5`
  organisation in Sentry's EU region. The DSN is public. SDK code is behind `CrashReportingSDK` and
  `#if canImport(Sentry)`. The SDK-free implementation serves previews, tests and app builds without the package.
- Crash reporting and its transport start only after the current account explicitly opts in and this launch's
  `GET /v1/me` confirms the signed-in account's grant for a policy in `CrashReportingPolicy.namingPolicyVersions`.
  An opted-in account's queued reports stay pending during verification. A missing or different grant purges them
  before any start. The first policy is 2026-12-08. Add each later policy that names Sentry to the set when it ships.
  A pending, unresolved or recorded withdrawal closes the gate. Demo never starts the SDK.
- The answer lives on the iPhone under `crashReports.answer.<account>`. Both an unanswered account and an opt-out
  keep crash reporting off. The old install-wide `crashReports.enabled` key is discarded without migration.
  Profile → Privacy and data lets each account change its answer. Opting out, starting sign-out or withdrawing
  consent closes Sentry immediately. Opting back in can start it while the gate is open.
- On the first run, RYFT asks in its own step after the analytics question. During re-consent to a policy that names
  Sentry, RYFT asks unanswered accounts in a separate card below the health-data checkbox. Both answers are valid
  and saved immediately. Accounts past the first run that already accepted a naming version can opt in from Profile.
  The question requires a signed-in account, an available SDK and a configured DSN. It stays hidden in Demo.
- Reports include stack traces, app and OS versions, device model and scrubbed breadcrumbs from recent screens
  and lifecycle events. Stack frames and debug images use app-relative paths for binaries in device and simulator
  app containers. Binary debug IDs, image sizes and addresses needed for symbolication are preserved.
  Sentry samples performance traces at 5% in Release and 100% in Debug. Release distinguishes
  TestFlight from production using the signed StoreKit app transaction. Release uses production if the transaction
  is unavailable or unverified. Debug reports use their own environment.
- The app supplies no account, e-mail, token, IP address or health data to Sentry. The adapter removes user
  context, requests and free-form metadata. It removes URLs and routes from report text and breadcrumb fields and
  redacts e-mail addresses, tokens and IP addresses. Automatic HTTP breadcrumbs and network tracing are disabled.
  Breadcrumbs retain reviewed metadata only. Session replay, screenshots,
  view hierarchy, failed-request capture, user-interaction tracing, release-health sessions, logs and profiling
  are disabled.
- Sentry Cocoa creates a local installation identifier. The event hook removes it from outgoing reports with the
  rest of the user context. Closing the gate rejects new sends and cancels pending requests. The app purges the
  diagnostic cache on opt-out, withdrawal and account departure, including before SDK startup. A local digest of
  the account and confirmed grant binds each cache directory to the consent that authorized it. Before starting
  Sentry the app purges older or unbound cache directories.
- **No location.** `sendDefaultPii = false` makes 9.36.1 send `sdk.settings.infer_ip = "never"` (`SentrySdkInfo.swift`;
  CHANGELOG #5877). Even so, the first test event (RYFT-IOS-1, 2026-12-07) arrived with `user.geo` (city, region,
  country). For an event with no `user.ip_address`, Sentry had located the connection's IP. So `beforeSend` replaces
  the user with one that holds only `ip_address = "0.0.0.0"` (`CrashScrubber.placeholderIPAddress`). Sentry gets an
  unspecified address and no person's address. Every test event must be checked for an absent `user.geo`.

## Consequences

- App Store Connect must declare Crash Data, Performance Data and Other Diagnostic Data for App Functionality
  with tracking off. Sentry reports are unlinked. Other Diagnostic Data retains the linked declaration for the
  existing support flow.
- The published privacy policy must name Sentry in the EU and explain the opt-in, diagnostic data, retention and
  withdrawal in Profile. The 2026-12-08 text is being revised for that decision. Keep 2026-12-08 in
  `namingPolicyVersions` only if the published text names Sentry and describes opt-in reporting.
- TestFlight archives can upload dSYMs with the pinned `sentry-cli` and a step-scoped token (docs/CI.md).
- With a signed-in, opted-in account, Debug launches can use `-RyftCrashReportingAssumeConsent YES` to stand in
  for a fresh grant to the newest listed policy and `-RyftSentryTestError YES` to send a timestamped error when
  the SDK starts. Both flags are compiled out of Release.
