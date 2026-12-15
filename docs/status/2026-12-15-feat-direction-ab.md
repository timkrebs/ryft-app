## 2026-12-15 · Direction live, packages A and B (account; W2 Today, Recovery, Sleep, Effort; W3 Health, Devices & sync)

PR: #243 (committed onto its branch after the owner's device test passed, 2026-12-15).

- **Done (uncommitted, simulator-verified):** F2's review fixes merged into package A; Today, Recovery, Sleep details,
  Effort, the Health tab, Devices & sync and Apple Health read the existing models behind `app.design_direction`.
  Temperature hidden; "Compared with your baseline" replaces "What moved it"; no readiness interval, no Age countdown.
- **Open:** device test (owner). The effort write has no offline queue in the current app either: offline it isn't
  saved and says so (owner decision whether to add a durable outbox). `DirectionDetailNavigationTests` is flaky on
  clean `c803cfc2` too (not this change). The `computedAt` guard in `ReadModelWrite` also applies with the flag off:
  review before the PR.
- **Blocked on Apple / Supabase / owner:** nothing.

## 2026-12-15 · Direction round 3 (owner device test 10:30): Consent and About you 1:1, Today loading, Today vs 116:494

- **Done (uncommitted, simulator only):** Consent (132:749) with two unticked choices, analytics through its existing
  path, Back signs out to Account; About you (132:850) as four field cards with the named sex-and-weight consent and
  the live estimate; Back per `docs/work/2026-12-15-direction-round3/back-buttons.md`; Today loading skeleton (137:1033);
  one dash per missing value; percent beside its number; My Focus wired to HRV; status table `f4-status.md`.
- **Open:** gaps filed: strain as percent of target, goal-based focus metric (API_REQUESTS.md).
- **Blocked on Apple / Supabase / owner:** nothing.

## 2026-12-15 · Direction onboarding and sign-in

- **Done:** Direction uses the restored onboarding layouts with the live coordinator and offers Apple and Google
  sign-in. Goal choices outside the platform contract and the requested sync counts are in `docs/API_REQUESTS.md`.
  Direction waits for the new account's onboarding state at sign-in.
- **Device:** the owner's device rounds 1–3 passed (2026-12-15). Figma side-by-side captures were not taken; the owner
  accepted the screens on the device.
- **Flag off:** an About-you save in demo mode writes nothing and shows no saved state (demo has no account).
