# RFT-144 · B3: RYFT Plus in the app (plan)

Brief: the owner's build brief, package B3 (2026-12-03), with the 30 Nov StoreKit brief and plan sections 15 and 13.7.
Contract: platform `docs/API.md` → RYFT Plus (D362–D365, PR #317 merged) and B2's additions (PR #323, open):
`409 plus_purchase_not_found` and the full-erasure rule. Design: `design.md` (ios-architect), ADR 0027.

**Done when:** buy, renew, expire, refund, restore, interrupted purchase and offline pass in `StoreKitTest`; the app
unlocks only from `GET /v1/me` → `plus.active`. Everything behind `plus.enabled` (compiled default off). Invariant 5:
nothing outside the Plus introduction and the Profile slot asks for Plus.

Owner decisions: no lifetime product in v1; Family Sharing off; account deletion erases everything Plus holds.

## Tickets (one PR each, stacked: 2 on 1, 3 on 2)

| # | Branch | What | Owner | Depends on |
|---|---|---|---|---|
| 1 | `feat/plus-store` | `Ryft/Plus/`: wire models + fixtures, `PlusStore`, StoreKit seam + live client, the listener, delivery with retry, restore, the cached `plus`, the one feature check, `plus.enabled`, analytics tokens, StoreKit config + `SKTestSession` tests | Codex draft → ios-lead review; test-engineer | contract (done) |
| 2 | `feat/plus-intro` | The Plus introduction sheet (`coach/plus-intro`): example labelled "Example · not your numbers", what Plus adds, products from StoreKit, Restore, terms + privacy links, Not now at equal weight; states loading / unavailable / pending / cancelled / failed / activating / active; the quiet teaser row component for the brief card's note slot | ui-designer → ios-developer; localization-editor | 1 |
| 3 | `feat/plus-profile` | Profile slot (`ProfileRowFacts.showsPlus` from `offersPurchase`/state): plan, renewal or end date, Manage subscription (Apple's sheet), Restore; Account: one line next to Delete account that deletion doesn't cancel the subscription, with Manage | ios-developer; localization-editor | 1 (2 for shared strings) |

## Acceptance criteria (testable)

Ticket 1
- Fixture tests decode every Plus block of API.md (`Plus` ×5, `PlusConfig` ×2, `PlusToken`, the four `plus_*` error
  bodies), `User` and `RemoteConfig` with and without `plus`; an unknown `code` keeps `rawCode`.
- `PlusAccess.resolve`: flag off or key missing → notOffered; map false → usable; map true → usable only for a fresh
  active `plus`; stale (past `expires_at`) → needsPlus.
- `PlusDelivery.classify`: 200 and the three 409s finish; 400/404/422/other 409/429/5xx/offline keep unfinished.
- A StoreKit success shows `activating`, never `active`, until the platform's `200`.
- Each transaction is POSTed at most once per launch (retries within one delivery through `RetryPolicy`).
- Account switch: the old account's `plus` never shows for the new one; the token is refetched.
- `SKTestSession` suite (real StoreKit, `RyftTests/Plus/RyftPlus.storekit`): buy, renew, expire, refund, restore on a
  fresh install, interrupted purchase, offline, `409 plus_other_account`, account switch.

Ticket 2
- Opened only from the note's place; never after onboarding, never a wall, no blur. Name, price, period from StoreKit;
  no price, period or currency in strings. Not now has the weight of the purchase button. Every state has a preview
  (dark, AX3, German). Apple's subscription guideline (3.1.2) checklist in the PR.

Ticket 3
- Slot hidden while `plus.enabled` is off. Renewal vs end date from `will_renew`; grace says payment needs attention;
  sandbox marked as a test purchase. The Account line shows with `plus.enabled` on.

## Risks
- `SKTestSession` on CI simulators (process-global, slow `updates`): one serialized suite, bounded polling.
- Xcode-signed transactions fail server verification (`422`) by design: the "could not activate" path.
- The brief card (#183/#184) is not on `main`: ticket 2 ships the teaser component; hooking it into `BriefCard`'s
  `note` slot is a two-line follow-up once #184 merges. In Today's view, with `@State private var showsPlus = false`:
  `note: screens.plusIntroduction.showsNoteTeaser && <brief is today's and complete> ? PlusTeaserRow { showsPlus = true } : nil`
  and `.plusIntroduction(isPresented: $showsPlus)` on the screen. Both are dark while `plus.enabled` is off
  (`showsNoteTeaser` and the presenter check `offersPurchase`); "seen" is per account and set on Not now, Close,
  swipe or Done.
- The scheme's StoreKit configuration (for manual simulator runs) needs Xcode: Needs you.
- No introductory offer (free trial) in v1: `PlusProduct` carries none; surface it before one is configured in App Store
  Connect (3.1.2).
- Confirm ryftlab.de/terms is or links to the EULA.
