# RFT-142 PR 1 — review

Commit reviewed: a0eea0d (Codex draft, lead fixes on top). Reviewers read only.

## security-privacy-reviewer
| # | Finding | Severity | Outcome |
| --- | --- | --- | --- |
| 1 | The weight prefill read Health whatever the account's own weigh-in switch (`sharesBodyMass`), and Continue then sent it | blocking | fixed: `latestBodyMassKg()` returns nil unless the account shares weigh-ins |
| 2 | Sex/weight went to the platform while the phone already knew the consent was out of date | should-fix | fixed: held for the consent step without sending; the 403 stays the backstop |
| 3 | App Privacy answers don't name sex | should-fix | fixed: Health covers the sex and weight a user enters (`docs/APP_STORE.md`); no manifest change (Health is declared, linked, App Functionality) |
| 4 | Today card's answered flag could be written for the next account mid-switch | nit | open (a flag only, no values) |
| 5 | Other gates on this one request (invite, warn mode) go unreported | nit | open (the next request reports them) |

## code-reviewer
| # | Finding | Severity | Outcome |
| --- | --- | --- | --- |
| 1 | Prefill skips the per-account opt-in | should-fix | fixed (privacy 1) |
| 2 | A replay that fails for a non-consent reason loses the values | should-fix | fixed: kept in memory |
| 3 | "Consent is current" judged on a stale policy answer; keeping in memory dismissed the Today card | should-fix | fixed: needs a fresh policy answer, else held for consent; memory-only values no longer end the card |
| 4 | Continue/Save drop an invalid weight silently | should-fix | fixed: disabled while the field holds an invalid weight |
| 5 | `weight_source` / `sex` decode strictly | should-fix | kept: both are closed enums in API.md (D304) |
| 6–8 | A test assertion that proves nothing; untested branches; consent step with an unknown policy | nit | open: listed in the PR |

## Lead
- `Repository.store(user:asOf:)` overwrote `servesBodyFields` from the cache: now an answer with the key also counts.
- The weight field's placeholder said "Weight" under the title "Weight": now "Optional".
- Screens captured on a private simulator (iPhone 17 Pro, iOS 27.2): About you (default, AX3), the Today card, Profile's
  Body and baselines, the weight page. Compared with the brand board: Nocturne surfaces, type and spacing as the
  neighbouring rows and steps; no new colour.
