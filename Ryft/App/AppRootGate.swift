import SwiftUI

/// The root and the after-first-run presenter choose the gate. The injected view only renders it.
enum AppRootGate {
    case flow(OnboardingCoordinator)
    case directionMilestone(OnboardingCoordinator.DirectionMilestone, OnboardingCoordinator)
    case step(OnboardingCoordinator.Step, OnboardingCoordinator, owner: AccountBinding)
    case analytics(FirstRunProgress?, (() -> Void)?, sheetOwner: AccountBinding?, (Bool) -> Void)
    case crashReports(FirstRunProgress?, (() -> Void)?, (CrashReporting.OptIn) -> Void)
    case health(FirstRunProgress?, (() -> Void)?, (OnboardingStepResult) -> Void)
    case notifications(PushRegistrar, FirstRunProgress?, (() -> Void)?)
    case trackerSetup(OnboardingCoordinator, FirstRunProgress?, (() -> Void)?)
    case accountHint(AccountHint, OnboardingCoordinator, emailSignIn: Bool, owner: AccountBinding)
    var sheetOwner: AccountBinding? {
        switch self {
        case .step(_, _, let owner), .accountHint(_, _, _, let owner): owner
        case .analytics(_, _, let owner, _): owner
        default: nil
        }
    }
}

struct CurrentAppRootGate: View {
    let gate: AppRootGate

    var body: some View {
        switch gate {
        case .flow(let model):
            OnboardingFlowView(model: model)
        case .directionMilestone: EmptyView()
        case .step(let step, let model, _):
            OnboardingStepView(step: step, model: model)
        case .analytics(let progress, let back, let sheetOwner, let answer):
            AnalyticsOptInStepView(progress: progress, back: back, isSheet: sheetOwner != nil, answer: answer)
        case .crashReports(let progress, let back, let answer):
            CrashReportsOptInStepView(progress: progress, back: back, answer: answer)
        case .health(let progress, let back, let answer):
            HealthPermissionView(progress: progress, back: back, answered: answer)
        case .notifications(let push, let progress, let back):
            NotificationPrimer(style: .screen, push: push, progress: progress, back: back)
        case .trackerSetup(let model, let progress, let back):
            TrackerSetupStepView(model: model, progress: progress, back: back)
        case .accountHint(let hint, let model, let emailSignIn, _):
            AccountHintSheet(hint: hint, emailSignIn: emailSignIn, busy: model.checkingSwitch == .hint,
                             keep: { model.keepThisAccount() }, useOther: { await model.useOtherAccount() })
                .accountSwitchWarning(model, origin: .hint)
        }
    }
}

extension AppRootContent where Gate == CurrentAppRootGate {
    init(usesProfileSheet: Bool, @ViewBuilder signedOut: @escaping () -> SignedOut, @ViewBuilder tabs: @escaping () -> Tabs) {
        self.init(usesProfileSheet: usesProfileSheet, gate: { CurrentAppRootGate(gate: $0) }, signedOut: signedOut, tabs: tabs)
    }
}
