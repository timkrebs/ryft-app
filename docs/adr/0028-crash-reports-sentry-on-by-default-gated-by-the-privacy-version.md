# 0028 — Crash reports with Sentry after privacy consent

- Status: accepted by the owner on 2026-12-07
- Applies to `Ryft/CrashReporting/`, Profile → Privacy and data, the privacy manifest and TestFlight builds.

## Context

RYFT needs symbolicated crash and hang reports and error diagnostics. PostHog remains the separate opt-in usage
analytics service under ADR 0026. The platform already stores the account's accepted privacy version.

## Decision

- Use sentry-cocoa 9.36.1 in the `Ryft` app target only. The project is `ryft-ios` in the `ryft-lab-x5`
  organisation in Sentry's EU region. The DSN is public. SDK code is behind `CrashReportingSDK` and
  `#if canImport(Sentry)`. The SDK-free implementation serves previews, tests and app builds without the package.
- Crash reporting and its transport start after this launch's `GET /v1/me` confirms the signed-in account's stored
  grant for a policy in `CrashReportingPolicy.namingPolicyVersions`. Queued reports stay pending during verification,
  and a missing or different grant purges them before any start. The first policy is 2026-12-08. Add each later policy
  that names Sentry to the set when it ships. A pending, unresolved or recorded withdrawal closes the gate.
- Profile → Privacy and data shows **Crash reports** while signed in. The switch defaults to on and its setting
  persists on the iPhone. Turning it off, starting sign-out or withdrawing consent closes Sentry immediately.
  Turning it back on can start Sentry again while the gate is open.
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
- The published privacy policy must name Sentry in the EU and explain the diagnostic data, retention and switch.
  On 2026-12-07 the 2026-12-08 text in platform PR #338 named PostHog and Anthropic but not Sentry. The version may
  stay in `namingPolicyVersions` only if the published 2026-12-08 text names Sentry. Otherwise the list moves to
  the first version that does.
- TestFlight archives can upload dSYMs with the pinned `sentry-cli` and a step-scoped token (docs/CI.md).
- Debug launches can use `-RyftCrashReportingAssumeConsent YES` and `-RyftSentryTestError YES` to send a
  timestamped error after startup. The first stands in for a signed-in account that agreed to the newest listed
  version, so a simulator without an account can prove the send. A withdrawal and the switch still decide. Both
  are compiled out of Release.
