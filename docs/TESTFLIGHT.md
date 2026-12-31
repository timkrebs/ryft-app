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
| Sign-in required | **Pending the owner's answer (RFT-195).** Release builds are `social` (Apple and Google only), so the email account `review@ryftlab.de` can't sign in to them. Draft for proposal (a): **no**: the reviewer signs in with their own Apple ID. The invite code for App Review goes in the Review Notes field only, never in the repo. With (b) instead, this stays **yes** with `review@ryftlab.de` and the password from Vault (`seed_demo.sh`), and `seed_demo.sh` runs before every submission, so the 60 days of data are fresh and the consent matches the privacy policy in force. |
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

**Pending the owner's answer (RFT-195), before the next external submission.** The Release build offers Continue
with Apple and Continue with Google only (`docs/AUTH_ROLLOUT.md`), and the repo records email sign-in as off in the
hosted Supabase project. The architect proposes:

- **(a), drafted below:** the reviewer uses Sign in with Apple with their own Apple ID. The notes carry an invite code
  reserved for App Review, and point to Profile → Devices and sync → Demo data for scores. No shared credentials, nothing in Supabase
  changes. The code is limited to a few uses, expires, and is revoked once the review is done. Anyone who reads the
  notes could otherwise join the beta with it. Before submitting: reserve the code (`../plattform` invite tooling, owner), paste it into the notes in App
  Store Connect only, and on a fresh install of the candidate build follow only these notes on a device.
- **(b):** email sign-in back on in Supabase, plus a quiet email "Log in" link in the app (a follow-up app PR), with the
  seeded `review@ryftlab.de` account as before.

Until the owner answers, the notes below are the (a) draft.

> RYFT is a wellness app for people aged 16 and over. It reads heart rate, HRV, resting
> heart rate, breathing rate, blood oxygen, VO₂ max, steps, active energy, sleep and
> workouts from Apple Health. It writes to Apple Health only if the user
> turns on "Save strength workouts to Apple Health": one workout per logged strength
> session, nothing else. It sends
> the data to the RYFT platform (EU), which calculates recovery, strain and sleep scores.
> Full scores need a watch or ring that writes heart rate and sleep to Apple Health. With
> an iPhone alone, the app shows steps and explains what is missing.
>
> **Signing in:** tap Continue with Apple and use your own Apple ID (Hide My Email is
> fine). RYFT is an invite-only beta: when asked for an invite code, enter
> [App Review invite code, entered in App Store Connect only]. Then you see consent to
> health-data processing (it states the minimum age of 16) → About you (birth year, 1920
> to this year − 16; optional) → What do you wear? (if shown; choose any device or Skip)
> → Apple Health (an empty Health store is fine).
>
> **Scores without a watch:** a new account has no history, so Today starts as
> "calibrating". To see every screen with sample data, open Profile → Devices and sync
> and switch on Demo data (under Advanced). Today, Sleep, Strain, Train and Insights then
> show scores.
> Switch it off to return to your own account's data.
>
> Sign-in is Sign in with Apple or Continue with Google. There is no email sign-up or
> password sign-in in this build.
>
> **Account deletion:** Profile → Delete account. It erases all data on the platform and
> the sign-in, and revokes the Apple grant. You can delete the account you created for
> the review this way.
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
