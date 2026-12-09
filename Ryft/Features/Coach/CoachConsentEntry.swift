import Foundation

/// Reconciles the coach's missing consent with the account before presenting the consent step.
@MainActor
final class CoachConsentEntry {
    private let state: AppState
    private let onboarding: OnboardingCoordinator
    private let brief: CoachBriefModel
    private var resolving: Int?

    init(state: AppState, onboarding: OnboardingCoordinator, brief: CoachBriefModel) {
        self.state = state
        self.onboarding = onboarding
        self.brief = brief
    }

    func open(onWhy: () -> Void) async {
        let generation = onboarding.consentOfferGeneration
        guard resolving != generation, brief.canReviewConsent, !onboarding.withdrawalHolds else { return }
        let env = state.env
        let consent = env.consent
        guard consent.withdrawnAt == nil else { return }
        if consent.policyConsentCanHelp(), onboarding.missing.contains(.consent) {
            onboarding.offerConsent()
            return
        }

        // The server's word that made the row offer consent. The re-read below may drop the brief: it is bound to the
        // grant exactly (`CoachBriefModel.grantStands`), and a fresh `/v1/me` carries `granted_at`'s fraction of a second
        // that the store's copy lost. A dropped brief isn't the server taking it back, so its word stands until a read
        // under the new grant says otherwise (the owner's device test of 4d348d2b).
        let askedMissing = brief.brief?.setup.missing.contains(.consent) == true
        resolving = generation
        defer { if resolving == generation { resolving = nil } }
        let binding = AccountBinding(env)
        func stillCurrent() -> Bool {
            !Task.isCancelled && binding.isCurrent(in: env) && generation == onboarding.consentOfferGeneration
                && brief.canReviewConsent && !onboarding.withdrawalHolds && consent.withdrawnAt == nil
        }

        // One user read through the repository's normal ordering and consent settlement.
        await ReadScheduler.$automaticRetries.withValue(false) {
            try? await state.repository.refreshUser(mode: .changed(since: env.clock.now()), userInitiated: true)
            if stillCurrent(), !consent.isPolicyFresh(at: env.clock.now()) {
                _ = try? await consent.fetchConfig(userInitiated: true)
            }
        }
        guard stillCurrent() else { return }
        let shown = brief.brief
        let serverMissing = shown.map { $0.setup.missing.contains(.consent) } ?? askedMissing
        if !consent.awaitsRecentAgreement, serverMissing || consent.policyConsentCanHelp() {
            onboarding.offerConsent()
        } else if shown != nil {
            // Never over a brief that just went: the Why sheet closes itself when the brief's owner moves.
            onWhy()
        }
    }
}
