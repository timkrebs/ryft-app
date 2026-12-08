# Coach A4, steps 1–2: the brief's components and the brief card on Today (RFT-171)

Lead: ios-lead. Source: the owner's build brief (A4 row, invariants 4.1), the coach plan §13 (inlined in the
architect's brief of 2026-12-03), the contract `GET /v1/coach/brief` (platform PR #316, API.md 2026-12-03, D358–D361).
Mockups: claude.ai canvas "RYFT · Coach" (42 artboards). **Not reachable from this headless session**; every
artboard is listed for the owner's comparison in each PR.

Steps 3–5 (status sheet, coach rows, guardrail state, "Set up your coach", the two notifications) are out of scope.

## Decisions

- **Two PRs, stacked.** PR 1 `feat/coach-components` from `origin/main`; PR 2 `feat/coach-brief-card` on top of PR 1
  (base: PR 1's branch until it merges).
- **Wire models go in PR 1**, so the components' previews are built from the contract's fixtures 1 (Mara) and 2
  (Jonas) and not from invented display values.
- **Brief → display is one pure mapper** (`CoachBriefPresentation`, `Features/Coach/`), in PR 1 with unit tests: the
  stance word, the one line under it (from the first reasons), each row's spoken sentence, the confidence marks. The
  components in `Design/` take only display values; they never see the wire model.
- **The existing `ConfidenceLine`** (counts + level word) stays for its current callers; the coach's per-pillar
  line is a separate component (designer decides the name, e.g. `PillarConfidenceLine`), reusing `ConfidenceMark`.
- **No percentage, no colour for the coach, no new glow tile, no second dot numeral.** `signal` only on the needle.
- **Plus components (NoteBlock, NumberChip, ProposalCard)** are built as components with previews (13.4 lists them)
  but nothing shows them: the contract has no note yet, and phase 2 is behind `coach.enabled`.
- **Strain so far** (the Train needle) comes from Today's score read, not the brief (13.6).
- **`today.recommendation`** is added to `FeatureFlag` in PR 2 (compiled default off). A `404` without a code hides
  the card and drops nothing local (API.md).

## Tickets

| # | Ticket | Owner | Depends on | PR |
|---|---|---|---|---|
| T1 | Wire models `CoachBrief` … `CoachDecision` in `Networking/`, 9+ fixtures copied verbatim from API.md, one decode test per example, open enums, doubles for fractions | api-contract-keeper | — | 1 |
| T2 | Component spec for 13.4: per component, its states, layout from existing primitives, AX3 behaviour, VO sentence, copy keys (en + de proposal) | ui-designer | — | 1 |
| T3 | `CoachBriefPresentation` mapper + Mara/Jonas (+ the other fixtures' people) in `Preview/MockCoach.swift` from the fixtures; the 13.4 components in `Design/` with a `#Preview` per state | ios-developer | T1, T2 | 1 |
| T4 | Mapper unit tests from the acceptance criteria (stance word, line, sentences, confidence, unknown codes) | test-engineer | T1, T3 interfaces | 1 |
| T5 | English + German for every new key, targeted catalog edits | localization-editor | T3 | 1 |
| T6 | Today: the card under the three tiles behind `today.recommendation`, the brief read (`APIClient`/`PlatformAPI` + demo), the Why sheet; VO order 13.8; UI test in demo mode | ios-developer (+ sync-engineer for the read if it touches `Networking/` seams) | PR 1 | 2 |
| T7 | Strings for PR 2 | localization-editor | T6 | 2 |

## Acceptance criteria

PR 1
1. Each fixture in API.md's Coach section decodes; an unknown stance/code decodes and shows like `hold` / is skipped.
2. Every component of 13.4 has a `#Preview` per listed state, using Mara and Jonas where the state is theirs.
3. Dynamic Type AX3: label above value, macros and confidence marks one per line, nothing truncated (AX3 preview
   for BriefCard and each row).
4. Each row exposes one accessibility element with one sentence, e.g. "Train. Strain target 6.7 to 10.7 of 21. 2.4
   so far, below the range."
5. No string says risk, injury, diagnose, detect, illness, treatment, burn; no streak; no Plus ask in the free card.
6. `make lint` passes: English and German complete.
7. No screen changes.

PR 2
1. Flag off or `404`: Today is unchanged. Flag on: the card sits under the three score tiles, above My Day.
2. States on Today: build, ease, calibrating (hold), no food logged, not set up, stale (dated "From yesterday · Sun
   17 Jan", not greyed).
3. The card (stance + line) is a button that opens the Why sheet: Training, Recovery, Fuel sections with reason rows
   (value, usual, small ruler), "Yesterday", grabber + Close. No "What would change this" text beyond the contract's
   `levers`.
4. VoiceOver order: stance+reason, Train, Fuel, Recover, confidence, status (status control: steps 3–5; until then
   five elements).
5. No request when the flag is off; demo mode serves the fixtures.

## Risks

- The catalog is shared with every open PR: targeted edits only (memory: strings-catalog-edits).
- `Models.swift` is 3.9k lines and shared: the coach types go in their own file `Networking/Models+Coach.swift`.
- Two writers never in the same worktree at once.
- The canvas can't be compared here: the owner compares.
