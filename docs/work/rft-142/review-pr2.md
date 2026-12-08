# RFT-142 PR 2: review

## code-reviewer: no blockers

| Finding | Kind | Outcome |
| --- | --- | --- |
| A timeout, `cannotConnectToHost` or a DNS failure cleared the card. Only four `URLError` codes counted as offline. | should-fix | Fixed: every `FailureKind.transient` keeps the answer, marked stale. Tests cover `timedOut` and `cannotConnectToHost`. |
| Pull to refresh could send `GET /v1/age` twice and hold the spinner for up to 20 s | should-fix | Fixed: `refresh()` nudges the one task (`ageReload += 1`) instead of awaiting a load |
| No test for an account or Demo switch mid-request, a late answer after `forget()`, or `Retry-After` | should-fix | Fixed: `RyftAgeViewModelTests`, 10 tests |
| Several fixture tests only check that the contract agrees with itself | should-fix | Kept. They pin the fixtures the previews and mocks are built from. |
| The flag turned off and on again while Insights is off-screen shows the old answer until the next read | nit | Open. `presentation` hides it while the flag is off. |
| The method sheet named the age cutoff | nit | Fixed, with the privacy nit below |
| A Profile return made two requests | nit | Fixed: the birth year is out of the task key; `onDismiss` reloads once |
| The request bypasses `RequestBudget` | nit | Open, low: one read per refresh, a single attempt. |
| The `exchange` hunks are identical to #170's | ok | |

## security-privacy-reviewer: no blockers

| Finding | Kind | Outcome |
| --- | --- | --- |
| `history` is missing from the data export, and no export is offered before a withdrawal | should-fix | Moved to STATUS as a gate for January. No weekly rows can exist before then, because every account gets `403`. |
| After January, an outdated consent stays hidden | should-fix | Moved to STATUS as a gate for January |
| No `POST /v1/recompute` after a grant | should-fix | `docs/API_REQUESTS.md`, and STATUS |
| The birth-year caption named the cutoff, "the year you turn 19" | nit | Fixed: "It is for adults." |
| The diagnostics list shows `403 consent_required` for `/v1/age` | nit | Accepted: path and code only |
| The sheet cites heart and mortality studies | nit | Open question for the user: the sources are the contract's, and the copy says "not a medical statement". |
