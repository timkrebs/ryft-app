import SwiftUI

struct MealPhotoPrivacyCard: View {
    let choice: AIConsentState
    var canGrant = true
    let policy: LegalPage

    static func isVisible(choice: AIConsentState?, canGrant: Bool) -> Bool {
        choice == .granted || (canGrant && choice != nil)
    }
    var makeModel: () -> MealPhotoConsentModel? = { nil }
    var onChange: () async -> Void = {}

    @Environment(\.locale) private var locale
    @State private var readBack: MealPhotoConsentModel.Outcome?
    @State private var model: MealPhotoConsentModel?
    @State private var presentsConsent = false
    @State private var busy = false

    private var selected: AIConsentState? {
        if let readBack { return Self.choice(after: readBack) }
        return choice
    }

    static func choice(after outcome: MealPhotoConsentModel.Outcome) -> AIConsentState? {
        switch outcome {
        case .choice(let answer): AIConsentState(rawValue: answer.rawValue)
        case .noUsableGrant(let choice): choice
        case .featureOff, .notAvailableYet: nil
        }
    }

    static func declineModel(retrying: Bool, retained: MealPhotoConsentModel?,
                             makeModel: () -> MealPhotoConsentModel?) -> MealPhotoConsentModel? {
        retrying ? retained : makeModel()
    }

    var body: some View {
        Group {
            if let selected, Self.isVisible(choice: selected, canGrant: canGrant) {
                card(selected)
            }
        }
        .onChange(of: canGrant) { _, allowed in if !allowed { presentsConsent = false } }
        .onChange(of: choice) { readBack = nil }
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

    private func card(_ selected: AIConsentState) -> some View {
        GroupedCard(GroupTitle(Text("AI meal photos"))) {
            if canGrant {
                GroupedRow.select(Text("Allow"), isSelected: selected == .granted,
                                  identifier: ProfileRow.mealPhotoAllow.identifier) {
                    guard selected != .granted, let model = makeModel() else { return }
                    self.model = model
                    presentsConsent = true
                }
                .accessibilityHint(selected == .granted ? Text(verbatim: "") : Text("Shows what is sent first."))
            }
            GroupedRow.select(Text("Don't allow"), isSelected: selected == .declined,
                              identifier: ProfileRow.mealPhotoDeny.identifier) {
                guard selected != .declined else { return }
                Task { await decline(retrying: false) }
            }
            .accessibilityValue(busy ? GroupedRow.busyValue : Text(verbatim: ""))
        } footer: {
            FooterStack {
                if !presentsConsent, let model, let failure = model.failure {
                    InlineMessage(message: failure.localized(in: locale), systemImage: "exclamationmark.circle",
                                  details: mealPhotoRequestDetails(model.requestID, locale: locale),
                                  retry: { await decline(retrying: true) })
                }
                GroupFooter(Text("mealPhoto.consent.sent"))
                GroupFooter(Text("mealPhoto.consent.kept"))
            }
        }
        .disabled(busy)
    }

    private func decline(retrying: Bool) async {
        guard !busy, let model = Self.declineModel(retrying: retrying, retained: model, makeModel: makeModel) else { return }
        busy = true
        self.model = model
        defer { busy = false }
        if model.canDecline { await model.decline() }
        else if model.state == .refreshFailed { await model.retryRead() }
        if case .finished(let outcome) = model.state {
            apply(outcome)
            await onChange()
        }
    }

    private func apply(_ outcome: MealPhotoConsentModel.Outcome) {
        switch outcome {
        case .choice, .noUsableGrant: readBack = outcome
        case .featureOff, .notAvailableYet: break
        }
    }
}
