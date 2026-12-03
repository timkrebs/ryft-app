# TestFlight — beta for friends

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
   - **Fresh install:** sign up with an invite code → consent → about you → Health → the
     first import → Today calibrating.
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
   The first build of a version goes to **Beta App Review**, which takes about a day.
   Later builds of the same version usually pass at once.
3. Turn on **Public Link** and send it to friends together with an **invite code**
   (`../plattform` `OPERATIONS.md` → Invite codes; one code per person, or one code with
   `max_uses`). Without a code the app stops at "Invite code". Testers must be **16 or
   older**: the consent screen says so, and About you offers birth years only up to this
   year − 16 (the platform refuses later ones). The age rating in App Store Connect has to fit.
   New accounts go through: invite code → consent → About you (birth year; can be skipped)
   → What do you wear? (only while `devices.setup` is on) → Apple Health → the first import →
   Today calibrating.
4. The tester limit and the link can be changed later. Each build **expires after 90
   days**, so upload a new one before then.

## 4. App Store Connect fields (TestFlight → Test Information)

| Field | Value |
| --- | --- |
| Beta App Description | see below |
| Feedback Email | the address you read (e.g. `support@ryftlab.de`) |
| Marketing URL | `https://ryftlab.de` |
| Privacy Policy URL | `https://ryftlab.de/privacy` |
| Sign-in required | **yes**: user name `review@ryftlab.de`, password from Vault (`seed_demo.sh`). Enter it **only here**, never in the repo. **Open (owner, RFT-195):** this is an email account, and builds from `Config/Release.xcconfig.example` (`social`) have no email sign-in, so the reviewer can't use it as it stands. See the note above Review Notes. Run `seed_demo.sh` before every submission, so the 60 days of data are fresh and the consent matches the privacy policy in force (it consents to the current version and sets birth year 1990). Run it again after a new policy version goes live. |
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

**Open (owner, RFT-195), before the next external submission.** The Release build offers Continue with Apple and
Continue with Google only (`docs/AUTH_ROLLOUT.md`). The owner's 2026-12-02 answer was a quiet email "Log in" link for the
reviewer, but the repo records email sign-in as off in the hosted Supabase project, so the build has no such link. Pick
one: (a) a demo account that signs in with Apple or Google, seeded like `review@ryftlab.de`, with its details in the
Sign-in required field; or (b) email sign-in back on in Supabase plus the quiet link (a follow-up app PR). Then replace
the bracketed paragraph below.

> RYFT is a wellness app for people aged 16 and over. It reads heart rate, HRV, resting
> heart rate, breathing rate, blood oxygen, VO₂ max, steps, active energy, sleep and
> workouts from Apple Health. It writes to Apple Health only if the user
> turns on "Save strength workouts to Apple Health": one workout per logged strength
> session, nothing else. It sends
> the data to the RYFT platform (EU), which calculates recovery, strain and sleep scores.
> Full scores need a watch or ring that writes heart rate and sleep to Apple Health. With
> an iPhone alone, the app shows steps and explains what is missing.
>
> **Demo account:** [how the reviewer signs in: open, see above]. The account already has 60 days of data, so Today, Sleep, Strain, Train and Insights
> all show scores. It has beta access, consent to the current privacy policy and a birth
> year on file, so the invite code, consent and About you steps do not appear for it.
> The app may ask "What do you wear?" once; choose any device or tap Skip. Then allow
> Apple Health access (an empty Health store is fine).
>
> **New accounts** see: invite code → consent to health-data processing (it states the
> minimum age of 16) → About you (birth year, 1920 to this year − 16; optional) → What do
> you wear? (if shown) → Apple Health.
>
> Sign-in is Sign in with Apple or Continue with Google. There is no email sign-up or
> password sign-in in this build.
>
> **Account deletion:** Profile → Delete account. It erases all data on the platform and
> the sign-in, and revokes the Apple grant.
>
> **Notifications** are optional and asked for only after the first sync.
>
> RYFT is not a medical device; the app says so on Insights and in Profile → About.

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
