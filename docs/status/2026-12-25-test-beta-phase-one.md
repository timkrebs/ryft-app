# Phase one · offline workout replay and candidate checks

Branch `test/beta-phase-one` from `7932cdbf`

## Done

- Added a disk-backed regression for sets before and after reopening, offline finish, repeated flush and reopened confirmation. The requests use a stub. No app behavior changed.
- iOS 27.3 simulator: 533 tests in 29 suites, 112 flag and consent tests in 10 suites, seven performance tests and the German onboarding UI walkthrough through the account page passed. The first simulator runner launch failed. The rerun passed. Hosted onboarding still logs repeated navigation updates within a frame. Lint passed.
- Physical iPhone 16 Pro, iOS 27.2.1: on the earlier installation, Today and the sleep detail agreed on duration and interval. A signed local Debug update to 1.1.0 (20261225.135000) launched and retained the existing account per owner confirmation.
- Power Profiler on the update: mean process CPU 1.39% across 6,117 samples in a 60-second capture while charging. Lifecycle state unknown in the trace. No battery drain or workout baseline inferred. Raw traces remain local.

## Open

- Keep the candidate matrix open. Reopening storage is not a process kill. Verify the signed distribution build with actual network loss, one confirmed backend workout, HealthKit source comparison, permission changes, account isolation, fresh onboarding and minimum OS. Repeat active workout energy measurements unplugged.

## Blocked on Apple, Supabase or the owner

- Use a dedicated test account and controlled Health data for destructive, consent and write scenarios. No personal records or production flags changed by the test harness.
