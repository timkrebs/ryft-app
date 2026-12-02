# RFT-142 follow-up: review (PR #176)

One Codex adversarial round (highs only, per the brief) and a code-reviewer pass, both on commit 1.

## Fixed (commit 2)
- **Codex high (privacy):** heart-zone minutes stayed in the local day cache after a withdrawal. `DailyScore` now
  decodes `heart_zone_minutes` and `hr_minutes_awake` but never encodes them, so `CachedDay` never holds them. Only
  `DataExport.Day` writes them, as the value or `null`.
- **Codex high (privacy):** a withdrawal could finish while "Export my data first" was still running. Withdraw consent is
  now disabled while an export runs, and `ProfileViewModel.withdrawConsent` refuses it too
  (`WithdrawalHoldModelTests.noWithdrawalWhileExporting`).
- **Codex medium + code review 2–4 (wrong numbers):** dropping a component broke "add up to the total" and the
  confidence words. Now an out-of-range `value` or `expected` becomes nil and the row keeps its years. A row goes only
  when its years are impossible. A week is checked only on what it shows (age, calendar age, delta, range, valid weeks).

## Open (reported, not fixed)
- Codex medium: a `200` without `history` decodes as `[]` and is exported as `included`. Telling "absent" from "empty"
  needs a decoder change.
- Codex medium: the consent point doesn't name `hr_minutes_awake`, the double weighting from 60 % of the heart-rate
  reserve, or that heart-zone minutes are kept whether or not RYFT Age is available.
- Code review 1: while `age.enabled` is off on the server, every export shows the RYFT Age notice (a `404`). Kept,
  because the brief lists a `404` as a case to name. Platform D337 put the flag at 100 %.
- Code review nits: one note for all reasons ("try again later" doesn't help for `not_served` and `refused`); no
  `#Preview` for `DataExportShareSheet`; no test for cancellation during the age fetch.
