import SwiftUI

struct ProfileAccountPresentation {
    let prompts: ProfilePrompts
    let openPolicy: () -> Void
    let openSignInMethods: () -> Void
}

/// The existing account confirmations and share sheet, also used by Direction's Profile.
struct ProfileAccountScope<Content: View>: View {
    let model: ProfileViewModel
    let content: (ProfileAccountPresentation) -> Content

    @Environment(\.appEnvironment) private var env
    @Environment(\.locale) private var locale
    @State private var prompts = ProfilePrompts()
    @State private var policy: LegalPage?

    private struct MethodsSheet: Identifiable {
        let id: ProfileRoute
    }

    var body: some View {
        let owner = AccountBinding(env)
        let isCurrent = { owner.isCurrent(in: env) && !env.auth.isLeaving }
        // The route both presents the sheet and tells it whether to include the log-out controls.
        let methods = Binding<MethodsSheet?>(get: {
            guard isCurrent(), let route = prompts.pushedRoute, route == .signInMethods || route == .signInMethodsBeforeLogOut else { return nil }
            return MethodsSheet(id: route)
        }, set: { prompts.pushedRoute = $0?.id })
        let warning = PlusProfilePresentation.deletionWarning(plus: model.accountPlus, now: env.clock.now(), isDemo: model.demoMode,
                                                              plusEnabled: env.flags.newest(.plusEnabled))
        content(ProfileAccountPresentation(prompts: prompts, openPolicy: { if isCurrent() { policy = model.policyPage } },
                                           openSignInMethods: { if isCurrent() { prompts.pushedRoute = .signInMethods } }))
            .profileExport(model)
            .directionLogOutConfirmation(model, prompts: prompts, isCurrent: isCurrent, enabled: methods.wrappedValue == nil)
            .profileDeleteConfirmation(model, prompts: prompts, warning: warning, locale: locale, isCurrent: isCurrent)
            .profileWithdrawalConfirmation(model, prompts: prompts, env: env, isCurrent: isCurrent)
            .safariSheet($policy)
            .sheet(item: methods) { sheet in
                SignInMethodsView(beforeLogOut: sheet.id == .signInMethodsBeforeLogOut, isSheet: true, directionEntry: true)
                    .environment(prompts)
                    .directionLogOutConfirmation(model, prompts: prompts, isCurrent: isCurrent)
                    .presentedRoot()
            }
    }
}

@MainActor
extension View {
    /// The account page and the sign-in methods sheet share the same prompts. Only the top presenter handles them.
    func directionLogOutConfirmation(_ model: ProfileViewModel, prompts: ProfilePrompts, isCurrent: @escaping () -> Bool,
                                     enabled: Bool = true) -> some View {
        let plain = Binding(get: { enabled && prompts.showLogOutConfirm && prompts.unsentAtLogOut == 0 },
                            set: { prompts.showLogOutConfirm = $0 })
        // Counted again at the tap, every kind (D1): something saved since the sheet opened is asked about first.
        let canLogOut = {
            guard isCurrent(), !model.withdrawingConsent else { return false }
            prompts.lossAtLogOut = model.logOutLoss
            return prompts.unsentAtLogOut == 0
        }
        return self
            .profileLogOutConfirmation(model, prompts: prompts, isCurrent: isCurrent, enabled: enabled && prompts.unsentAtLogOut > 0)
            .sheet(isPresented: plain, onDismiss: {
                // Present the system dialog only after the sheet has released its presenter.
                if prompts.unsentAtLogOut > 0, isCurrent(), !model.withdrawingConsent {
                    prompts.showLogOutConfirm = true
                }
            }) {
                DirectionConfirmSheet(copy: .logOut, action: {
                    prompts.showLogOutConfirm = false
                    guard canLogOut() else { return }
                    // A write can also finish between the tap and this main-actor task. The log-out itself is the
                    // confirmation's: for the account it opened for, and only over what it listed (D1).
                    Task { if canLogOut() { await prompts.logOutAsConfirmed(model, isCurrent: isCurrent) } }
                }, cancel: { prompts.showLogOutConfirm = false })
                    .directionPresented()
                    .presentedRoot()
            }
    }
}
