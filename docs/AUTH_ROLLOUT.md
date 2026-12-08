# Apple and Google sign-in rollout

`RYFT_AUTH_ENTRY` is a build setting. Release is always `social` (below). Set another value only in a Debug candidate's
`Config/Debug.xcconfig`, for validation.

## Builds

Since RFT-195 the Release configuration is `social`. The committed `Config/Production.xcconfig` sets it per
configuration (`RYFT_AUTH_ENTRY_Release = social`, `RYFT_AUTH_ENTRY_Debug = legacy`), so a local
`Config/Release.xcconfig` copied before RFT-195 archives `social` too. Three checks back it:

- `Ryft/App/ReleaseAuthEntryGuard.swift` fails to compile any non-Debug build that doesn't resolve to `social`, for
  example a local xcconfig that sets `legacy`. It also fails **every archive** that isn't `social`, in any
  configuration and even with `DEBUG` added: `OTHER_SWIFT_FLAGS` (set only in `Production.xcconfig`) passes the entry
  and the build action to it, so Organizer and a direct `xcodebuild archive` stop in the app target's compile. A real
  Debug archive was checked to fail there (PR #187, Codex r2). No project-file change: Xcode owns the pbxproj.
- `make archive` and CI's TestFlight job read the archived `Info.plist` and stop before export or upload unless
  `RyftAuthEntry` is `social` (`scripts/check-release-auth-entry.sh --archive`).
- `make lint` (`make check-auth-entry`) resolves stale and wrong `Release.xcconfig` fixtures, and the archive flags, in
  a temporary copy of the project and `Config/`; the developer's own `Config/` is never written and is checked unchanged.

Only a local xcconfig that replaces `OTHER_SWIFT_FLAGS` without `$(inherited)` could get past the compile guard; the
plist check after `make archive` and in CI still stops that archive. If the owner wants the plist checked in Organizer
too, add a Run Script phase to the `Ryft` target in Xcode (last, "Based on dependency analysis" off, input file
`$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)`):

```sh
if [ "$ACTION" = install ]; then
  v=$(/usr/libexec/PlistBuddy -c 'Print :RyftAuthEntry' "$TARGET_BUILD_DIR/$INFOPLIST_PATH")
  [ "$v" = social ] || { echo "error: archive RyftAuthEntry is '$v', must be social (docs/AUTH_ROLLOUT.md)"; exit 1; }
fi
```

A `transition` or `legacy` candidate is a Debug build now: set `RYFT_AUTH_ENTRY` in `Config/Debug.xcconfig`.

Welcome offers Continue with Apple and Continue with Google. Create account, Log in and password recovery are not
reachable. A recovery link still pending from an older build is spent without the password form. Debug, the simulator
and all tests (the scheme's Test action is Debug) stay `legacy`.

The owner decided on 2026-12-02 to go straight to `social`, without a `transition` build. Existing email accounts
(testers, the smoke account, the demo account) were to sign in through a quiet email "Log in" link. The repo records
Supabase email sign-in as off (`docs/work/2026-11-27-profile-groups/plan.md`), so the `social` build has no such link
and the reviewer's way in is an open owner question (`docs/TESTFLIGHT.md` → Review Notes).

**An email account that is still signed in** keeps its session through the update (Keychain). In the `social` build,
Log out on such an account (no Apple or Google identity) first opens **Sign-in methods**. That page explains why and
gives two equal choices: add Apple or Google now, or log out anyway after a plain warning that the account can't be
reopened from the app. Onboarding's own sign-outs ask the same (`AuthService.signOutNeedsSignInMethod`): the invite
gate's "Use another account" and the account hint's "Use the other account" show a warning first (Add Apple or Google,
Use another account anyway, Cancel), and the session stays until the person chooses. In `social` the hint for an
email account never says to log in with email. Deleting the app has no such stop, so tell email testers to add a
provider first.

**An email account that is already signed out** has no way in from a `social` build. Support recovers it by hand.
There is no app or server route for this, and nothing is merged or deleted:

1. The tester asks the support mailbox for recovery and names the Google address they want to use. A From: address can
   be forged, so it proves nothing. Reply only "we'll write to the account's address": say nothing about whether
   either address has an account.
2. **Prove the account.** The operator looks the account up in Supabase → Authentication → Users. If it exists and has
   only the `email` identity, the operator sends a one-time code in a **new** email (not a reply) to the address stored
   in Supabase. The tester sends the code back.
3. **Prove the Google address.** The operator sends a second one-time code in a new email to the Google address. The
   tester sends that code back too. The operator checks that no user has the Google address. If one does, stop: no
   merging.
4. The operator changes the account's email to the Google address and marks it confirmed: Supabase dashboard, or the
   Admin API `updateUserById` with `email` and `email_confirm: true`. **Copy** the address from the step 3 email; never
   retype it.
5. The tester taps Continue with Google. Supabase links the verified Google identity to the user with that confirmed
   email (its automatic linking, above), and the app opens the original account.
6. The operator checks that the UUID is unchanged and that the account now has a `google` identity. Log the UUID, both
   addresses, the time and the operator in the support record. Then the tester adds Apple under Sign-in methods if they
   want it.

The privacy policy has to say that support processes email addresses for account recovery (owner, before first use).

**Unverified:** step 4 relies on Supabase's automatic linking by verified email. Rehearse it once with a dedicated email
account before using it for a tester. If the linking doesn't happen, Supabase creates a new account instead: delete that
empty account and escalate, without merging anything by hand. This doesn't work with Apple's Hide My Email, which
gives a relay address the operator can't know in advance, so use Google.

| Setting | Welcome and account access |
| --- | --- |
| `legacy`, unset, or unrecognized | Existing Sign in with Apple and email access. Google stays hidden. |
| `transition` | Adds Google and leaves legacy email access available. Existing users can add Apple or Google under **Profile → Account → Sign-in methods** after signing in. |
| `social` | Shows Apple and Google in Welcome. Email entry, password recovery callbacks and change-password UI are hidden in this build. Keep the previous build and an approved legacy access plan until support and the reviewer account can use the new entry points. |

Google uses the pinned Supabase Swift SDK's authorization-code PKCE flow through the system authentication session. Allow the exact `ryft://auth/oauth/callback` URL in the intended Supabase project. Existing email confirmation and recovery keep `ryft://auth/callback` during transition. Configure the Google Web OAuth client with that Supabase project's HTTPS `/auth/v1/callback` URL as the redirect. Store the Google client secret only in the approved server-side configuration. Keep the existing native Apple capability and Supabase configuration.

Enable Supabase manual identity linking in the approved test environment before exercising **Add Google sign-in**. The linking request is authenticated by the current Supabase session and the App checks the original account before exchanging the callback. Signing in while signed out uses Supabase's provider behavior, including its documented verified-email automatic linking. RYFT does not match email addresses, merge accounts, or delete older credentials in the App.

The Release configuration is `social` since RFT-195. Before a `social` build reaches external testers or App Review,
verify the hosted settings with dedicated accounts (the owner's device list in PR #187). Check new Apple and Google sign-in, cancellation and retry, expired credentials, account switching during a pending link, and a Google identity already linked to a different account. Sign in to a legacy email account first, add a provider, sign out, and use that provider to verify the original account UUID and data are retained. Confirm the supported recovery path and App Review credentials. Do not disable legacy sign-in at the Supabase project until the transition is complete and approved.

Signed-out support opens the existing support mailbox with an empty message. Signed-in feedback only attaches diagnostics when the user opts in.

[Google provider setup](https://supabase.com/docs/guides/auth/social-login/auth-google) · [Supabase identity linking](https://supabase.com/docs/guides/auth/auth-identity-linking) · [Supabase redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)
