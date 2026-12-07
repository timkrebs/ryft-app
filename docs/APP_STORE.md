# App Store readiness — RYFT iOS

Audit: **2026-10-19** with **Xcode 27.1 (27A9275)** and the iOS 27.1 SDK. Sources:

- the App Review Guidelines
- developer.apple.com → Upcoming requirements
- the BundleResources privacy-manifest documentation (TN3181, TN3183, TN3184)
- HealthKit → Protecting user privacy
- App Store Connect → Accessibility Nutrition Labels

All were checked on the audit date, not from memory.

Status: **ok** = meets the requirement, **ok (fixed)** = it didn't, and the app was
changed in this pass (commit in the evidence or the section's commit), **user** = only
the account holder can do it (App Store Connect, Apple Developer, Supabase, website).
No row is left at *fix*.

Commits: §1 `7cd708e` (privacy manifest, purpose strings, policy links), §3 `9213d79`
(release hygiene, export compliance, archive target), §4 `89e3d9a` (a11y).

## Current Apple requirements that apply

| Requirement | Since |
| --- | --- |
| Uploads must be built with **Xcode 26 or later** and an iOS 26 SDK | 2026-04-28 |
| Apps must target **iOS 13 or later** | 2026-09-09 |
| Approved reasons for required-reason APIs in the privacy manifest | 2024-05-01 |
| Answers to the **updated age-rating questions** | 2026-01-31 |
| EU **DSA trader status**, or the app isn't offered in the EU | 2025-02-17 |
| Accessibility Nutrition Labels: voluntary now, "mandatory eventually". Claim a feature only if *all* common tasks (first launch, login, primary features, settings) work with it | iOS 26 |

## 1. Privacy and data

| Requirement (guideline) | Status | Evidence |
| --- | --- | --- |
| Privacy manifest in the app target. `NSPrivacyTracking = false`, no tracking domains (5.1.2) | ok (fixed) | `Ryft/PrivacyInfo.xcprivacy` |
| Collected data types, each linked to the user, not used for tracking, purpose App Functionality (5.1.1): Health (with the sex and body weight a user enters in About you or Profile, RFT-142), Fitness, Email Address, Name, User ID, **Device ID** (the per-install `device_id` sent with every sync), **Other User Content** (workout notes, journal answers, feedback text), **Photos or Videos** (a meal photo the user takes or chooses, downscaled and without metadata, sent for an AI food suggestion and not kept by RYFT; alpha, behind `nutrition.recognition` and the AI consent for `meal_photo`), **Other Diagnostic Data** (Report a problem → "Include diagnostics"; with tracker setup on, also the tracker ids chosen, never device names). Only after the analytics opt-in: **Product Interaction**, **Other Usage Data** and **Performance Data** (food search and sync timings, as ranges), *not* linked, not used for tracking, purpose Analytics; and the Analytics purpose added to **Device ID** (the analytics SDK's own random install id) and **Other Diagnostic Data** (`error_shown`), which stay linked because of their App Functionality use (ADR 0026). Only after the crash-reports opt-in and consent to a privacy version that names Sentry: **Crash Data**, **Performance Data** and **Other Diagnostic Data** from Sentry, *not* linked, not used for tracking, purpose App Functionality; Other Diagnostic Data stays linked in the declaration because the support flow links it (ADR 0028). Sentry is the only crash SDK: posthog-ios vendors PLCrashReporter, and its crash autocapture stays off | update App Store Connect before shipping Sentry | `PrivacyInfo.xcprivacy` → `NSPrivacyCollectedDataTypes`; `PostHogSink.configuration`; `SentryCrashReportingSDK` |
| Required-reason APIs. App code uses only `UserDefaults` (`CA92.1`). No file timestamps, boot time, disk space or keyboards in app code (the manifest's `C617.1` and `35F9.1` cover the cleanup and the PostHog SDK; next row) | ok (fixed) | grep of `Ryft/`, `RyftWidgets/` |
| Packages. swift-crypto ships its own manifests, and so do posthog-ios (Product Interaction, Other Usage Data; `CA92.1`, `35F9.1`, `C617.1`, merged into the app's) and its vendored PLCrashReporter. supabase-swift, swift-http-types, swift-clocks, swift-concurrency-extras, xctest-dynamic-overlay and swift-asn1 call no required-reason API, so they need none. The session is in the Keychain, not `UserDefaults`. Apple frameworks (SwiftData, HealthKit) are exempt | ok | grep of `SourcePackages/checkouts/*/Sources` |
| Xcode **Generate Privacy Report** on an archive lists exactly the declared types | user | Organizer → Archives → Generate Privacy Report (needs the signed archive) |
| `NSHealthShareUsageDescription` names the data and the purpose, and says no advertising (5.1.1(ii), 5.1.3(i)) | ok (fixed) | `Info.plist`, `InfoPlist.xcstrings` (en, de) |
| `NSHealthUpdateUsageDescription` only if the app writes: it doesn't, so removed | ok (fixed) | `Info.plist`; `requestAuthorization(toShare: [])` |
| No health data in iCloud, no `NSUbiquitous*`, no iCloud entitlement (5.1.3(ii)) | ok | `Ryft.entitlements`. The SwiftData store is local; ResponseCache is in Caches/ |
| HealthKit data never used for ads or marketing, never sold, only sent to the user's own RYFT account (5.1.2(vi), 5.1.3(i)) | ok | No ad SDK. Analytics events are closed tokens (`AnalyticsEvent`), never a health value, sent to PostHog EU only after the opt-in; `APIClient` talks only to the RYFT hosts |
| Health permission requested in context. An explanation screen comes first, after sign-in, never on cold launch (5.1.1(iv), HIG HealthKit) | ok (fixed) | `Features/Onboarding/HealthPermissionView.swift`; `RyftApp.bootstrap` |
| App fully usable when Health access is denied. Calm empty state with a way to the Health permissions (5.1.1(iv)) | ok (fixed) | `HealthAccessHint` on Today, Sleep and Strain |
| Processors for the privacy policy. RYFT hosts health data on AWS (eu-central-1), Supabase (EU) handles authentication, PostHog (EU) receives opt-in usage analytics, and Sentry (EU) receives opt-in crash and performance data. | user | privacy policy text (below) |
| Analytics only with consent (GDPR Art. 6(1)(a)): its own onboarding step before Apple Health, two equal buttons, a switch in Profile → Privacy and data. Off stops sending at once and deletes the queue and the anonymous id. Nothing is sent in the simulator, demo mode or before the opt-in | ok | `AnalyticsOptInStepView`, `AnalyticsOptInRow` (`ProfileRows` `.analytics`), `Analytics`, `PostHogSink`, `PostHogFence`; ADR 0026 |
| Privacy policy linked in the app (5.1.1(i)): Profile → Legal, Welcome, Create account | ok (fixed) | `ProfileRows` (`.legal`), `WelcomeView`, `CreateAccountView` (in-app Safari) |
| Terms of Use in Profile → Legal | ok (fixed) | same |
| Account deletion in the app, without contacting support (5.1.1(v)). Profile tab → **Delete account** → confirm (2 taps). Calls `DELETE /v1/me`; the platform revokes Apple with the code from `POST /v1/me/apple-authorization` | ok | `ProfileView.account`, `AuthService.deleteAccount`, `sendAppleAuthorization` |
| Export my data (GDPR art. 20; not an Apple rule): JSON of `/v1/me`, `/v1/days`, `/v1/workouts`, `/v1/sessions` via the share sheet | ok (fixed) | `Features/Profile/DataExport.swift` |
| Sign in with Apple wherever another login is offered (4.8: an equivalent privacy-preserving login). Release (`social`, RFT-195) offers Apple and Google; Debug (`legacy`) Apple and email | ok | `WelcomeView`, `AuthEntry.welcomeOptions`, `Config/Production.xcconfig`, `ReleaseAuthEntryGuard.swift`, `scripts/check-release-auth-entry.sh` |
| Hide My Email relay addresses work: the email is shown, never required to be real. The name is taken only on the first authorisation. Only `.fullName, .email` are requested | ok | `AuthService.prepare`, `signInWithApple` |
| Email accounts and password reset | unavailable in Release | `ForgotPasswordView` and `SetNewPasswordView` support the legacy email flow. |
| No tracking, no ATT, no `NSUserTrackingUsageDescription`, no tracking domains, no fingerprinting SDK. PostHog's manifest declares no tracking and no tracking domains; its id is random per install and never linked to an account (no `identify`) | ok | `Info.plist`, package list, ADR 0026 |

### App Store Connect steps for the user (analytics, ADR 0026)

1. App Privacy → Data Types: add **Product Interaction**, **Other Usage Data** and **Performance Data** (food search
   `latency_ms` and the sync `duration_ms`, as ranges; a sync button, pull to refresh or the sync on opening the app). For each: collected, *not*
   linked to the user, *not* used for tracking, purpose **Analytics**. On the existing **Device ID** and
   **Other Diagnostic Data**: add the purpose **Analytics** next to App Functionality (they stay linked, not used for
   tracking).
2. Leave "Do you or your third-party partners use data for tracking?" at **No**.
3. Privacy policy: name PostHog Inc. (EU cloud) as a processor for opt-in usage analytics; the legal basis is
   consent, Art. 6(1)(a) GDPR, withdrawable in Profile → Privacy; say what is sent (screens opened, features used,
   error kinds, app version and OS), what never is (health data, scores, anything typed, the account), and the
   retention period.
4. In PostHog's project settings: "Discard client IP data" on, GeoIP enrichment off, retention set to the period the
   policy names.

### App Store Connect steps for crash reporting (ADR 0028)

1. Add **Crash Data** for **App Functionality**, unlinked and unused for tracking. Add **App Functionality** to
   **Performance Data**, which is also unlinked and unused for tracking. **Other Diagnostic Data** already lists
   **App Functionality** and remains linked in the declaration because of support reports.
2. The privacy policy must name Sentry as the EU crash and performance processor and describe the separate opt-in,
   the accepted-version gate, withdrawal in Profile → Privacy and data, what the reports include, and the retention period.

## 2. Health claims and content

| Requirement (guideline) | Status | Evidence |
| --- | --- | --- |
| Wellness, not medical (1.4.1). No "diagnose", "detect", "treat", "illness" or "disease" in any string; insights read as observations | ok | grep of `Localizable.xcstrings`, `Features/`. Insight text comes from the platform (`SCORING.md`) |
| Disclaimer "RYFT is a wellness tool, not a medical device. Talk to a doctor about health concerns." in About and on Insights (1.4.1: remind users to check with a doctor) | ok (fixed) | `ProfileView.about`, `InsightsView` |
| Scores are never called medically validated | ok | Copy in `ReadinessCopy`, `InsightsView` |
| Future "Healthspan / RYFT Age": the same wording review before it ships. No age-equivalent claim without a published methodology (1.4.1) | user | roadmap note |
| SpO₂ is shown from Apple Health (written by Garmin), not measured by the phone's sensors (1.4.1 example) | ok | `SampleType.spo2` |
| No placeholder, lorem ipsum, "beta", "coming soon" or broken features in Release (2.1(a)) | ok | grep. Every Train endpoint is served (`API.md` → Train) |
| Demo data toggle in Release: labelled "Demo data", shows a realistic sample history, never mixed with an account's data | open (before submission) | Profile → Devices and sync → Advanced. Today, Sleep, Strain, Insights, the journal and Train's lists, histories and plans switch sides (`TrainLibrary.demoModeChanged()`). Still shared, same person only: Train's exercise library, custom plans' details, the paused plan and workouts logged with the account (ADR 0019 follow-up: a demo Train store) |

## 3. Build and project hygiene

| Requirement (guideline) | Status | Evidence |
| --- | --- | --- |
| Built with Xcode 26+ / iOS 26 SDK | ok | Xcode 27.2, iOS 27.2 SDK |
| Deployment target iOS 18.6 (≥ 13 required) | ok | `IPHONEOS_DEPLOYMENT_TARGET = 18.6` (app, widget, both test targets; ADR 0021) |
| Release: no Developer section, no API key mode, no token / body / health-value logging; OSLog with privacy annotations | ok | `#if DEBUG` in `Settings`, `ProfileView`, `AuthService.staticBearer`. Logs carry only method, path, status and request ID, all `.public` |
| `-O`, dSYMs, Release strip | ok | Release: `SWIFT_OPTIMIZATION_LEVEL = -O`, `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym` |
| `ITSAppUsesNonExemptEncryption = NO`: HTTPS (system TLS) only. SHA-256 is used for the Apple sign-in nonce and nothing is encrypted by the app, which is exempt | ok (fixed) | `Info.plist` |
| App icon: one 1024 px asset, no alpha, dark and tinted variants | ok | `AppIcon.appiconset` (`sips`: `hasAlpha: no`) |
| Launch screen matches Welcome (`background`, #0A0C0B) | ok (fixed) | `UILaunchScreen.UIColorName = Background`; `DarkOnlyTests` checks it resolves to `Theme.background` |
| iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait only. On iPad an iPhone-only app runs in compatibility mode, which has no orientation or multitasking requirements, so `UIRequiresFullScreen` doesn't apply | ok / user | build settings. Run once on an iPad (user) |
| Not offered on Mac (Designed for iPhone) or Vision Pro. HealthKit is missing there, and the app would be useless | ok (fixed) | `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO`, `SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO` |
| Background modes only for what's used: `fetch` (BGAppRefreshTask, background sync) and `processing` (BGProcessingTask, nightly cache compaction on power). HealthKit background delivery is an entitlement (2.5.4) | ok (fixed) | `Info.plist` → `UIBackgroundModes`, `BGTaskSchedulerPermittedIdentifiers`; `Sync/ScheduledWork.swift` |
| Live Activities: Train ships in 1.0 (`API.md` → Train), so `NSSupportsLiveActivities` stays | ok | `Info.plist`, `RyftWidgetsExtension` |
| Capabilities: HealthKit (+ background delivery), Sign in with Apple, Associated Domains `applinks:ryftlab.de`. No Push until M7, no iCloud | ok (fixed) | `Ryft.entitlements`. The app accepts `https://ryftlab.de/auth/callback`; `ryft://auth/callback` stays the redirect until the AASA file is live |
| App ID capabilities match the entitlements (app + `dev.timkrebs.ryft.RyftWidgets`) | user | Apple Developer → Identifiers (paid team) |
| Version `1.0.0`; the build number increases on every archive | ok (fixed) | `MARKETING_VERSION = 1.0.0` (app + widget); `make archive` and CI set `CURRENT_PROJECT_VERSION` from `scripts/build-number.sh` (UTC `yyyyMMdd.HHmmss`) |
| `make archive` → `xcodebuild archive` + `-exportArchive` (app-store-connect, upload symbols) | ok (fixed) | `Makefile`, `scripts/ExportOptions.plist` |
| Third-party licences screen (About → Licences) | ok (fixed) | `Features/Profile/LicensesView.swift` |
| Satoshi licence: ITF Free Font License, which allows embedding in apps. It can't be committed to the repo, so archives check the fonts are present (otherwise SF Pro Rounded, said in the log) | ok / user | `make archive` font check. Confirm the FFL version at fontshare.com (user) |

## 4. Accessibility and HIG

| Requirement | Status | Evidence |
| --- | --- | --- |
| Tap targets ≥ 44 pt. Segmented pickers and filter chips were 36 pt, and the inline-message buttons were text-sized | ok (fixed) | `SegmentedPicker`, `FilterChip`, `InlineMessage` (`minHeight: 44`); `LinkRow` in About |
| VoiceOver labels and values on rings, tiles, the hypnogram, stage rows and set rows | ok | `ScoreRing`, `MetricTile`, Sleep → Day's hypnogram tile, `StageRow`, `SetRow` |
| Swift Charts: `accessibilityChartDescriptor` (Audio Graphs) on trends, e1RM and the workout heart rate | ok (fixed) | `Design/ChartAccessibility.swift` (`SeriesChartDescriptor`), attached in `TrendChart`, `E1RMChart`, `WorkoutDetailView`. The summary label and value stay for plain VoiceOver |
| Colour never the only carrier of meaning: the recovery band gets a word ("High", "Moderate", "Low") | ok (fixed) | `Theme.bandLabel`, shown as the `MetricTile` caption on Today and read by VoiceOver ("82%, High") |
| Text contrast ≥ 4.5:1 in both appearances. Before the fix: `TextTertiary` 2.7 (light) / 3.3 (dark); in light mode Accent 2.8, Warning 2.6, Alert 3.9 and AccentSecondary 3.5 | ok (fixed) | Light variants Accent `#107561`, Warning `#7E6316`, Alert `#B04436`, AccentSecondary `#3E6F65`; TextTertiary alpha 0.60 / 0.55. Labels on teal use `Theme.onAccent` (white in light, Graphite in dark). Dark brand colours unchanged |
| Dynamic Type: text styles everywhere; rings keep fixed sizes, and text never clips | ok (fixed) | `Typography.swift` (`relativeTo:`). Rendered at AX 3: the Today tiles truncated ("RECOV…"), so they now stack at accessibility sizes. German "Überspringen" on the rest timer no longer wraps |
| Reduce Motion: rings, counters, the pulsing dot and the summary celebration | ok | `accessibilityReduceMotion` checks |
| Standard navigation: tab bar, system back, pull to refresh, system share sheet | ok | `RootView`, `ScreenScaffold`, Export |
| Localisation: English complete (RYFT is English only), no stale keys | ok (fixed) | `make lint` (`scripts/lint-strings.py`) over Localizable, InfoPlist and the widget catalogs: 151 problems → 0 |
| Accessibility Nutrition Label answers | — | see below |

### Accessibility Nutrition Label (to enter in App Store Connect)

| Feature | Answer | Why |
| --- | --- | --- |
| VoiceOver | Yes | Every screen, including login and the live session, works with labels, values and actions; charts have audio graphs |
| Voice Control | Yes | All controls are standard buttons with visible or accessibility labels |
| Larger Text | Yes | Text styles scale up to AX sizes; rings cap their numbers but the same values appear as text |
| Dark Interface | Yes | Dark is the default; Welcome is always dark |
| Differentiate Without Color Alone | Yes | Bands, zones, sleep stages and severity have words or icons next to the colour |
| Sufficient Contrast | Yes | ≥ 4.5:1 for text after this pass (both appearances) |
| Reduced Motion | Yes | Animations off or instant under Reduce Motion |
| Captions / Audio Descriptions | Not applicable | No video or audio content |

## 5. Reliability

| Requirement (guideline) | Status | Evidence |
| --- | --- | --- |
| Usable with zero HealthKit samples: calibrating copy, empty states, no spinners that never stop, no error on first launch (2.1) | ok (fixed) | `HealthAccessHint`; `ReadinessCopy` calibrating; the unscored-day fixture |
| Reviewer demo account with 30 days of synthetic data. Sign-in details only in the App Review notes | **open: owner decides** | Proposal (a), the reviewer's own Apple ID plus an invite code and Demo data, is drafted in `docs/TESTFLIGHT.md` → Review Notes, pending the owner's answer. See §10. `make smoke-supabase` seeds the demo data in `../plattform`. |
| Network failure, 503 and offline: no crash | ok | `APIClient` status tests, `ConnectivityMonitor` |
| Sign-out during a sync doesn't crash: `token()` throws `.signedOut` and the sync stops with a message | ok | `SyncService.run`, `AuthService.token` |
| Memory: 90-day first sync, pages ≤ 20 000 samples. Record the Instruments peak | user | `HealthKitManager.pageSize = 20_000`; needs a device |
| Pre-submission UI smoke for Release: Welcome → reviewer sign-in → each tab → Profile → Account → Delete account → Cancel (also Profile → Privacy and data → Delete account) | Reviewer sign-in is **open: owner decides** | `RyftUITests/StoreSmokeUITests.swift`. `testDemoTabsWalkthrough` passes (simulator, demo data). The existing email walkthrough, `testReviewerWalkthroughCancelsDeletion`, runs in Debug with `TEST_RUNNER_RYFT_DEMO_EMAIL` / `TEST_RUNNER_RYFT_DEMO_PASSWORD` and skips without them. |
| Network Link Conditioner run (3G, 100 % loss) | user | device |

## 6. App Store Connect, TestFlight, submission (user)

1. **Paid Apple Developer Program team.** Switch `DEVELOPMENT_TEAM` in Xcode, then create
   these identifiers with matching capabilities:
   - App ID `dev.timkrebs.ryft`: HealthKit, Sign in with Apple, Associated Domains
   - App ID `dev.timkrebs.ryft.RyftWidgets`
2. **App record.**
   - Name **RYFT**
   - Subtitle, e.g. "Recovery, sleep & strain"
   - Primary category **Health & Fitness**; SKU; bundle ID `dev.timkrebs.ryft`
3. **Age rating.** Answer the updated questionnaire: "Medical or Treatment Information:
   None", no unrestricted web access: the in-app Safari opens only fixed pages, our own legal
   pages and, with tracker setup on, the tracker makers' Apple Health help pages on hosts the
   build lists. No address bar, no search, no links typed in. No user-generated content shared
   with others. **Made for Kids: No.**
4. **App Privacy.** Answer exactly as `PrivacyInfo.xcprivacy`:
   - Health, Fitness, Email Address, Name, User ID, Device ID, Other User Content, Other Diagnostic Data:
     all *linked to the user*, *not used for tracking*, purpose *App Functionality*; Device ID and Other Diagnostic
     Data also *Analytics*
   - Product Interaction and Other Usage Data are unlinked and unused for tracking, with purpose *Analytics*.
   - Performance Data is unlinked and unused for tracking, with purposes *Analytics* and *App Functionality*.
     Crash Data is unlinked and unused for tracking, with purpose *App Functionality*.
   - no third-party advertising, no tracking
5. **URLs.**
   - Privacy Policy `https://ryftlab.de/privacy`
   - Support `https://ryftlab.de/support`, with a contact email
   - Marketing `https://ryftlab.de`
6. **Privacy policy contents.** It must cover:
   - what is collected (the types above, and what comes from Apple Health) and why
   - processors: AWS eu-central-1 hosts the RYFT platform; Supabase (EU) handles sign-in; PostHog (EU)
     receives usage analytics only from users who opt in (consent, Art. 6(1)(a)). Sentry (EU) receives crash reports
     only after the user separately opts in and agrees to a privacy version that names Sentry. The reports are unlinked
     and unused for tracking.
   - retention, and deletion: in the app via Delete account, which also revokes Sign in
     with Apple
   - GDPR rights (access, export via Export my data, rectification, erasure,
     objection) and the right to complain to a supervisory authority
   - contact
   - that RYFT is not a medical device
   - that Health data is never used for advertising or sold
7. **Terms of Use** at `https://ryftlab.de/terms`, with the same not-a-medical-device
   sentence.
8. **Universal links.** Serve
   `https://ryftlab.de/.well-known/apple-app-site-association` with `applinks` for
   `<TEAMID>.dev.timkrebs.ryft` on `/auth/*`. Then add `https://ryftlab.de/auth/callback`
   to Supabase's redirect URLs and switch `SupabaseConfig.redirectURL`. `ryft://` stays as
   the fallback.
9. **Screenshots.** 6.9" and 6.5", dark theme, English, generated from the demo
   account (`scripts/screenshots.sh`). Show the app in use, not the login (2.3.3).
   Promotional text, keywords, description: say that it integrates with Apple Health (2.5.1).
10. **App Review notes.**
    - Release offers Continue with Apple and Continue with Google. Email sign-in, Create
      account and password reset are unavailable.
    - the demo account's sign-in details. **Open (owner, RFT-195):** the demo account signs
      in by email, which the Release build doesn't offer. Options and next step:
      `docs/TESTFLIGHT.md` → Review Notes.
    - "RYFT reads heart rate, HRV, resting HR, respiratory rate, SpO₂, VO₂ max, active
      energy, steps, sleep and workouts from Apple Health (written there by Garmin
      Connect). It computes recovery, strain and sleep scores in the user's RYFT account.
      HealthKit background delivery keeps the scores current after a night's sleep or a
      workout without opening the app."
    - that the demo account already has 30 days of data, because a review device has no
      Garmin history
    - "`LSApplicationQueriesSchemes` lists the companion apps of the supported trackers (Garmin
      Connect, Oura) so that Today's 'Nothing new from …' hint can offer 'Open Garmin Connect'. RYFT
      asks only about the companion app whose data has stopped arriving in Apple Health, only while
      that hint is on screen, and never stores or sends the answer. Without the app, the hint opens its App Store page." (ADR 0012)
11. **Export compliance.** `ITSAppUsesNonExemptEncryption = NO` is set, so no
    questionnaire per build.
12. **EU.** DSA trader status in App Store Connect → Business.
13. **TestFlight.** An internal group first, then an external group (beta review), with
    the same review notes.
14. **Accessibility Nutrition Labels.** Enter the answers from §4.
15. **Before submitting.**
    - archive with `make archive`
    - Organizer → Generate Privacy Report must list the §1 types, including Crash Data for Sentry. PostHog's
      bundled PLCrashReporter still has crash autocapture disabled.
    - run the `StoreSmokeUITests` with the demo account
    - one run on an iPad (compatibility mode)
