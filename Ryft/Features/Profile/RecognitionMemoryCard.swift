import SwiftUI

@MainActor
@Observable
final class RecognitionMemorySettings {
    enum Confirmation: Equatable { case turnOff, delete }

    private let state: AppState
    private let owner: AccountBinding
    private var pendingEnabled: Bool?
    private(set) var confirmation: Confirmation?
    private(set) var isWriting = false
    private(set) var failure: SettingsWriteFailure?
    private(set) var failureDetails: String?

    init(state: AppState) {
        self.state = state
        owner = AccountBinding(state.env)
    }

    private var env: AppEnvironment { state.env }
    private var isCurrent: Bool {
        (owner.demo || owner.account != nil) && owner.isCurrent(in: env) && !env.auth.isLeaving && !env.auth.isDeletingAccount
    }

    var setting: RecognitionMemorySetting? { isCurrent ? state.user?.recognitionMemory : nil }
    var enabled: Bool { pendingEnabled ?? setting?.enabled ?? false }
    var showsInactiveNote: Bool { setting?.applies == false }

    func setEnabled(_ enabled: Bool) async {
        guard !isWriting, confirmation == nil, let setting, enabled != setting.enabled else { return }
        if enabled {
            await write(enabled: true)
        } else {
            confirmation = .turnOff
        }
    }

    func askToDelete() {
        guard !isWriting, confirmation == nil, setting != nil else { return }
        confirmation = .delete
    }

    func cancelConfirmation() { confirmation = nil }

    @discardableResult
    func confirm() -> Task<Void, Never>? {
        guard let action = confirmation else { return nil }
        confirmation = nil
        return Task { await write(enabled: action == .turnOff ? false : nil) }
    }

    /// A nil value erases the stored corrections while retaining the server's switch setting.
    private func write(enabled: Bool?) async {
        guard !isWriting, let current = setting, enabled != current.enabled else { return }
        failure = nil
        failureDetails = nil
        guard owner.demo || env.connectivity.isOnline else {
            failure = .offline
            return
        }
        let change = state.repository.userChange()
        let source = state.source
        isWriting = true
        pendingEnabled = enabled
        defer {
            isWriting = false
            pendingEnabled = nil
        }
        do {
            try await SettingsWrite.answer(in: env) {
                guard self.setting != nil, self.state.repository.isCurrent(change) else { throw CancellationError() }
                let send = {
                    if let enabled {
                        let patch = UserPatch(recognitionMemory: .init(enabled: enabled))
                        guard try await self.state.patchUser(patch, begun: change, via: source) else {
                            throw SettingsWrite.NoAnswer()
                        }
                    } else {
                        try await source.deleteRecognitionMemory()
                    }
                }
                if self.owner.demo { try await send() }
                else { try await self.env.auth.withBoundAccount(self.owner, operation: send) }
            }
        } catch {
            guard !error.isCancellation, isCurrent, state.repository.isCurrent(change) else { return }
            pendingEnabled = nil
            let failure = SettingsWriteFailure(error)
            self.failure = failure
            failureDetails = error.diagnosticDetails
            if let enabled, failure.rereads {
                let read = try? await state.repository.readUserBack(since: env.clock.now())
                guard isCurrent else { return }
                if read != true {
                    state.repository.userMayDiffer()
                } else if setting?.enabled == enabled {
                    self.failure = nil
                    failureDetails = nil
                }
            }
        }
    }
}

struct RecognitionMemoryCard: View {
    @State private var model: RecognitionMemorySettings

    init(state: AppState) {
        _model = State(initialValue: RecognitionMemorySettings(state: state))
    }

    private var toggleTitle: Text { Text("Learn from my corrections") }
    private var explanation: Text { Text("RYFT remembers your food choices from photos for 12 months after last use.") }
    private var erasureMessage: Text { Text("RYFT will erase what it learned from your corrections.") }

    var body: some View {
        if model.setting != nil {
            GroupedCard(nil) {
                GroupedRow.toggle(toggleTitle, detail: explanation, identifier: ProfileRow.recognitionMemory.identifier,
                                  isOn: Binding(get: { model.enabled }, set: { enabled in
                                      Task { await model.setEnabled(enabled) }
                                  }))
                .accessibilityLabel(toggleTitle)
                .accessibilityHint(explanation)
                if model.showsInactiveNote {
                    GroupFooter(Text("Learning is inactive until you allow meal photos."))
                        .padding(.horizontal, GroupedListSpec.rowInset)
                        .padding(.vertical, GroupedListSpec.textPadding)
                        .groupedRowHairline()
                }
                GroupedRow.destructive(Text("Delete my corrections"), identifier: ProfileRow.deleteRecognitionMemory.identifier) {
                    model.askToDelete()
                }
                .accessibilityHint(erasureMessage)
            } footer: {
                if let failure = model.failure {
                    InlineMessage(message: failure.saveMessage, systemImage: "exclamationmark.circle",
                                  details: model.failureDetails, identifier: "profile.recognitionMemoryError")
                }
            }
            .disabled(model.isWriting)
            .alert(model.confirmation == .delete ? Text("Delete my corrections?") : Text("Turn off learning?"),
                   isPresented: Binding(get: { model.confirmation != nil }, set: { if !$0 { model.cancelConfirmation() } }),
                   presenting: model.confirmation) { action in
                Button(role: .destructive) { model.confirm() } label: {
                    action == .delete ? Text("Delete") : Text("Turn off")
                }
                Button("Cancel", role: .cancel) { model.cancelConfirmation() }
            } message: { _ in
                erasureMessage
            }
        }
    }
}

#if DEBUG
@MainActor
private func recognitionMemoryPreview(enabled: Bool = true, applies: Bool = true) -> some View {
    let setting = RecognitionMemorySetting(enabled: enabled, applies: applies)
    let api = MockPlatformAPI(recognitionMemory: setting)
    let state = AppState(env: .test(api: api, demo: true))
    var user = MockData.user
    user.recognitionMemory = setting
    state.user = user
    return DarkPreview { RecognitionMemoryCard(state: state).toggleStyle(.ryft) }
        .preferredColorScheme(.dark)
}

#Preview("Privacy · recognition memory on") { recognitionMemoryPreview() }
#Preview("Privacy · recognition memory inactive") { recognitionMemoryPreview(applies: false) }
#Preview("Privacy · recognition memory off") { recognitionMemoryPreview(enabled: false) }
#Preview("Privacy · recognition memory · AX3") {
    recognitionMemoryPreview(applies: false).dynamicTypeSize(.accessibility3)
}
#endif
