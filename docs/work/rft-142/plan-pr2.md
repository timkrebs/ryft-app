# RFT-142 PR 2: `insights: RYFT Age` (behind `age.enabled`)

PR 1 (`onboarding: sex and weight in About you`, #170) is separate and not stacked. This branch starts from `main`.
The contract is platform #290 and #293, merged 2026-11-30: API.md → `GET /v1/age`, D333–D336, `docs/RYFT_AGE.md`.

## Tickets

| # | Ticket | Owner | Depends on |
| --- | --- | --- | --- |
| 1 | Models, `RyftDataSource.age()`, the flag `age.enabled`, mocks, a fixture and decode test for every JSON example | api-contract-keeper | — |
| 2 | `docs/work/rft-142/ui.md`: the screen, the Insights card, `ConfidenceLine`, copy (English and German) | ui-designer | — |
| 3 | The screen, the card and the view model, from ui.md (Codex drafts, ios-lead reviews) | Codex → ios-lead | 1, 2 |
| 4 | Strings in English and German | localization-editor (review) | 3 |
| 5 | Review: code, UI, privacy | code-reviewer, ui-validator, security-privacy-reviewer | 3 |

## Acceptance

**What shows when**
- With the flag off, any of these shows nothing anywhere: `404`, `403`, `unavailable`, an unknown `status`, or no answer yet. A test pins `unavailable`.
- `ok` and `preliminary` show the age, the calendar age, the range and the confidence word next to the age. `preliminary` also shows its label and how many weeks until the age is full.
- `locked` shows progress for `not_enough_data`, and a way to add the birth year for `birth_year_missing`. It never shows an age.

**What the screen shows**
- One row per input, in the contract's order. An unknown `input` is skipped.
  - `missing`: no number, plus what is needed.
  - `limited`: the years, plus the line that heart-rate data was thin.
  - `estimated`: the source of the estimate.
- The years are shown exactly as given. Their sum equals `delta`, by the contract's design.
- Options: up to 3, each with the age it projects. None when `floor_applied`.
- The trend sentence only when `trend` is not null.
- History: the 12 newest weeks.
- The "How this is calculated" sheet, with the model version.

**Accessibility**
- The age and each row read as one sentence.
- State is never shown by colour alone.
- AX3 works and Reduce Motion is respected.

**Rules**
- No colour beyond Nocturne's three metric colours, and no second dot numeral on Insights.
- No banned words; there is a check for them.
- No AI-written text.

**Previews**
- full; preliminary; check-in only; no sex or weight; limited heart rate; each locked state; AX3; the card.

## Decisions

- **The `403` on `GET /v1/age` doesn't report its gate** (`reportsGates: false`, the same parameter as PR 1, identical
  code so the two merge cleanly). Until the January privacy version every account with the flag gets
  `403 consent_required`. A reported gate would close the sync upload app-wide for every tester the flag is on for.
  The app reads the `403` as "hide RYFT Age": a consent that is merely outdated is already handled by the
  consent step that sync's own gate brings up. API.md says: if the consent is current, show nothing and don't
  ask again.
- **Not in this PR, open:**
  - `POST /v1/recompute` for 180 days after a grant to a version that names RYFT Age. The app can't tell which
    version names it, and no version does until January. This is a request to the platform.
  - `history` in the app's data export.
