# RFT-192 The first run: four gaps before the public beta (ios-lead, 2026-12-03)

Brief: head-architect, RFT-192 (update 2026-12-03: #179 merged, gap 7 builds on it). Sources: the audit
`docs/work/2026-11-23-first-run/audit.md` (§1 rows 6, 7, 8, 10; §3) and its `plan.md` ("The user's pick"). Draft #145
(`feat/first-run`, round 1 reviewed) is the prior art for gaps 2, 3, 4, 6, 8: ported onto `main` where it still fits,
not merged. Feature stop 13 December; merged by 11 December or not in the beta.

**Goal.** A new account reaches Today knowing how far along it is, grants Apple Health in full or declines it for real,
and decides on notifications with an example in front of it.

## Tickets

| # | Gap | Owner | Acceptance (testable) |
|---|---|---|---|
| T0 | Spec: step indicator, notification step, Today's "connect" way back, the Health primer's new point (`docs/work/rft-192/ui.md`) | ui-designer | Seeded from #145's ui.md; Nocturne, dark, existing tokens; no reference copy |
| T1 | 1, "Not now" means not now | Codex draft → lead | Hosted: "Not now" → `bootstrap` decision makes zero `requestAuthorization` calls; Today shows the connect card; its button makes exactly one; Profile's Allow access clears the record |
| T2 | 2, the primer says what comes next | Codex draft → lead | One `OnboardingPoint` naming the sheet and "Turn On All"; the partial-grant line; no screenshot of iOS's sheet |
| T3 | 3, the step indicator | Codex draft → lead | `FirstRunPlan` counts only this account's steps; tests for Apple Watch, Garmin, no device × invite gate on/off; absent in sheets; VoiceOver "Step N of M" |
| T4 | 8, splash caption at 1.5 s on the first run | Codex draft → lead | `SplashSpec` first-run delay 1.5 s, others unchanged; test |
| T5 | 4, the notification step | Codex draft → lead | One primer type (`PushPrePromptCard` and the import card's question use it or go); only while `push.enabled` and iOS `notDetermined`; Continue → prompt; Not now → zero `requestAuthorization`; nobody asked twice in one run; no health value in the example's title |
| T6 | 6, tracker setup one decision | Codex draft → lead | Done the one pill; "Check sync" a text action; the lead says the first sync runs |
| T7 | 7, step results | Codex draft → lead | `onboarding_step_result` (step, result) enum-only; on the allow-list, in `everyCase`, in `ANALYTICS.md`; gated by `namingPolicyVersions` (no published version names it yet: `[]`), `analytics.enabled` and opt-in; no health value, no tracker name |
| L | en + de strings for T1–T7 | localization-editor | Targeted catalog edits; `--stat` in the tens of lines; `make lint` strings check passes |
| V | Reviews | code-reviewer; security-privacy-reviewer (T1, T7); ui-validator (dark, AX3, German) | Findings in `review.md`; blocking ones fixed |

## PRs
1. `onboarding: Not now on Apple Health, the primer's next step, a step indicator` — T1, T2, T3, T4 (+ their strings).
2. `onboarding: the notification step, tracker setup and step results` — T5, T6, T7, stacked on PR 1.

## Decisions
- **D1 (gap 1, the record).** A second install-wide flag next to `healthIntroDone`: `Settings.healthIntroDeclined`
  (`health.introDeclined`). "Not now" sets both. Bootstrap requests, observes and syncs only when `healthIntroDone &&
  !healthIntroDeclined`; the flag is part of `BootstrapKey`, so clearing it reruns bootstrap. The launch-time observer
  gate in `RyftApp.init` excludes a declined install. Cleared by Today's connect card and Profile's Allow access (both
  request first). `Settings.clearPerUserState` clears it (sign-out, account change, deletion).
  Review round 1: every sync also skips its Apple Health part while declined, in one place (`SyncService.run()`), so
  pull-to-refresh, reconnect, background tasks and deliveries can't read HealthKit around the per-call-site checks.
- **D2 (way back).** While declined, Today's `HealthAccessHint` shows its "connect" variant: the button asks iOS
  (that is where the request happens), not the Health app, which doesn't list RYFT before iOS asked. The asked-but-empty
  variant keeps "Open Health".
- **D3 (H0 migration).** #144's ledger must: treat `healthIntroDeclined == true` as "no `core` record, not asked";
  exclude it from `observedGroups`' `healthIntroDone ? core` rule; route Today's connect card through
  `requestCoreAccess`; then drop the flag (its meaning is the ledger's absence of `core` with `healthIntroDone`).
- **D4 (gap 7 gate).** The published §7 (2026-11-28, 2026-12-01) names "which onboarding step you're on", not step
  results or the notification answer. `onboarding_step_result` goes into `namingPolicyVersions` with `[]`: tracked,
  never sent, until a version names it (as `recovery_checkin`). The policy line is proposed in `ANALYTICS.md`.
  The new `onboarding_step` token `notifications` is a value of an event the policy already names.
- **D5 (notification step condition).** Only while `push.enabled` (the brief), iOS status `notDetermined`, not demo.
  #145 also counted `notifications.reminders`; the brief narrows it to `push.enabled`.

## Risks
- The step count can grow after "What do you wear?" (a Garmin pick adds tracker setup). Shown as the honest count from
  then on; tested.
- `Localizable.xcstrings` is edited by other sessions: rebase, never re-save from Xcode.
- Device-only: the real Health sheet after Continue and after Not now → Today's connect; the notification prompt.
