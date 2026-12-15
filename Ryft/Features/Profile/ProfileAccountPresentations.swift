import SwiftUI

@MainActor
extension View {
    func profileExport(_ model: ProfileViewModel) -> some View {
        self
            // The export file goes as soon as the share sheet is done with it (or closed by a swipe).
            .sheet(item: Bindable(model).exported, onDismiss: model.removeExportFiles) {
                DataExportShareSheet(file: $0, completion: model.removeExportFiles)
                    .presentationDetents([.medium, .large])
                    .presentedRoot()
            }
    }

    func profileLogOutConfirmation(_ model: ProfileViewModel, prompts: ProfilePrompts, isCurrent: @escaping () -> Bool = { true },
                                   enabled: Bool = true) -> some View {
        let presented = Binding(get: { enabled && prompts.showLogOutConfirm }, set: { prompts.showLogOutConfirm = $0 })
        return self
            .confirmationDialog("Log out of RYFT?", isPresented: presented, titleVisibility: .visible) {
                if prompts.unsentAtLogOut > 0 {
                    // Send first (10 s at most), then log out if nothing is left and it's still the same account;
                    // otherwise ask again with what's left. Not offered when nothing can be sent now.
                    if model.sendFirst == .available {
                        Button {
                            Task {
                                guard isCurrent() else { return }
                                prompts.sendsFirst = true
                                let outcome = await model.sendFirstThenLogOut()
                                prompts.sendsFirst = false
                                // Asked again with what's left; never under a held Log out (D6: `.held`, or a withdrawal
                                // that began as the wait ended).
                                if case .unsent(let left) = outcome, isCurrent(), !model.withdrawingConsent {
                                    prompts.unsentAtLogOut = left
                                    prompts.showLogOutConfirm = true
                                }
                            }
                        } label: {
                            Text("Send first", comment: "Log out: upload the activities and nights not at RYFT yet, then log out.")
                        }
                        .accessibilityIdentifier(ProfileRows.logOutSendFirst)
                    }
                    Button(role: .destructive) {
                        Task { if isCurrent() { await model.logOut() } }
                    } label: {
                        Text("Log out anyway", comment: """
                             Log out despite what it costs: the activities and nights not at RYFT yet (the log-out confirmation), \
                             or signing back in without Apple or Google sign-in (Sign-in methods).
                             """)
                    }
                    .accessibilityIdentifier(ProfileRows.logOutAnyway)
                } else {
                    Button("Log out", role: .destructive) {
                        Task { if isCurrent() { await model.logOut() } }
                    }
                }
            } message: {
                if prompts.unsentAtLogOut > 0, model.sendFirst == .offline {
                    Text("""
                         \(prompts.unsentAtLogOut) activities or nights haven't reached RYFT yet, and you're offline. \
                         Logging out deletes them from this iPhone.
                         """,
                         comment: "Log out offline with uploads pending (Send first isn't offered); the number of activities and nights.")
                } else if prompts.unsentAtLogOut > 0 {
                    Text("\(prompts.unsentAtLogOut) activities or nights haven't reached RYFT yet. Logging out deletes them from this iPhone.",
                         comment: "Log out with uploads pending; the number of activities and nights.")
                } else {
                    Text("Cached scores and Health sync progress are removed from this iPhone. Your account and data stay on the RYFT platform.")
                }
            }
    }

    func profileDeleteConfirmation(_ model: ProfileViewModel, prompts: ProfilePrompts,
                                   warning: PlusProfilePresentation.DeletionWarning, locale: Locale,
                                   isCurrent: @escaping () -> Bool = { true }) -> some View {
        @Bindable var prompts = prompts
        return self
            .alert("Delete your RYFT account?",
                   isPresented: Binding(get: { prompts.deleteConfirmation != nil }, set: { if !$0 { prompts.deleteConfirmation = nil } }),
                   presenting: prompts.deleteConfirmation) { confirmation in
                // An App Store subscription that renews (ui-spec B5), or none RYFT can confirm (Apple may still bill one):
                // Apple's settings first; the delete stays a second step.
                if warning.offersManage {
                    Button {
                        prompts.showsManageSubscriptions = true
                    } label: {
                        Text("Manage subscription",
                             comment: "Row on Profile → RYFT Plus, link on Account, and alert button. Opens Apple's subscription settings.")
                    }
                    .accessibilityIdentifier("profile.delete.manageSubscription")
                }
                Button("Delete account", role: .destructive) {
                    Task { if isCurrent() { await model.deleteAccount(confirmedFor: confirmation) } }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text(verbatim: PlusCopy(locale: locale).deleteAccountMessage(warning))
            }
            .plusManageSubscriptions(isPresented: $prompts.showsManageSubscriptions)
    }

    func profileWithdrawalConfirmation(_ model: ProfileViewModel, prompts: ProfilePrompts, env: AppEnvironment,
                                       isCurrent: @escaping () -> Bool = { true }) -> some View {
        @Bindable var prompts = prompts
        return self
            .confirmationDialog("Withdraw your consent?", isPresented: $prompts.showWithdrawConfirm, titleVisibility: .visible) {
                Button("Withdraw consent", role: .destructive) {
                    Task { if isCurrent() { await model.withdrawConsent() } }
                }
                if model.canExport {
                    Button("Export my data first") { Task { if isCurrent() { await model.export() } } }
                }
                Button("Delete account instead", role: .destructive) {
                    if isCurrent() { prompts.deleteConfirmation = AccountBinding(env) }
                }
            } message: {
                Text(ProfileViewModel.withdrawalConsequences)
            }
    }
}
