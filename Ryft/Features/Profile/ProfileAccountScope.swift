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
    @State private var signInMethods = false

    var body: some View {
        let owner = AccountBinding(env)
        let isCurrent = { owner.isCurrent(in: env) && !env.auth.isLeaving }
        let warning = PlusProfilePresentation.deletionWarning(plus: model.accountPlus, now: env.clock.now(), isDemo: model.demoMode,
                                                              plusEnabled: env.flags.newest(.plusEnabled))
        content(ProfileAccountPresentation(prompts: prompts, openPolicy: { if isCurrent() { policy = model.policyPage } },
                                           openSignInMethods: { if isCurrent() { signInMethods = true } }))
            .profileExport(model)
            .profileLogOutConfirmation(model, prompts: prompts, isCurrent: isCurrent, enabled: !signInMethods)
            .profileDeleteConfirmation(model, prompts: prompts, warning: warning, locale: locale, isCurrent: isCurrent)
            .profileWithdrawalConfirmation(model, prompts: prompts, env: env, isCurrent: isCurrent)
            .safariSheet($policy)
            .sheet(isPresented: $signInMethods, onDismiss: { prompts.pushedRoute = nil }) {
                SignInMethodsView(beforeLogOut: prompts.pushedRoute == .signInMethodsBeforeLogOut, isSheet: true, directionEntry: true)
                    .environment(prompts)
                    .profileLogOutConfirmation(model, prompts: prompts, isCurrent: isCurrent)
                    .presentedRoot()
            }
            .onChange(of: prompts.pushedRoute) { _, route in
                if route == .signInMethodsBeforeLogOut, isCurrent() { signInMethods = true }
            }
    }
}
