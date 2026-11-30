# RFT-142 · RYFT Age in the app — plan

Brief: head-architect, 2026-11-30 (replaces `2026-11-18-ryft-age-app.md`). Two PRs, in order, not stacked.

## PR 1 · `onboarding: sex and weight in About you` (feat/about-you-sex-weight)
Contract: platform #264 (D304), served by #266 (D306), clearing without consent #266/D316 (API.md changelog
2026-11-27 and 2026-11-28). Not in the onboarding work in progress (#144, #145 have neither field), so it is built here.

Acceptance criteria
1. `User` decodes `goal` (open), `sex` (closed), `weight_kg`, `weight_source`, `weight_measured_at`, all optional, and
   remembers whether the key `goal` was present (`servesBodyFields`), across the app's cache too. Fixture test from
   the API.md example.
2. `UserPatch` sends `goal`/`sex`/`weight_kg` only when `servesBodyFields`; `nil` omits, `.some(nil)` sends `null`.
3. About you: sex (Female, Male, Prefer not to say) with its one line of why, and weight in kg, prefilled from Apple
   Health when readable (never a permission prompt), editable, both optional; Skip never blocked; birth year saved as
   before in its own `PATCH`, sex/weight in a second one whose failure never holds the flow.
4. Profile → You → Body and baselines: Sex and Weight rows, each with Remove (no consent needed, D316).
5. Existing accounts: one dismissible card on Today, once per account, never a gate.
6. `403 consent_required` on the write: consent not current → the consent screen, then the held change is sent once
   more; consent current (the version doesn't name them) → no consent screen, no re-send, values kept on the device.
   The write never closes the app-wide upload gate.
7. Strings in English and German; Dynamic Type to AX3; rows read as one sentence.

Owner: Codex draft (`.codex-prompt.md`), ios-lead review and fixes. Verify: code-reviewer, security-privacy-reviewer
(personal data, consent, HealthKit read), ui-validator.

Decisions
- **The write never reports its gate globally.** `APIClient` reports every `403` gate to `APIStatus`, which closes sync
  and raises the consent sheet. If the current policy didn't name sex and weight, a weight entry would pause sync for
  everyone. The caller decides instead (criterion 6). Since privacy 2026-11-28 names them (platform D315), the
  second branch should be rare.
- **Prefill without asking.** Body mass is only requested for the Nutrition pilot today; asking for Health access in
  About you would be a second permission prompt in the flow. The read returns nothing when not shared.
- **The card lives on Today**, below the tiles: where every account lands; Insights has the age itself later.

Risks
- #145 (`feat/first-run`, draft) rewrites onboarding: About you will conflict; whoever lands second rebases.
- #144 (`feat/health-groups`, draft) reads `biologicalSex` from Health; this brief forbids reading sex from Health.

## PR 2 · `insights: RYFT Age` (behind `age.enabled`)
**Blocked:** the `GET /v1/age` contract is not on the platform yet (no PR open or merged on 2026-11-30). Per the brief,
nothing starts before it is merged: then api-contract-keeper mirrors it, ui-designer writes `ui.md` here, and the
screen is built from it.
