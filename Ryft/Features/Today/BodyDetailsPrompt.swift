import SwiftUI

struct BodyDetailsPromptCard: View {
    let add: () -> Void
    let dismiss: () -> Void

    @Environment(\.designRyft) private var designRyft

    var body: some View {
        if designRyft {
            ryftBody
        } else {
            existingBody
        }
    }

    /// The light system: the card (`RyftCard`), its header, the text in Body `muted`, the Ryft button and "Not now".
    private var ryftBody: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.Ryft.space(4)) {
                CardHeader(title: "Two details for your numbers")
                Text("Sex and weight make your cardio fitness and energy estimates fit you. Both optional.")
                    .ryftType(.body)
                    .foregroundStyle(Theme.Ryft.muted)
                    .fixedSize(horizontal: false, vertical: true)
                PillButton(Text("Add"), action: add)
                    .accessibilityIdentifier("today.bodyDetails.add")
                LaterButton(title: "Not now", action: dismiss)
                    .accessibilityIdentifier("today.bodyDetails.later")
            }
        }
    }

    private var existingBody: some View {
        Card {
            VStack(alignment: .leading, spacing: OnboardingSpec.actionGap) {
                CardHeader(title: "Two details for your numbers")
                Text("Sex and weight make your cardio fitness and energy estimates fit you. Both optional.")
                    .font(.ryft(.body))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                PillButton(Text("Add"), action: add)
                    .accessibilityIdentifier("today.bodyDetails.add")
                LaterButton(title: "Not now", action: dismiss)
                    .accessibilityIdentifier("today.bodyDetails.later")
            }
        }
    }
}

struct BodyDetailsSheet: View {
    let model: OnboardingCoordinator
    @State private var sex: Sex?
    @State private var weight = ""
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    private var weightKg: Double? { BodyWeight.parse(weight, locale: locale) }
    private var editor: BodySettingsEditor { model.bodySettings }

    var body: some View {
        OnboardingScreen(title: Text("Two details for your numbers"),
                         lead: Text("Sex and weight make your cardio fitness and energy estimates fit you. Both optional."),
                         showsLockup: false) {
            BodyDetailsFields(sex: $sex, weight: $weight, prefillWeight: model.bodyDetailsPrefillWeight)
                .disabled(editor.isBusy)
            if let message = editor.bodyDetailsMessage {
                BodyDetailsNotice(message: message, details: editor.bodyDetailsDetails).padding(.top, OnboardingSpec.actionGap)
            }
        }
        .pinnedBar {
            PillButton(Text("Save"), systemImage: PillButton.Icon.confirm, busy: editor.isSavingSex || editor.isSavingWeight) {
                if await model.saveBodyDetailsPrompt(sex: sex, weightKg: weightKg) { dismiss() }
            }
            .disabled((sex == nil && weightKg == nil) || (!weight.isEmpty && weightKg == nil) || (editor.isBusy && !editor.isSavingSex && !editor.isSavingWeight))
            .accessibilityIdentifier("today.bodyDetails.save")
        }
        .interactiveDismissDisabled(editor.isBusy)
        .onAppear { editor.beginBodyDetails() }
    }
}

#Preview("Today · Body details card") {
    DarkPreview { BodyDetailsPromptCard(add: {}, dismiss: {}) }
        .previewEnvironment()
}

#Preview("Today · Body details card · Ryft") {
    BodyDetailsPromptCard(add: {}, dismiss: {})
        .padding(Theme.Ryft.screenPadding)
        .previewEnvironment()
        .ryftDesignPreview()
}

#Preview("Today · Body details sheet") {
    let state = AppState.preview()
    BodyDetailsSheet(model: OnboardingCoordinator(state: state, apiStatus: APIStatus()) {})
        .previewEnvironment(state)
}
