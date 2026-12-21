# Package E · first run: plan (ios-lead, 20 Dec 2026)

Status: **stopped before build.** Four Intro sentences or labels contradict `plattform/docs/SCORING.md` (origin/main, blob
`2bf92ab6`), and the brief says to stop and report them. Nothing under `Ryft/` or `RyftTests/` changed. The worktree is
`app/build/wt-direction-e`, branch `feat/direction-e-first-run`, based on `origin/main` `8f4a4639`.

Inputs: [sources.md](sources.md) (screens.md §0.5 and §1, plan §4, verbatim) · [design.md](design.md) (Codex E0, file:line)
· [scoring.md](scoring.md) · [strings.md](strings.md) · frames under `../2026-12-12-direction-ui/figma/frames/` (all
eight read by node, names confirmed by the lead with `get_metadata`).

## Blocking: the owner's wording (SCORING.md lines checked by the lead from the raw file)

| Frame | Sentence | SCORING.md |
|---|---|---|
| Intro 2 · Readiness `216:2164` | "1–100", "It brings your recovery and your sleep together.", "Recovery 60 %", "Sleep performance 40 %" | No-device Today's Readiness is the check-in estimate (`DirectionLiveNoDevice.swift:66`). L1230: "an estimate 0–100"; L1250: "`0.50·wellness + 0.30·duration + 0.10·regularity + 0.10·n2r` … clamped 0–100". L938: a day without a night has "no recovery and no readiness". |
| Intro 3 · Recovery `216:2267` | "1–100" | L1458: "with recovery 0–100". |
| Intro 4 · Sleep `216:2390` | "Learned from your own nights." | L827–830: learned only from 14 measured / 7 qualifying nights, "`sleep_base_source = manual`, which wins"; L842: "or to 460 without one". |
| Intro 5 · Strain `216:2493` | "How much load your heart carried today." | L387–388: muscular load joins the strain, "so a day with only a logged session has a strain". |

Also a contradiction with D2, not with SCORING.md: Intro 1 · Welcome says "Four scores, every morning." A device account gets
three score pages (D2), and Strain builds during the day.

## Other decisions needed before build

1. **No device → Apple Health.** screens.md §1 keeps 7b → Apple Health (owner's route). Today the coordinator skips Health for
   no-device (`OnboardingCoordinator.swift:603`), and a hosted test asserts that. Building 8b for no-device needs this changed.
2. **Apple Health "Not now".** The Direction Health gate has no Not now (design.md §C). D10 can't pass without it. Lead's
   proposal: wire the existing `HealthOnboardingViewModel.notNow()` (added by the lead as step 11, T).
3. **One first sync from 8b.** Today Agree and the Health-flag bootstrap can both start the first HealthKit sync. "Starts the
   first sync once" means reserving the first automatic start for 8b. That touches `Sync/` admission, so ios-architect
   writes an ADR first (design.md §C).
4. **3b for older accounts.** Proposal: 3b only after a fresh full-screen Direction consent; an account already past
   Consent isn't sent back.
5. **No real fraction** exists for the upload (`import_coverage` has counts and `complete`, no total). 8b shows no figure.
6. **All set's button** says "Open Today" but now leads to the Intro: label?
7. **Sweep delta.** None of 3b, 8b, 10 or Intro has an old-look row (10 is already Direction). The only row that drops is
   "Profile How RYFT scores: Recovery, Sleep or Strain" (`RecoveryScoreGuide`), once the replay replaces it.
8. **German.** 35 drafts in strings.md need the owner's (or package L's) wording; "Recovery is ready" has two German
   versions today.

## Tickets (once answered)

| # | Ticket | Owner | Depends on |
|---|---|---|---|
| E1 | ADR: per-account resume record (`onboarding.directionResume.<account>`), new `DirectionMilestone`s `.setupInterlude`, `.readingData`, `.intro`, first-sync reservation | ios-architect | answers 1, 3, 4 |
| E2 | 3b Setup interlude + resume (T1, T6) | Codex, ios-lead verifies | E1 |
| E3 | 8b Reading your data: one start, first accepted page or 20 s via `env.clock`, offline line `live_offline`, no figure; Health Not now; no-device route (T2, T3, T6) | Codex (sync-engineer scope) | E1, answers 1–2 |
| E4 | 10 Notifications reworked: lock screen, samples, fade; `PushRegistrar` only; absent while `push.enabled` off (T4) | Codex | – |
| E5 | Intro pager (4 or 5 pages, D2 predicate `DirectionLiveInputs.hasTracker`), today's value or a spoken example, `gauge.reveal` token (0.6 s spring, damping ≥ 0.85), once per account, Profile replay (T5, T6, S7, S8) | Codex | the owner's wording; M/PM for the token |
| E6 | Strings EN+DE in `Direction.xcstrings` | Codex + localization-editor | wording |
| E7 | Gate, Codex adversarial review (classes 1, 3, 6, 7, 10), scratch push, READY FOR DEVICE | ios-lead | E2–E6 |

Overlap: `Direction.xcstrings`, `scripts/direction-strings-extra.json`, `DirectionStringTableTests` (core fixes and U3);
`DirectionLiveHostedTests`, `DirectionLiveSourceTests`, the sweep and `old-look.md` (U3). `perf/direction-motion` has no ref
yet; `gauge.reveal` belongs to M's token set, so whoever lands first adds it.
