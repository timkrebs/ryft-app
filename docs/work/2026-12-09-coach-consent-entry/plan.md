# Nutrition → Coaching: the consent can't be given (bug on main)

Branch `coach/consent-entry`, from `origin/main` ec6c1047. One ticket, one PR. Owner: Codex (implementation), ios-lead
(review, gate, commit).

## Cause

Two layers decide whether the no-plan Nutrition coach row can lead to the consent screen. Both read local state, and
neither reads the server's own word, the brief's `setup.missing: consent`:

1. **The row** (`CoachBrief.setupEntry(consentCanHelp:)`) offers `.consent` only when
   `ConsentState.policyConsentCanHelp()` holds. That is false when:
   - the stored policy answer is stale;
   - the stored `GET /v1/me` (`me.consent`) already shows the version in force;
   - any unsettled agreement to that version exists, however old.

   When it is false, the row opens the Why sheet.
2. **The tap** (`NutritionTab` → `onboarding.show(.consent)`) only removes a deferral. The consent sheet shows only
   when `OnboardingCoordinator.missing` already contains `.consent`. That is computed from the cached user's consent,
   the unsettled agreement and refusals. It is not computed from `confirmedConsent` or the brief. When it doesn't
   contain `.consent`, the tap does nothing.

The cached user (`state.user.consent`, written by `PATCH /v1/me` too) and `confirmedConsent` (`GET /v1/me` only) can
also disagree with each other. The Developer line shows both.

## Fix

- **Row.** Without a plan and with `setup.missing` containing `consent`, the Nutrition row opens `.consent`. Signed
  in only: not in Demo and not while withdrawing.
- **Tap** (`CoachConsentEntry`, one flight at a time). If `policyConsentCanHelp()` holds, it offers at once.
  Otherwise it:
  - re-reads `GET /v1/me` once, stored through `Repository`, so `heard` settles a stale agreement;
  - re-reads `/v1/config` too, when the policy answer isn't fresh;
  - offers the consent screen if the brief still says consent is missing, or the policy rule now holds.

  A failed re-read still offers, unless a young unsettled agreement blocks (see below). A blocked tap opens the Why
  sheet.
- **Offer** (`OnboardingCoordinator.offerConsent()`). It sets an in-memory flag that inserts `.consent` into the
  instance `missing`, the same way `needsBodyDetailsConsent` does, and removes the deferral. The flag is never in the
  static `missing(_:)` or `gate(_:)`, so it closes nothing and opens nothing for uploads. It is cleared by an
  `agree()` that succeeded, by an account switch and by a sign-out.
- **Stale unsettled agreement.** An unsettled agreement blocks `policyConsentCanHelp` only while it is younger than
  `ConsentState.unsettledAgreementWindow` (60 s, the recheck and retry interval).
- **After agreeing.** A newly settled agreement invalidates the coach brief and moves its owner. A read already out is
  dropped, and the load key reads again, so the row shows setup.
- **Diagnosis.** Debug only: one read-only line in Profile → Developer. It shows the policy in force (and whether it
  is fresh), the cached `/v1/me` consent version, the confirmed `/v1/me` consent version, `unsettledAgreement` (with
  its age) and whether a `consent_required` gate is recorded. It shows versions only, no IDs, dates or health data.

## Acceptance criteria (tests)

1. Server missing, local granted: the stored `/v1/me` shows the policy in force and the brief says consent is
   missing. A tap re-reads `/v1/me` exactly once, and `onboarding.sheetStep == .consent`.
2. The re-read resolves it: the stored user said granted and the re-read shows none. The offer follows, and
   `policyConsentCanHelp` now holds.
3. Server not missing, local missing: the brief lacks `consent` and lists the goal. The row opens setup, not
   consent.
4. Stale unsettled agreement: an agreement older than the window, with a failed re-read, offers. A young one with a
   failed re-read doesn't (Why).
5. Failed POST: the offer is made and Agree fails (500 or offline). `errorMessage` is set and the step is still
   `.consent`. Agree again succeeds: it settles, `missing` lacks `.consent`, and the brief reloads to `setup`.
6. Account switch: the offer flag doesn't survive `switchAccount` or a sign-out.
7. The upload gate is unchanged by the offer.
8. The Developer line contains no account ID.

## Risks

- A server that keeps saying `consent` after a `204` for the version in force would loop. The Developer line exposes
  it, and the owner's device check decides.
- `policyConsentCanHelp` also feeds `statusConsentCanHelp`. That stays false today, because `statusVersions` is empty.
