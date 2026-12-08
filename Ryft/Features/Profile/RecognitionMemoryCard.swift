import SwiftUI

@MainActor
@Observable
final class RecognitionMemorySettings {
    enum Confirmation: Equatable { case turnOff, delete }

    private let state: AppState
    private let owner: AccountBinding
    private var pendingEnabled: Bool?
    private var isSavingSwitch = false
    private(set) var confirmation: Confirmation?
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
    var erasure: AppState.RecognitionMemoryErasure? { state.recognitionMemoryErasure(for: owner) }
    var isWriting: Bool { isSavingSwitch || erasure == .erasing }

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
        switch action {
        case .turnOff:
            return Task { await write(enabled: false) }
        case .delete:
            failure = nil
            failureDetails = nil
            return Task { [state, owner] in await state.eraseRecognitionMemory(confirmedFor: owner) }
        }
    }

    func retryErasure() async {
        guard !isWriting, confirmation == nil, setting != nil, case .failed = erasure else { return }
        await state.eraseRecognitionMemory(confirmedFor: owner)
    }

    private func write(enabled: Bool) async {
        guard !isWriting, let current = setting, enabled != current.enabled else { return }
        failure = nil
        failureDetails = nil
        guard owner.demo || env.connectivity.isOnline else {
            failure = .offline
            return
        }
        let change = state.repository.userChange()
        let source = state.source
        isSavingSwitch = true
        pendingEnabled = enabled
        defer {
            isSavingSwitch = false
            pendingEnabled = nil
        }
        do {
            try await SettingsWrite.answer(in: env) {
                guard self.setting != nil, self.state.repository.isCurrent(change) else { throw CancellationError() }
                let send = {
                    let patch = UserPatch(recognitionMemory: .init(enabled: enabled))
                    guard try await self.state.patchUser(patch, begun: change, via: source) else {
                        throw SettingsWrite.NoAnswer()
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
            if failure.rereads {
                let read = try? await state.repository.readUserBack(since: env.clock.now())
                guard isCurrent, state.repository.isCurrent(change) else { return }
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
                if model.failure != nil || model.erasure != nil {
                    FooterStack {
                        if let failure = model.failure {
                            InlineMessage(message: failure.saveMessage, systemImage: "exclamationmark.circle",
                                          details: model.failureDetails, identifier: "profile.recognitionMemoryError")
                        }
                        erasureFeedback
                    }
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
        } else if model.erasure != nil {
            erasureFeedback
        }
    }

    @ViewBuilder private var erasureFeedback: some View {
        switch model.erasure {
        case .erasing:
            InlineMessage(message: String(localized: "Deleting your saved corrections…"), systemImage: "clock")
        case .erased:
            InlineMessage(message: String(localized: "Your saved corrections were deleted."), systemImage: "checkmark.circle")
        case .failed(let failure, let details):
            let message = failure.rereads
                ? String(localized: "RYFT couldn't confirm whether your saved corrections were deleted.")
                : String(localized: "RYFT couldn't delete your saved corrections.")
            let retryUnavailable = model.setting == nil
            InlineMessage(message: message, systemImage: "exclamationmark.circle", details: details,
                          retry: retryUnavailable ? nil : { await model.retryErasure() },
                          caption: retryUnavailable
                              ? String(localized: "You can try again when learning from corrections is available on your account.")
                              : nil,
                          identifier: "profile.recognitionMemoryErasure")
        case nil:
            EmptyView()
        }
    }
}

#if DEBUG
@MainActor
private func recognitionMemoryPreview(enabled: Bool = true, applies: Bool = true, erasureFailed: Bool = false) -> some View {
    let setting = RecognitionMemorySetting(enabled: enabled, applies: applies)
    let api = MockPlatformAPI(recognitionMemory: setting)
    let state = AppState(env: .test(api: api, demo: true))
    var user = MockData.user
    user.recognitionMemory = setting
    state.user = user
    return DarkPreview { RecognitionMemoryCard(state: state).toggleStyle(.ryft) }
        .preferredColorScheme(.dark)
        .task {
            guard erasureFailed, state.user?.recognitionMemory != nil else { return }
            api.beforeDeleteRecognitionMemory = { throw APIError.http(403, "") }
            await state.eraseRecognitionMemory(confirmedFor: AccountBinding(state.env))
            state.user?.recognitionMemory = nil
        }
}

#Preview("Privacy · recognition memory on") { recognitionMemoryPreview() }
#Preview("Privacy · recognition memory inactive") { recognitionMemoryPreview(applies: false) }
#Preview("Privacy · recognition memory off") { recognitionMemoryPreview(enabled: false) }
#Preview("Privacy · erasure failed, learning unavailable") { recognitionMemoryPreview(erasureFailed: true) }
#Preview("Privacy · recognition memory · AX3") {
    recognitionMemoryPreview(applies: false).dynamicTypeSize(.accessibility3)
}
#endif
