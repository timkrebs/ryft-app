# External TestFlight review access

Branch `docs/beta-review-access` from `44d03d79`

## Done

- Corrected the review instructions for the Direction release. The email-only review login cannot sign in to a fresh social build. Advanced only includes the demo section in Debug. A RYFT invite is redeemed after authentication.
- Kept the replacement English notes as a draft for a verified test account. Separated review of sample history from optional permissions on a fresh account and deletion on a disposable account.
- Checked the Release authentication setting, eight English and German navigation labels against the local unsigned Release app, the live account deletion confirmation and internal document links. This branch changes documentation only.

## Open

- Confirm an unattended sign-in from a clean device using the private review instructions. Verify beta access, sample history with an empty Apple Health store, and the return after a relaunch on the exact signed candidate. No physical device or external submission in this check.

## Blocked on Apple, Supabase or the owner

- RFT-195 requires an owner decision and a working review identity before external submission. No provider, account, invitation, App Store Connect setting or live service changed.
