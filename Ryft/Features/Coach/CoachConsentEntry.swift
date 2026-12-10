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
        if brief.offersConsentAfterWithdrawal || (consent.policyConsentCanHelp() && onboarding.missing.contains(.consent)) {
            onboarding.offerConsent()
            return
        }

        resolving = generation
        defer { if resolving == generation { resolving = nil } }
        let binding = AccountBinding(env)
        func stillCurrent() -> Bool {
            !Task.isCancelled && binding.isCurrent(in: env) && generation == onboarding.consentOfferGeneration
                && !env.auth.isLeaving && !brief.isWithdrawing && !onboarding.withdrawalHolds && consent.withdrawnAt == nil
        }

        // One user read through the repository's normal ordering and consent settlement.
        await brief.recheckPolicyWait {
            await ReadScheduler.$automaticRetries.withValue(false) {
                let accepted = try? await state.repository.refreshUser(since: env.clock.now(), userInitiated: true)
                if stillCurrent(), !consent.isPolicyFresh(at: env.clock.now()) {
                    _ = try? await consent.fetchConfig(userInitiated: true)
                }
                return accepted == true && stillCurrent()
            }
        }
        guard stillCurrent(), brief.canReviewConsent else { return }
        if consent.consentIsCurrent(env.confirmedConsent()) {
            if brief.isShown { onWhy() }
            return
        }
        let serverMissing = brief.offersConsentAfterWithdrawal || brief.brief?.setup.missing.contains(.consent) == true
        if !consent.awaitsRecentAgreement, serverMissing || consent.policyConsentCanHelp() {
            onboarding.offerConsent()
        } else {
            onWhy()
        }
    }
}
