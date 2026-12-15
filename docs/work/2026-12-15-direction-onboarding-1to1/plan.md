# Direction live: onboarding and sign-in 1:1 from Figma (owner's device test, round 1)

Owner, 2026-12-15, after the F2 + A + B device test: the onboarding screens don't match the Figma prototype and must
match it 1:1; Google sign-in is missing; email sign-in is still there and must go.

Worktree `.worktrees/direction-ab`, branch `feat/direction-ab`, **uncommitted** (F2 review fixes + A + B, ~126 paths).
Don't commit, stash, reset or clean. Don't touch B's or F2's work.

## Goal
With `app.design_direction` on, sign-in and onboarding look and move exactly like the Figma frames
(file `MAChpyOXAIV6loMbRtzZx4`), on the real services (`AuthService`, `OnboardingCoordinator`, `AppRootGate`).

## Facts found by the lead
- `HEAD` (`c803cfc2`, on main via #237) still holds the 1:1 prototype that Package A deleted in the working tree:
  `Ryft/Direction/Screens/Onboarding/DirectionOnboarding.swift`, `DirectionOnboardingFlow.swift`,
  `DirectionOnboardingChoices.swift`, `DirectionOnboardingActions.swift`, `DirectionOnboardingPreviews.swift`,
  `Ryft/Direction/Mock/DirectionOnboardingFixtures.swift`; A also modified `DirectionOnboardingIllustrations.swift`,
  `DirectionOnboardingWelcome.swift`, `DirectionWelcomePicture.swift`, `Components/Controls/DirectionOnboardingProgress.swift`,
  `Design/DirectionOnboardingMetrics.swift`, and removed the onboarding shots from `RyftTests/Direction/DirectionScreenshotTests.swift`
  (`onboarding-account` … `onboarding-all-set`). Use `git show HEAD:<path>` / `git diff HEAD -- <path>` to see them.
- Frame reads: `docs/work/2026-12-12-direction-ui/figma/frames.md` rows 34–45 and `figma/frames/132-*`; transitions in
  `figma/connections-batch-4.md` → "Onboarding (batch 10)"; copy in `docs/work/2026-12-12-direction-ui/strings.json`.
- Google is missing on the owner's device because Debug builds use `RYFT_AUTH_ENTRY = legacy`
  (`Config/Production.xcconfig:24`), and `AuthEntry.welcomeOptions` (`Ryft/App/SupabaseConfig.swift:67`) then gives
  Apple + Create account + Log in, no Google. `DirectionLiveSignIn` follows `welcomeOptions`. Email auth is off on the
  server since 2026-11-26.

## Frames
| Step | Frame | Route (prototype) |
|---|---|---|
| 1 · Welcome (3 pages) | `132:591`, `167:1873`, `167:1947` | `.welcome` |
| 2 · Account | `132:653` (Apple `132:708`, Google `132:711`) | `.account` |
| 3 · Consent | `132:749` | `.consent` |
| 4 · Goal | `132:795` | `.goal` |
| 5 · About you | `132:850` | `.aboutYou` |
| 6 · What do you wear | `132:898` | `.wear` |
| 7a · Direct connection | `132:962` | `.direct` |
| 7b · No device | `132:1028` | `.noDevice` |
| 8 · Apple Health | `132:1088` | `.appleHealth` |
| 9 · Connected | `132:1154` | `.connected` |
| 10 · Notifications | `132:1212` | `.notifications` |
| 11 · All set | `132:1262` | `.allSet` |

## Tickets (one Codex task each, lead verifies)
1. **Restore + wire** (Codex). Restore the prototype views, flow, illustrations, transitions and
   `OnboardingProgress` (6 steps) from `HEAD`. Drive them from the live state: `Ryft/Direction/` stays views on plain
   inputs and action closures (no app types); `Ryft/DirectionLive/` maps `AuthService`, `OnboardingCoordinator` and
   `AppRootGate` to those inputs, on F1's/A's pattern (`DirectionLiveGates.swift`). Replace A's own gate pages where a
   Figma frame exists; keep A's pages only as the base for steps Figma doesn't draw, restyled in the Figma flow's
   language.
2. **Sign-in Apple + Google only** (Codex, same task). Welcome (3 pages) → Account (`132:653`) with Sign in with Apple and
   Sign in with Google through the existing `AuthService` Google path (`continueWithGoogle`), shown regardless of
   `AuthEntry` in Direction. Remove every email path from Direction and DirectionLive: create account, log in, email
   and password fields, forgot password, check your inbox, `AuthRoute` routes, email hints in `DirectionLiveGates`
   (e.g. `AccountHintSheet.text(for:emailSignIn:)` — pass `false`/drop email wording in Direction). Don't change the
   flag-off app (`Ryft/Features/Auth/*`, `WelcomeView`) or `AuthEntry`.
3. **Tests + shots** (Codex, same task): scan test, class tests, restored onboarding screenshots, live captures.

## Acceptance criteria
- A1. Flag on, signed out: Welcome carousel (3 pages, swipe + taps as in `132-591-v2.interactions.md`) → Account with
  exactly two providers, Apple and Google. No email, password, "forgot password", "check your inbox", "create account"
  or "log in" anywhere reachable from the Direction root.
- A2. Signed in, the coordinator's steps render in the Figma pages in Figma's order, with the Figma progress (6 steps,
  route → step as `DirectionOnboardingRoute.progress`) and the prototype's slide transitions (through
  `Theme.Motion.respecting` / `reduceMotion`).
- A3. Steps Figma doesn't draw (invite code, analytics choice, crash-report choice, separate Art. 9 consent for sex and
  weight, Garmin/tracker setup, account hint, re-consent) are built in the Figma flow's visual language, from the
  nearest frame's layout and components, at the place the coordinator needs them. None is dropped.
- A4. Every guarantee A built still holds and its tests stay green: consent gate, named Art. 9 consent for sex and
  weight, "Not now" on Apple Health, invite gate, withdrawal, account switch (`AccountBinding` / `isCurrent`), nothing
  uploads before the existing gates.
- A5. Figma sample numbers are never shown as the user's data: live inputs show what the app has, or an honest state.
  A Figma choice without a write path (e.g. Goal, if there is none) is filed in `docs/API_REQUESTS.md`, not invented.
- A6. Flag off: the current app, unchanged.
- A7. EN + DE complete for every new/restored string, 44 pt controls, VoiceOver labels.

## Risks
- The prototype's own route stack (`DirectionOnboardingFlow.path`) vs. the coordinator's step machine: the coordinator
  stays the source of truth; Back only where the coordinator offers it.
- Strings: never re-serialise the catalogs wholesale; diff them semantically.
- Hosted keyboard tests (trap 13).
</content>
</invoke>
