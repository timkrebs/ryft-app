# Public beta candidate · 19 January 2027

The date is a target. This change does not enable public access. Use [the device checks](Geraetecheck.csv) on the same signed candidate intended for distribution. Record build number, commit, OS, device, language, result and a redacted issue link per case. Never include a tester identifier, health record, token or invite code.

The [30 December simulator results](2026-12-30-simulator.md) cover five fixes on main after the [29 December internal build](../2026-12-29-testflight-gps-acceptance/Abnahme.csv). Keep the signed build's results separate.

## Scope updated on 31 December 2026

The public beta targets **free RYFT features without companions**. The owner deferred companions, XP, levels and the collection until the level system and AI coaching are ready together. [App #389](https://github.com/timkrebs/ryft-app/pull/389) covers the beta paths. Keep the existing artwork and isolated Debug rehearsals available for later work. Test them with an account without a Plus subscription. A feature shared by both tiers stays in scope. This replaces the earlier core-only shortlist for this candidate. The [device checklist](Geraetecheck.csv) covers the main paths. If a free feature is missing, unverified, blocked by a flag or only available in a preview, record the gap and its owner before deciding on release.

| Area | Free paths to verify | Outside this beta |
| --- | --- | --- |
| Access and profile | New and existing accounts, onboarding without a companion, direct login, consent, settings, privacy, notifications, data export and deletion with a disposable test account | Paid upgrades |
| Today and Health | Daily brief, goals, history, scores and details, sleep planning, check-in, breath break, weekly charts, initial import and personal review | Personal AI coach notes, conversations, proposals and AI weekly analysis |
| Training | Logs, manual activities, recording, history, CSV, local matching and correction, alternatives, custom exercises, manual weekly planning, saving and starting a plan | Personalized AI generation, contextual AI corrections and adaptive replanning |
| Nutrition | Manual diary, catalog, barcode, edits, water and recorded totals | AI photo recognition and personalized AI meal planning |
| Weekly focus | Manual choice, check-offs, pause, reflection and next week where the live contract is available | Companions, XP, levels and collection |
| RYFT Knowledge | Illustrated cards, all topics, worked examples and return to the original screen. Record the candidate revision that contains [app #390](https://github.com/timkrebs/ryft-app/pull/390) before testing. | Personalized coaching |
| Sync and offline | Apple Health, authorized provider connections, retries, account isolation and the documented offline behavior | No Plus requirement for these paths |

### Access and availability

- The platform contract for `GET /v1/config` and [PlusAccess](../../../Ryft/Plus/PlusAccess.swift) govern protected operations. For mapped features, `true` requires Plus, `false` is free, and an absent key means unavailable. Respect the feature flag and consent in every case. The current contract lists `coach.note`, `coach.weekly_review`, `coach.proposals`, `coach.ask` and `nutrition.photo`. Check the actual candidate response. Never infer access from this table or from a missing key.
- Preserve the free return path, including drafts, when an offer is closed. Keep uncontracted offers closed. The ordinary brief, manual focus reflection, history and barcode flow remain independent of paid AI. The beta requires no purchase.
- See [open contracts](../../API_REQUESTS.md) and [weekly focus acceptance](../2026-12-27-weekly-focus/Abnahme.csv). Verify real account persistence, feature availability, provider permission and device capabilities separately. Keep the Garmin pilot limit of one until separately authorized. A pilot result cannot demonstrate public access. GPS background capture, route retention, measurements from new imports and account rewards need their own evidence.

## Release decision

1. Confirm the tested main revision includes the intended profile and onboarding. Verify archive prerequisites (including the legacy fonts), the signed build, review access, invite capacity, support contact and privacy pages. Check both fresh install and upgrade. Test the actual flag response and cached launch. A development override does not establish access.
2. Require every applicable P0 check to pass on that build. Cover sign-in, consent and withdrawal, existing accounts, Apple Health and use without a watch, Today and details, basic strength logging, sync and profile. Run on the minimum supported iOS and a current device. Compare the same local day, source, unit and scoring revision. Compare sleep quality in points separately from sleep need coverage in percent.
3. Review all free paths, including nutrition, scanner, notifications, direct providers and the illustrated guides. Check that the signed build has no companion selection, character prompts or levels. Keep blocked paths disabled and visible in the release report with the dependency and the decision still needed. Test a fallback separately. A working fallback does not close the original gap. Keep preview content isolated. Worked examples in the guides must be clearly labelled and must leave the personal diary, scores and plan unchanged.
4. If a P0 fails, stop new invitations, preserve the last verified build, and report a redacted reproduction. Escalate any proposed change to the free scope to the owner. Recheck a fresh launch, offline relaunch, pending writes and account separation before resuming invitations.

## Offline limits

Use a previously authenticated account. A fresh login, new scores, access checks and server confirmations require connectivity. A saved diary is a read-only snapshot of up to seven fully loaded days. It can be empty after a write, revocation or account change. Its totals describe logged entries only. Missing data must stay unknown. Check reconnection with a delayed response and confirm that a pending entry is accepted once.

Test a refused entry separately from a lost response. In a controlled test environment, restore access and reconnect after a refusal. A refused meal or water draft must still require an explicit choice. For a storage failure, run the synthetic persistence tests and separately record what was verified on the signed device. Never fill a tester’s device to force an error.
