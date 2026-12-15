import SwiftUI

/// Keep the sheet's identity until it has finished closing. A queued gate can then take its place.
@MainActor
@Observable
final class AfterFirstRunPresenter {
    struct Request: Equatable {
        enum Kind: Equatable {
            case gate(OnboardingCoordinator.Step)
            case analyticsAsk
        }

        let kind: Kind
        let account: AccountBinding
    }

    struct Sheet: Identifiable {
        let id = UUID()
        let request: Request
    }

    private(set) var current: Sheet?
    private var appeared = false
    private var closing = false

    func update(_ request: Request?) {
        guard request != current?.request else { return }
        if appeared {
            closing = true
        } else {
            current = request.map { Sheet(request: $0) }
        }
    }

    func didAppear(_ id: Sheet.ID) {
        if current?.id == id { appeared = true }
    }

    func binding(onboarding: OnboardingCoordinator, env: AppEnvironment) -> Binding<Sheet?> {
        let shown = current
        return Binding(get: { self.closing ? nil : self.current }, set: { newValue in
            guard newValue == nil, let shown, self.current?.id == shown.id else { return }
            self.closing = true
            // SwiftUI writes here for a user dismissal. A handoff clears the getter in update().
            let account = shown.request.account
            switch shown.request.kind {
            case .gate(let step):
                if account.isCurrent(in: env), onboarding.sheetStep == step { onboarding.sheetStep = nil }
            case .analyticsAsk:
                onboarding.answerAnalytics(false, for: account)
            }
        })
    }

    func didDismiss(_ id: Sheet.ID?, next: Request?) {
        guard current?.id == id else { return }
        current = nil
        appeared = false
        closing = false
        update(next)
    }

    func analyticsStep(for shown: Sheet, onboarding: OnboardingCoordinator) -> AnalyticsOptInStepView {
        AnalyticsOptInStepView(isSheet: true, answer: analyticsAnswer(for: shown, onboarding: onboarding))
    }

    func analyticsAnswer(for shown: Sheet, onboarding: OnboardingCoordinator) -> (Bool) -> Void {
        { share in
            guard self.current?.id == shown.id, !self.closing else { return }
            onboarding.answerAnalytics(share, for: shown.request.account)
        }
    }
}

@MainActor
private struct AfterFirstRunSheets<Gate: View>: ViewModifier {
    let presenterOverride: AfterFirstRunPresenter?
    let onboarding: OnboardingCoordinator
    let env: AppEnvironment
    let gate: () -> OnboardingCoordinator.Step?
    let allowsAsk: () -> Bool
    let gateContent: (AppRootGate) -> Gate
    @State private var presentation = AfterFirstRunPresenter()

    private var request: AfterFirstRunPresenter.Request? {
        let account = AccountBinding(env)
        if let step = gate() { return .init(kind: .gate(step), account: account) }
        guard allowsAsk(), !env.tabPresentations.isOccupied, onboarding.showsAnalyticsAsk else { return nil }
        return .init(kind: .analyticsAsk, account: account)
    }

    func body(content: Content) -> some View {
        let presenter = presenterOverride ?? presentation
        let id = presenter.current?.id
        return content.onChange(of: request, initial: true) { _, next in presenter.update(next) }
            .sheet(item: presenter.binding(onboarding: onboarding, env: env), onDismiss: {
                presenter.didDismiss(id, next: request)
            }) { shown in
                Group {
                    switch shown.request.kind {
                    case .gate(let step):
                        gateContent(.step(step, onboarding, owner: shown.request.account))
                            .interactiveDismissDisabled(!onboarding.canDefer(step))
                    case .analyticsAsk:
                        gateContent(.analytics(nil, nil, sheetOwner: shown.request.account, presenter.analyticsAnswer(for: shown, onboarding: onboarding)))
                    }
                }
                .hydrationScanSurface()
                .presentedRoot()
                .onAppear { presenter.didAppear(shown.id) }
                .environment(\.tabPresentations, nil)
            }
    }
}

extension View {
    @MainActor
    func afterFirstRunSheet(_ presenter: AfterFirstRunPresenter? = nil, onboarding: OnboardingCoordinator,
                            env: AppEnvironment, gate: @escaping () -> OnboardingCoordinator.Step?,
                            allowsAsk: @escaping () -> Bool) -> some View {
        afterFirstRunSheet(presenter, onboarding: onboarding, env: env, gate: gate, allowsAsk: allowsAsk) {
            CurrentAppRootGate(gate: $0)
        }
    }

    @MainActor
    func afterFirstRunSheet<Gate: View>(
        _ presenter: AfterFirstRunPresenter? = nil, onboarding: OnboardingCoordinator,
        env: AppEnvironment, gate: @escaping () -> OnboardingCoordinator.Step?,
        allowsAsk: @escaping () -> Bool,
        @ViewBuilder content: @escaping (AppRootGate) -> Gate
    ) -> some View {
        modifier(AfterFirstRunSheets(presenterOverride: presenter, onboarding: onboarding, env: env,
                                     gate: gate, allowsAsk: allowsAsk, gateContent: content))
    }
}
