import SwiftUI

struct MealPhotoConsentView: View {
    let model: MealPhotoConsentModel
    let policy: LegalPage
    var onFinished: (MealPhotoConsentModel.Outcome) -> Void = { _ in }

    @State private var legal: LegalPage?
    @State private var choice: AIConsentChoice?
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SubpageScaffold(Text("Meal photos"), navigation: .close(label: CircleButton.closeLabel, .perform {
            if !submitting { dismiss() }
        }), isSheet: true) {
            VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
                Text("Let AI suggest foods from your photos?")
                    .font(.ryft(.title))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                paragraph(Text("mealPhoto.consent.sent"), ink: Theme.textPrimary)
                paragraph(Text("mealPhoto.consent.kept"))
                paragraph(Text("mealPhoto.consent.check"))
                paragraph(Text("mealPhoto.consent.change"))
                policyLink
                controls.padding(.top, Theme.Metrics.sectionSpacing - Theme.Metrics.itemSpacing)
                GroupFooter(Text("Search and barcodes work either way."))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .safariSheet($legal)
        .presentationDetents([.large])
        .interactiveDismissDisabled(submitting)
        .task {
            if model.state == .idle { await model.open() }
        }
        .onChange(of: model.state) { _, state in
            if case .finished(let outcome) = state { onFinished(outcome) }
        }
    }

    private var submitting: Bool {
        if case .submitting = model.state { return true }
        return model.state == .loading && choice != nil
    }

    private func paragraph(_ text: Text, ink: Color = Theme.textSecondary) -> some View {
        text.font(.ryft(.body)).foregroundStyle(ink)
    }

    private var policyLink: some View {
        var link = AttributedString(String(localized: LocalizedStringResource("Read the policy", locale: locale)))
        link.link = policy.url
        return Text(InlineLink.styled(link)).font(.ryft(.callout))
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: Theme.Metrics.itemSpacing) {
            if let failure = model.failure {
                InlineMessage(message: failure.localized(in: locale), systemImage: "exclamationmark.circle",
                              details: mealPhotoRequestDetails(model.requestID, locale: locale), retry: {
                    if model.state == .refreshFailed { await model.retryRead() }
                    else if let choice { await submit(choice) }
                })
            } else if model.state == .unavailable {
                GroupFooter(Text("Photo logging isn't available right now."))
            }
            MealPhotoButtonPair {
                PillButton(Text("Don't allow"), style: .secondary, busy: submitting && choice == .declined) {
                    await submit(.declined)
                }
                .disabled(!model.canDecline && !(submitting && choice == .declined))
            } trailing: {
                PillButton(Text("Allow"), style: .secondary, busy: submitting && choice == .granted) {
                    await submit(.granted)
                }
                .disabled(model.state != .ask && !(submitting && choice == .granted))
            }
        }
    }

    private func submit(_ answer: AIConsentChoice) async {
        choice = answer
        if answer == .granted { await model.grant() }
        else { await model.decline() }
    }
}
