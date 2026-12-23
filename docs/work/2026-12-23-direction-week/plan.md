# Direction week: plan

Brief: the complete new onboarding in the live Direction app (head architect, 2026-12-23). Worktree `build/wt-week`,
branch `feat/direction-week`, base cd5e391b plus Tim's approved, uncommitted outdoor E work. Nothing is committed,
pushed or installed in this run; the work stays uncommitted for Tim.

Inputs: `design.md` (architect note, this folder) and the Figma read `build/scratch/week/figma/spec.md` (scratch,
git-ignored; chapter S appended as `spec-s.md`). Where they disagree with the brief, the brief wins.

## Lead decisions on top of the note and the spec

1. **Stages are one view, not four pushes.** `DirectionPreviewView(choice:actions:)` owns the stage transitions
   (crossfade and build-up); the sign-in stack only has `.preview` and `.account`. The stage lives in
   `DirectionPreviewChoice.stage`, so it survives the account round trip like the answers do.
2. **Timing follows the brief (Tim's recording), not the handover strip:** selection and button together 105 ms, title
   crossfade 90 ms, options rise 9 pt and fade top to bottom within 460 ms, chart after 190 ms over 420 to 780 ms,
   explanation 240 ms later, week highlights 320 ms, first step 230 ms. New tokens live in a new file
   (`DirectionMotion+Week.swift`), so `DirectionMotion.swift` stays untouched (the motion branch edits it).
3. **Type:** nearest existing `DirectionTextStyle` with Figma's line height when the size differs by 1 pt or less; a named
   metric in `DirectionWeekMetrics` only for the larger display numbers. The app sets the System face, so Figma's
   manual line breaks are never copied.
4. **Buttons:** 56 pt (`DirectionHeight.primaryButton`); the 57 pt on four frames is a drawing slip. Disabled primary on
   the week pages is the grey Figma draws (Hairline fill, Muted label).
5. **Indicator:** new `DirectionStageIndicator` (4 segments before sign-in, 5 in the setup chapter). Account and consent
   show none, as drawn.
6. **Device rows follow the brief:** Apple Watch, Garmin, Suunto, Apple Health, Other device, No watch. Oura and Polar
   leave the chooser (covered by "Other device, via Apple Health").
7. **Skip before sign-in** becomes a local "decide later" for an eligible new setup (no server write), so the goal is not
   asked a second time. Ambiguous accounts see the normal goal page. Flagged for Tim.
8. **Consent and crash reports: no code change** (design.md §C); tests pin it.
9. **Strings:** every new string goes into the `Direction` table through `scripts/direction-strings-extra.json`
   (EN source and DE), then `make direction-strings`. German copy is Figma's; English is ours and flagged for approval.

## Tickets

| # | Ticket | Owner | Depends on |
|---|---|---|---|
| T1 | Preview views, shared stage chrome, week motion tokens | ios-developer | types in `DirectionPreview.swift` (lead) |
| T2 | Live sign-in wiring, pending choice, goal handoff, goal page proposal | ios-developer | types (lead) |
| T3 | About you split: birth year, sex, weight | ios-developer | T1 chrome, spec-s |
| T4 | Device chooser and no-watch page | ios-developer | T1 chrome, T2 `saveDirectionWearAppleHealth`, spec-s |
| T5 | Consent and crash reports | none (no change) | |
| T6 | Motion language on shared controls across the live app | ios-developer | T1 tokens |
| T7 | Tests: routes, 15 combinations, rewinds, skip/returning, boundaries, device fallback, profile completion, reduced form, UI tests | test-engineer | T1 to T4 |
| T8 | Copy pass EN/DE, generators, lint | localization-editor | T1 to T4, T6 |
| V | code-reviewer, security-privacy-reviewer, ui-validator | reviewers | all |

### Acceptance criteria

**T1**
- Four stages with Back and a 4-segment indicator; one question at a time; bottom actions fixed.
- Five goal cards (icon, label, subtitle, radio), nothing selected until a tap; outline and Volt "Continue" appear in one
  105 ms step and stay until Continue. "Choose later" calls `actions.skipGoal`.
- One example per goal with an original illustration and the "Example with fictional data" label: active time 2 h 35 min
  with 7 orange bars; bench press 3 sets of 8 with the chest highlighted on the existing muscle art; strain 12.4 of 21
  with target 10 to 14; violet sleep stages; an example journal. Nothing is presented as measured or calculated.
- Rhythm question with three cards and round weekday chips (Tu/Fr, Mo/We/Sa, daily). Result page: dark card with Volt
  circles on the chosen days and a white first-step card per goal. Back and "change" keep both answers.
- Fits 393 x 852 without scrolling; smaller screens and large Dynamic Type scroll under the fixed actions; VoiceOver
  labels and traits; Reduce Motion, VoiceOver and Low Power show the final state at once.
- A `#Preview` for every stage and example.

**T2**
- "Get started" opens the preview; "I have an account" clears any pending choice and opens the account page. Forced
  sign-in, error and returning paths behave as before.
- Before sign-in nothing is stored outside memory and nothing is sent.
- The pending choice follows design.md §A's table row by row.
- An eligible new setup gets exactly one PATCH after consent and never sees the goal page; an existing goal or a deferral
  gets zero PATCHes; an ambiguous account sees the goal page with the proposal preselected and writes only on the tap;
  a failed or offline write falls back to that page with the error.
- Account and consent pages show no progress indicator.

**T3**
- Birth year, sex and weight are separate pages inside the one `.aboutYou` step; Back keeps answers; one
  `saveAboutYou` at the end; nothing preselected and no prefill saved unless edited; sex and weight stay behind the
  body-details consent; skip paths clear; errors shown; re-edit from the device page opens the last page.

**T4**
- Six distinct rows with an honest path line each; a direct page only when the provider's flag is on for the account;
  otherwise Apple Health, with no "Coming soon" and no disabled button. "Apple Health" claims no device.
- No watch opens its own page: what works (only features that are on), what is limited, "add a device later".
- Every outcome goes through `finishDirectionWear`, so the crash-reports step, the Health primer, notifications and
  E's location page stay as they are.

**T6**
- Shared controls and state changes use the week tokens (selection 105 ms, title crossfade, staggered rise where a list
  first appears); no root animation, no repeated scroll reveals, nothing on timers, sync, approved custom motion or
  system navigation; reduced form everywhere. A coverage table is delivered.

## Build rules for every agent

- Only in `build/wt-week`. Never touch another worktree, never commit, push, stash, reset or delete.
- One `xcodebuild` at a time on the whole machine: check `ps -axo etime,command` first.
- Simulator `RYFT Week` (7B171A3F-6582-40BE-9419-2DF65CC725E6), DerivedData `build/DerivedData`, mock data only.

## Risks

- One worktree, several writers: files are assigned per ticket; the string sources and the hosted test file are shared
  by region.
- `.fitter`, `.event` and `.sleep` cannot be stored on a server without `goal_detail`: those accounts see the normal
  goal page (a second question there).
- Suunto has no direct connection in the contract: it goes through Apple Health.
