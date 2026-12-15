#if DEBUG
import SwiftUI

@MainActor
private func directionGatePreview(trackers: [String] = [], hint: AccountHint? = nil,
                                  gate: (OnboardingCoordinator, AppEnvironment) -> AppRootGate) -> some View {
    let api = MockPlatformAPI()
    api.accountHint = hint
    let env = AppEnvironment.test(api: api, clock: TestClock(now: MockData.today))
    let state = AppState(env: env)
    state.user = MockData.user
    let model = OnboardingCoordinator(state: state, apiStatus: APIStatus()) {}
    if !trackers.isEmpty { model.devices.set(trackers) }
    return DirectionLiveGate(gate: gate(model, env))
        .environment(\.appEnvironment, env)
        .directionPresented()
        .task { await model.check() }
}

@MainActor
private func directionStepPreview(_ step: OnboardingCoordinator.Step) -> some View {
    directionGatePreview { model, env in
        .step(step, model, owner: AccountBinding(env))
    }
}

#Preview("Direction · Sign in") {
    DirectionLiveSignIn()
        .previewEnvironment(auth: .preview(signedIn: false, authEntry: .transition))
        .directionPresented()
}

#Preview("Direction · Consent") { directionStepPreview(.consent) }
#Preview("Direction · About you") { directionStepPreview(.aboutYou) }
#Preview("Direction · Tracker picker") { directionStepPreview(.wear) }

#Preview("Direction · Tracker setup") {
    directionGatePreview(trackers: ["garmin"]) { model, _ in
        .trackerSetup(model, FirstRunProgress(step: 7, count: 7), {})
    }
}

#Preview("Direction · Analytics") {
    directionGatePreview { _, _ in .analytics(FirstRunProgress(step: 4, count: 7), {}, sheetOwner: nil) { _ in } }
}

#Preview("Direction · Crash reports") {
    directionGatePreview { _, _ in .crashReports(FirstRunProgress(step: 5, count: 7), {}) { _ in } }
}

#Preview("Direction · Apple Health") {
    directionGatePreview { model, _ in .health(FirstRunProgress(step: 6, count: 7), {}, model.healthIntroAnswered) }
}

#Preview("Direction · Notifications") {
    directionGatePreview { _, env in
        .notifications(PushRegistrar(env: env, apiStatus: APIStatus()), FirstRunProgress(step: 7, count: 7), {})
    }
}

#Preview("Direction · Account hint") {
    let hint = AccountHint(kind: "other_account_on_device", otherProvider: "apple", otherLastSync: MockData.today)
    directionGatePreview(hint: hint) { model, env in
        .accountHint(hint, model, emailSignIn: false, owner: AccountBinding(env))
    }
}
#endif
