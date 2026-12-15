# Review — onboarding and sign-in 1:1 (round 1)

## code-reviewer: no blockers
- Fixed: Apple/Google 400 said "Email or password is wrong" (AuthService) → own social message, test added.
- Fixed (lead decision, Figma deviation): "I don't have a device" recorded a Health skip it never asked → 7b now goes
  through Apple Health (with "Not now") to Notifications; test added.
- Fixed: `print("DIAG …")` left in DirectionLiveHostedTests.
- Open (nit): "Decide later" on Goal is in memory only; after a relaunch mid-onboarding, Goal shows again.
- Open (nit): Account page shows `signOutNotice` only after tapping past Welcome.

## security-privacy-reviewer: no blockers
- Fixed: `checkingSwitch` could stay set when the account changed mid-check (stuck "Use another account").
- Open (low, Debug `legacy` only): a password-reset session restored in a later launch with Direction latched lands in
  the tabs without the new-password sheet. Release is always `social`.

## Lead (simulator captures)
- Open: About you shows "Units: Imperial" next to "78.2 kg" (mock settings) — the unit row and the weight unit disagree.
- Open: `DirectionLiveHostedTests/capturesLivePackageB()` fails in shot mode (`make direction-live-shots`); the B
  suite itself passes. Not yet diagnosed.
- Goal, About you, Wear and later steps have no Back control (the coordinator has no step back); Figma draws one.
