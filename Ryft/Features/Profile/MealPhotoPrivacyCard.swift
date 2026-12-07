import SwiftUI

struct MealPhotoPrivacyCard: View {
    let choice: AIConsentState
    let policy: LegalPage
    var makeModel: () -> MealPhotoConsentModel? = { nil }
    var onChange: () async -> Void = {}

    @Environment(\.locale) private var locale
    @State private var changedChoice: AIConsentState?
    @State private var model: MealPhotoConsentModel?
    @State private var presentsConsent = false
    @State private var busy = false

    private var selected: AIConsentState { changedChoice ?? choice }

    var body: some View {
        GroupedCard(GroupTitle(Text("AI meal photos"))) {
            GroupedRow.select(Text("Allow"), isSelected: selected == .granted,
                              identifier: ProfileRow.mealPhotoAllow.identifier) {
                guard selected != .granted, let model = makeModel() else { return }
                self.model = model
                presentsConsent = true
            }
            .accessibilityHint(selected == .granted ? Text(verbatim: "") : Text("Shows what is sent first."))
            GroupedRow.select(Text("Don't allow"), isSelected: selected == .declined,
                              identifier: ProfileRow.mealPhotoDeny.identifier) {
                guard selected != .declined else { return }
                Task { await decline() }
            }
            .accessibilityValue(busy ? GroupedRow.busyValue : Text(verbatim: ""))
        } footer: {
            FooterStack {
                if !presentsConsent, let model, let failure = model.failure {
                    InlineMessage(message: failure, systemImage: "exclamationmark.circle",
                                  details: mealPhotoRequestDetails(model.requestID, locale: locale), retry: { await decline() })
                }
                GroupFooter(Text("mealPhoto.consent.sent"))
                GroupFooter(Text("mealPhoto.consent.kept"))
            }
        }
        .disabled(busy)
        .onChange(of: choice) { changedChoice = nil }
        .sheet(isPresented: $presentsConsent, onDismiss: { model = nil }) {
            if let model {
                MealPhotoConsentView(model: model, policy: policy, onFinished: { outcome in
                    apply(outcome)
                    presentsConsent = false
                    Task { await onChange() }
                })
                .presentedRoot()
            }
        }
    }

    private func decline() async {
        guard !busy, let model = model ?? makeModel() else { return }
        busy = true
        self.model = model
        defer { busy = false }
        switch model.state {
        case .refreshFailed: await model.retryRead()
        case .ask: break
        default: await model.open()
        }
        if model.state == .ask { await model.decline() }
        if case .finished(let outcome) = model.state {
            apply(outcome)
            await onChange()
        }
    }

    private func apply(_ outcome: MealPhotoConsentModel.Outcome) {
        if case .choice(let answer) = outcome {
            changedChoice = AIConsentState(rawValue: answer.rawValue)
        }
    }
}
