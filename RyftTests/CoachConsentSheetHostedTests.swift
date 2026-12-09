import Foundation
import SwiftUI
import Testing
@testable import Ryft

/// What the phone holds when the coach brief lists consent as missing (the owner's device test of 4d348d2b: Nutrition →
/// Coaching opened the consent sheet and closed it at once).
enum CoachConsentMismatch: CaseIterable, Sendable {
    /// The stored `/v1/me` shows a grant to the policy in force, and so does the re-read.
    case grantedBothTimes
    /// The same grant, but the re-read carries `granted_at`'s fraction of a second that the store dropped (WireCoding keeps
    /// whole seconds, the platform sends them with): the brief, bound to the grant exactly, goes with the re-read.
    case grantedWithFraction
    /// The stored `/v1/me` shows the grant; the re-read shows none (withdrawn elsewhere).
    case serverHasNone
    /// The confirmed grant is to an older policy than the one in force.
    case olderGrant
    /// This phone agreed to the version in force two minutes ago, and RYFT's word on it never came.
    case staleUnsettledAgreement
    /// The policy answer is older than its ttl.
    case stalePolicy
}

/// Hosted, with the real sheet presenter over the real tabs, Nutrition selected.
@MainActor
@Suite("Coach consent: the sheet stays", .serialized, .timeLimit(.minutes(3)))
struct CoachConsentSheetHostedTests {
    @Test(arguments: CoachConsentMismatch.allCases)
    func theConsentSheetStaysUntilAnswered(_ mismatch: CoachConsentMismatch) async throws {
        let clock = TestClock()
        let api = MockPlatformAPI()
        let env = AppEnvironment.test(api: api, clock: clock, flags: [.todayRecommendation: true, .structureV2: true])
        let state = AppState(env: env)
        let sync = SyncService(env: env)
        let screens = ScreenModels(state: state, sync: sync,
                                   coordinator: SyncCoordinator(steps: LiveSyncSteps(state: state, sync: sync), clock: env.clock),
                                   store: TrainPreview.store, library: TrainPreview.library)
        let onboarding = screens.onboarding
        let latest = "2026-12-01"
        let grant = Consent(policyVersion: latest, grantedAt: clock.now())
        api.accountConsent = mismatch == .olderGrant ? Consent(policyVersion: "2026-11-28", grantedAt: clock.now()) : grant
        api.remoteConfig = RemoteConfig(flags: [:], evaluatedAt: clock.now(), ttlSec: 3600, privacyPolicyVersion: latest)
        await onboarding.check()
        onboarding.reachedTabs()
        let today = screens.coachBrief.accountToday
        let base = MockCoach.brief(.notSetUp, day: today, stale: false, now: clock.now())
        api.coachBriefOverride = base.with(setup: CoachSetup(state: .notStarted, missing: [.consent]))
        await screens.coachBrief.load()
        switch mismatch {
        case .grantedBothTimes, .olderGrant: break
        case .grantedWithFraction:
            api.accountConsent = Consent(policyVersion: latest, grantedAt: grant.grantedAt.addingTimeInterval(0.4))
        case .serverHasNone: api.accountConsent = nil
        case .staleUnsettledAgreement:
            env.consent.consented(to: latest, at: clock.now())
            clock.advance(by: .seconds(120))
        case .stalePolicy: clock.advance(by: .seconds(3_601))
        }
        try #require(screens.coachBrief.setupEntry == .consent)

        let presenter = AfterFirstRunPresenter()
        state.selectedTab = .nutrition
        let view = RootTabs()
            .afterFirstRunSheet(presenter, onboarding: onboarding, env: env,
                                gate: { onboarding.sheetStep }, allowsAsk: { false })
            .environment(\.appEnvironment, env)
            .environment(screens)
            .environment(env.settings)
            .environment(env.auth)
            .environment(sync)
            .environment(state)
            .environment(TrainPreview.library)
            .environment(TrainPreview.sync)
            .environment(TrainPreview.coordinator)
            .environment(env.connectivityMonitor)
            .environment(\.tabPresentations, env.tabPresentations)
            .environment(\.locale, Locale(identifier: "en_US"))

        try await HostedWindow.run(width: 390, height: 844, view) { w in
            try await w.wait("the coach row") { w.nodes().contains { $0.hint == "Opens your consent" } }
            // The row's tap (`NutritionTab.coachRow`): the entry, with the Why sheet as its fallback.
            var why = false
            await screens.coachConsentEntry.open { why = true }
            #expect(!why)
            try await w.wait("the consent sheet") {
                w.presentedNodes()?.contains { $0.identifier == "consent.agree" } == true
            }
            // Whatever the tap set going (the re-read, the brief's reload, the gates) has run its course.
            try await w.settle()
            #expect(onboarding.sheetStep == .consent, "missing \(onboarding.missing)")
            #expect(w.presentedNodes()?.contains { $0.identifier == "consent.agree" } == true,
                    "the consent sheet closed by itself")
        }
    }
}
