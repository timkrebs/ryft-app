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
                    // otherwise ask again with what's left. Not offered when nothing listed can be sent now.
                    if model.sendFirst(for: prompts.lossAtLogOut) == .available {
                        Button {
                            Task { await prompts.sendFirstThenLogOut(model, isCurrent: isCurrent) }
                        } label: {
                            Text("Send first", comment: "Log out: upload the activities and nights not at RYFT yet, then log out.")
                        }
                        .accessibilityIdentifier(ProfileRows.logOutSendFirst)
                    }
                    // The discard of what the message lists (D1): with more here by now, it asks again instead.
                    Button(role: .destructive) {
                        Task { await prompts.logOutAsConfirmed(model, isCurrent: isCurrent) }
                    } label: {
                        Text("Log out anyway", comment: """
                             Log out despite what it costs: the activities and nights not at RYFT yet (the log-out confirmation), \
                             or signing back in without Apple or Google sign-in (Sign-in methods).
                             """)
                    }
                    .accessibilityIdentifier(ProfileRows.logOutAnyway)
                } else {
                    // Nothing was unsent when this opened: something saved since is asked about first (D1).
                    Button("Log out", role: .destructive) {
                        Task { await prompts.logOutAsConfirmed(model, isCurrent: isCurrent) }
                    }
                }
            } message: {
                if prompts.unsentAtLogOut > 0 {
                    // Every kind a log-out would delete, with its count (`LogOutLoss.message`): the catalog's words.
                    Text(verbatim: prompts.lossAtLogOut.message(offline: model.sendFirst(for: prompts.lossAtLogOut) == .offline))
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
