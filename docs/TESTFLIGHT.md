# TestFlight

For the **19 January 2027 public beta candidate**, cover the free RYFT paths without companions. Verify that sign-up, Today, weekly planning and profile work without a character, level or collection. RYFT Plus stays outside this beta. Follow the [release checks](work/2026-12-25-beta19-reliability/README.md) before expanding invitations. The pilot instructions below describe the smaller group.

## Friends pilot

How the beta gets from Xcode to 5–10 friends on external TestFlight, and past Beta App
Review. The per-build "What to test" texts are in `docs/TESTFLIGHT_NOTES.md`; CI's
nightly upload and approved external distribution are described in `docs/CI.md`.

Before the first external build, the platform must be live:
- the Beta deploy: consent, invite gate, the demo account and the legal pages
  (`../plattform/CLAUDE_FOLLOWUP_BETA.md`)
- `https://ryftlab.de/privacy` published, not just a draft

## 1. Archive and upload

**Build numbers.** Every build, from `make archive` or from CI, is numbered by
`scripts/build-number.sh` with the UTC build time, `yyyyMMdd.HHmmss`. Numbers therefore
only go up, and both paths can be mixed freely.

**From CI (usual):**
- **Nightly** (`nightly.yml`, 01:00 UTC): archives `main` and uploads it to **Internal** when
  anything landed since the last build, with the commits as What to Test. The version stays
  whatever `VERSION` says; only the build number moves.
- **External** (`weekly.yml`, manual): after physical iPhone tests and explicit approval,
  select their exact build number. Review the pinned build and source commit before approving
  the `external-testflight` environment. CI distributes the existing build.
- **A new version:** `make release BUMP=minor` (or `patch`, `major`, or `VERSION=X.Y.Z`) on a
  clean, up-to-date `main` opens the PR `release: X.Y.Z` (`VERSION` raised, CHANGELOG's
  Unreleased moved under it). Merge it when green; `release.yml` then tags `vX.Y.Z` and
  uploads that merge commit to **Internal**. `DRY_RUN=1 make release BUMP=minor` shows what it would do.
  Details: `docs/CI.md` → Versions and build numbers.

**Option A, Terminal:** `make archive` (Release, version from `VERSION`, build number
from `scripts/build-number.sh`). It checks the fonts and `make lint` (including `check-entitlements`)
first. Then upload `build/export/Ryft.ipa` with Organizer → Distribute App, or with
`xcrun altool --upload-app -f build/export/Ryft.ipa -t ios` and an API key.

**Option B, Xcode:**
1. Product → Archive, with the Ryft scheme and *Any iOS Device*. First set
   **Build** (General tab) to the output of `sh scripts/build-number.sh` on **both** the
   Ryft and RyftWidgetsExtension targets: each target sets its own value, and App Store
   Connect rejects an extension whose build differs from the app's. Without this, the
   archive carries `1` and the upload is rejected. `make archive` passes the number to
   every target by itself, so prefer it.
2. Organizer → Distribute App → App Store Connect → Upload.
3. Keep automatic signing. The export re-signs `aps-environment` as `production`.

Wait for "Processing" to finish in App Store Connect → TestFlight (usually 5–15 min).
Export compliance is answered by `ITSAppUsesNonExemptEncryption = NO` in `Info.plist`,
so no question appears.

## 2. Internal test first (your phone)

1. TestFlight → **Internal Testing** → add yourself to a group (App Store Connect users
   only; no review needed).
2. Install from the TestFlight app. This is a production-signed build:
   - push goes through **production** APNs
   - the Debug-only Developer section doesn't exist
3. Check on that build:
   - **Fresh install.** Sign in, redeem an invite if asked, then complete the consent and profile steps.
     Record which device, Apple Health and notification choices appear. Try deferring optional access on
     a dedicated test device and check the way back in Profile. With synthetic history, check the first
     import. With an empty history, check the empty states. Use a separate test account for each path.
   - **Production push:**
     - The registration logs once to the console (`dev.timkrebs.ryft`, category `push`):
       `push registration env=production`. The same `env` is in Report a problem →
       diagnostics.
     - On the platform, check that `POST /v1/devices/{id}/push` stored `production`.
     - Then send a test push with the platform runbook (`OPERATIONS.md` → Push → test
       push) and confirm it arrives.
   - **Feedback:** Report a problem once, including the two-finger long-press, which is
     TestFlight only.

## 3. External group "External"

1. TestFlight → **External Testing** → **+** → group **External** (the name the workflows use).
2. Add only the exact build from the physical iPhone test record after explicit approval.
   Resolve [review access](#review-notes-en) before submitting. Allow time for
   [TestFlight App Review](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/).
   Wait for approval before inviting external testers.
3. Turn on **Public Link** and send it to friends together with an **invite code**
   (`../plattform` `OPERATIONS.md` → Invite codes; one code per person, or one code with
   `max_uses`). Without a code the app stops at "Invite code". Testers must be **16 or
   older**: the consent screen says so, and About you offers birth years only up to this
   year − 16 (the platform refuses later ones). The age rating in App Store Connect has to fit.
   Check the fresh install steps above on the candidate. A tester invitation and a RYFT account's
   access are separate. A first import needs a connected data source.
4. The tester limit and the link can be changed later. Each build **expires after 90
   days**, so upload a new one before then.

## 4. App Store Connect fields (TestFlight → Test Information)

| Field | Value |
| --- | --- |
| Beta App Description | see below |
| Feedback Email | the address you read (e.g. `support@ryftlab.de`) |
| Marketing URL | `https://ryftlab.de` |
| Privacy Policy URL | `https://ryftlab.de/privacy` |
| Sign-in required | **Yes.** RYFT requires authentication. The owner still needs to choose and verify a working review login (RFT-195). Keep credentials in the private review fields in App Store Connect. |
| Review Notes | see below |
| What to Test | from `docs/TESTFLIGHT_NOTES.md`, for the build |

### Beta App Description (en)

> RYFT turns what your watch or ring writes to Apple Health into three daily numbers:
> recovery, strain and sleep, each scored against your own baseline. This beta is for a
> small group of friends aged 16 and over. Install, enter your invite code, and wear your
> device to bed.
> Scores sharpen over the first week. Feedback: Profile → Report a problem, or
> TestFlight's screenshot feedback.

### Review Notes (en)

**Hold external submission until RFT-195 is resolved.** A reviewer starting with a fresh install
must be able to sign in and reach the features under review. See Apple's
[review information fields](https://developer.apple.com/help/app-store-connect/reference/app-review-information)
and [App Review Guidelines, section 2.1](https://developer.apple.com/app-store/review/guidelines/#app-completeness).

- [Release sign-in](AUTH_ROLLOUT.md) offers Apple and Google. The existing email-only review
  account cannot sign in to a fresh installation. An invitation alone cannot authenticate a reviewer.
- The previous proposal relied on the reviewer's personal Apple Account and a Demo data switch.
  [Direction's Advanced page](../Ryft/Direction/Screens/Profile/DirectionProfileDataPages.swift)
  compiles the demo section only in Debug. The live profile only displays its state there.
  The legacy demo UI test runs in a separate configuration.
- The owner can evaluate a dedicated test identity using an available provider. It needs a durable,
  supported login, beta access, valid consent and synthetic history. Verify a fresh login without
  a team member approving a prompt or forwarding a code. Do not share personal accounts. Reinstating
  email sign-in would require a separate app and platform decision. A built-in alternative would
  require full review coverage and prior approval from Apple under section 2.1.

Before submitting, run the following draft on a clean device using only the private review fields
and the exact signed build. Repeat after relaunch. Check that the account opens the expected
sample history with an empty Apple Health store. Check optional prompts separately from a new
user's first run. Stop if the path needs an unavailable provider, invitation or second factor.
Record the build, commit, OS and outcome only. Never copy credentials, invite codes or personal
records into an issue, screenshot or the repository.

**Draft for a verified test account.** Confirm the provider and screens on the signed build before
using this text. Explain any extra steps privately in App Store Connect.

> Sign in using the provider and test account supplied in the review information. The test
> account has beta access and sample history. You can review these examples without connecting
> your own health data.
>
> Open Today and tap Recovery, then open Health to inspect the daily readings. Open Train to
> inspect the activity history. Tap the initials in the top right to open Profile. Devices & sync
> lists data sources. Notifications are optional. To find the deletion flow, open Profile
> → My account → Delete account. The app asks for confirmation.

Test deletion only on a separate disposable account. Keep the review account available throughout review.

## 5. Feedback: Report a problem

Testers can send diagnostics directly from the app without leaving to email or a bug tracker.

**Where testers find it:**
- **Profile → About → Report a problem:** the primary entry point
- **Error card → Details → Send to RYFT:** for reporting issues on screen

**What it includes (with "Include diagnostics" on by default):**
- App version and build
- Device model and iOS version
- Language and region
- The last 20 requests: method, path (without query parameters), status code, error code, request ID, and duration
- Sync state: phase, queue and backlog; per data type, the number of records, number of days, and the date of the newest record
- Account gates and feature flags

**Privacy:** Health values are never included. Reports queue while offline and send automatically on reconnect.

## 6. Every new build

1. Raise the build number. `make archive` does it, so does CI. Raise the version only with
   `make release` (above), never by editing `VERSION` in a feature PR: a merged `VERSION`
   change is what tags and uploads a release.
2. Add an entry to `docs/TESTFLIGHT_NOTES.md` (en + de) and paste it into What to Test.
3. Upload, wait for processing, add the build to **Internal**, check it, then add it to
   **External**.
