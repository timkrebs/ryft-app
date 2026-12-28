import SwiftUI

/// Report a problem and Request a feature (Profile → Help and feedback): the message, its category, the diagnostics switch
/// with what it attaches, Send, and what became of the report. Plain inputs; the live adapter maps the shared report model
/// and its words.
struct DirectionReportFormInput {
    struct Category: Identifiable {
        let id: String
        let title: Text
    }

    /// Sent or saved for later: the sentence that replaces the form, and its identifier.
    struct Outcome {
        let headline: Text
        let identifier: String
    }

    let requestsFeature: Bool
    let message: Binding<String>
    let messageLabel: Text
    let messagePrompt: Text
    /// The privacy hint under the message, or why it is too long.
    let messageNote: Text
    /// "3812 / 4000" once the message nears the limit.
    let count: Text?
    let countWarning: Bool
    let categoryTitle: Text
    let categories: [Category]
    let category: Binding<String>
    let diagnosticsTitle: Text
    let includeDiagnostics: Binding<Bool>
    /// While the switch is off: nothing else goes along.
    let diagnosticsOff: Text
    /// While it is on: exactly what goes along, then what never does.
    let included: [String]
    let includedTitle: Text
    let neverIncluded: Text
    /// What stopped the report, its Details, and the copy action for the kept message.
    let notice: String?
    let noticeDetails: String?
    let copyMessage: DirectionProfileAction?
    let outcome: Outcome?
    let sendTitle: Text
    let sending: Bool
    let canSend: Bool
    let send: () async -> Void
    /// Why Send waits (today's ten are used), and the daily limit.
    let sendCaption: Text?
    let footnote: Text
    let doneTitle: Text
}

struct DirectionReportForm: View {
    let input: DirectionReportFormInput
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Bool
    @AccessibilityFocusState private var outcomeFocused: Bool

    var body: some View {
        DirectionGatePage(title: Text(input.requestsFeature ? "request_a_feature" : "report_a_problem", tableName: "Direction"),
                          header: DirectionGateHeader(isSheet: true, dismissible: !input.sending)) {
            if let outcome = input.outcome {
                outcomeView(outcome)
            } else {
                form
            }
        }
        .directionRevealIssue(input.notice)
        .interactiveDismissDisabled(input.sending)
        .sensoryFeedback(.success, trigger: input.outcome != nil) { _, sent in sent }
    }

    @ViewBuilder private var form: some View {
        if let notice = input.notice {
            DirectionGateError(message: notice, details: input.noticeDetails, detailsTitle: Text("profile_details", tableName: "Direction"))
                .accessibilityIdentifier("report.notice")
            if let copy = input.copyMessage {
                DirectionGateLink(title: copy.title, action: copy.run).accessibilityIdentifier("report.copyMessage")
            }
        }
        Group {
            messageField
            categories
            diagnostics
        }
        .disabled(input.sending)
        DirectionGateButton(title: input.sendTitle, busy: input.sending) {
            editing = false
            Task { await input.send() }
        }
        .disabled(!input.canSend && !input.sending)
        .accessibilityIdentifier("report.send")
        VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
            if let caption = input.sendCaption { caption.directionText(.caption).foregroundStyle(DirectionColor.carbon) }
            input.footnote.directionText(.caption).foregroundStyle(DirectionColor.muted)
        }
        .fixedSize(horizontal: false, vertical: true)
        DirectionGateButton(title: Text("close", tableName: "Direction"), style: .quiet) { dismiss() }
            .disabled(input.sending)
            .accessibilityIdentifier("report.close")
    }

    private var messageField: some View {
        let shape = RoundedRectangle(cornerRadius: DirectionRadius.field, style: .circular)
        return VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
            VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
                input.messageLabel.directionText(.smallMedium).foregroundStyle(DirectionColor.muted).accessibilityHidden(true)
                TextField(text: input.message, prompt: input.messagePrompt, axis: .vertical) { input.messageLabel }
                    .textFieldStyle(.plain)
                    .lineLimit(4...)
                    .directionText(.bodyM)
                    .foregroundStyle(DirectionColor.carbon)
                    .focused($editing)
                    .accessibilityIdentifier("report.message")
                if let count = input.count {
                    count.directionText(input.countWarning ? .captionStrong : .caption).monospacedDigit()
                        .foregroundStyle(input.countWarning ? DirectionColor.carbon : DirectionColor.muted)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityIdentifier("report.count")
                }
            }
            .padding(.horizontal, DirectionControlMetrics.textInset)
            .padding(.vertical, DirectionControlMetrics.fieldLabelTop)
            .frame(maxWidth: .infinity, minHeight: DirectionControlMetrics.fieldHeight, alignment: .topLeading)
            .background(DirectionColor.pure, in: shape)
            .overlay { shape.strokeBorder(DirectionColor.hairline, lineWidth: DirectionStroke.hairline) }
            .contentShape(Rectangle())
            .onTapGesture { editing = true }
            DirectionGateNote(text: input.messageNote, style: .caption)
        }
    }

    private var categories: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            input.categoryTitle.directionText(.labelStrong).accessibilityAddTraits(.isHeader)
            ForEach(input.categories) { category in
                DirectionSelectRow(text: category.title, kind: .radio, selected: input.category.wrappedValue == category.id) {
                    input.category.wrappedValue = category.id
                }
                .accessibilityIdentifier("report.category." + category.id)
            }
        }
    }

    private var diagnostics: some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardGap) {
            Text("diagnostics", tableName: "Direction").directionText(.labelStrong).accessibilityAddTraits(.isHeader)
            DirectionCard {
                DirectionSettingsRow(text: input.diagnosticsTitle, accessory: .toggle(input.includeDiagnostics))
                    .accessibilityIdentifier("report.diagnostics")
            }
            if input.includeDiagnostics.wrappedValue {
                VStack(alignment: .leading, spacing: DirectionControlMetrics.supportingGap) {
                    input.includedTitle.directionText(.captionStrong).accessibilityAddTraits(.isHeader)
                    ForEach(input.included, id: \.self) { item in
                        HStack(alignment: .firstTextBaseline, spacing: DirectionControlMetrics.dotGap) {
                            DirectionStateDot(DirectionColor.muted, alignedTo: .caption)
                            Text(String(item)).directionText(.caption).fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(DirectionColor.muted)
                        .accessibilityElement(children: .combine)
                    }
                    input.neverIncluded.directionText(.caption).foregroundStyle(DirectionColor.carbon)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("report.included")
            } else {
                DirectionGateNote(text: input.diagnosticsOff, style: .caption)
            }
        }
    }

    private func outcomeView(_ outcome: DirectionReportFormInput.Outcome) -> some View {
        VStack(alignment: .leading, spacing: DirectionSpacing.cardPadding) {
            outcome.headline.directionText(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($outcomeFocused)
                .accessibilityIdentifier(outcome.identifier)
            DirectionGateButton(title: input.doneTitle, style: .secondary) { dismiss() }
                .accessibilityIdentifier("report.done")
        }
        .onAppear { outcomeFocused = true }
    }
}

#if DEBUG
private struct DirectionReportFormPreview: View {
    var outcome: DirectionReportFormInput.Outcome?
    var notice: String?
    @State private var message = ""
    @State private var category = "bug"
    @State private var diagnostics = true

    var body: some View {
        DirectionReportForm(input: DirectionReportFormInput(
            requestsFeature: false, message: $message, messageLabel: Self.text("Message"),
            messagePrompt: Self.text("What happened? What did you expect?"),
            messageNote: Self.text("Please don't type health values you'd rather keep private."), count: nil, countWarning: false,
            categoryTitle: Self.text("Category"),
            categories: [.init(id: "bug", title: Self.text("Something's broken")), .init(id: "idea", title: Self.text("An idea"))],
            category: $category, diagnosticsTitle: Self.text("Include diagnostics"), includeDiagnostics: $diagnostics,
            diagnosticsOff: Self.text("Nothing is attached except your message."),
            included: ["App version and build", "Device model and iOS version"], includedTitle: Self.text("What's included"),
            neverIncluded: Self.text("No health values."), notice: notice, noticeDetails: nil, copyMessage: nil, outcome: outcome,
            sendTitle: Self.text("Send"), sending: false, canSend: !message.isEmpty, send: {}, sendCaption: nil,
            footnote: Self.text("Reports are limited to 10 a day."), doneTitle: Self.text("Done")))
    }

    /// The live adapter passes the app's words; the preview shows them as they read in English.
    static func text(_ words: String) -> Text { Text(String(words)) }
}

#Preview("Report a problem") {
    DirectionReportFormPreview().directionPresented()
}

#Preview("Report a problem, refused") {
    DirectionReportFormPreview(notice: "You've reached today's limit of 10 reports. Your message is kept; try again tomorrow.")
        .directionPresented()
}

#Preview("Report a problem, sent") {
    DirectionReportFormPreview(outcome: .init(headline: DirectionReportFormPreview.text("Thanks, your report reached RYFT."), identifier: "report.sent"))
        .directionPresented()
}
#endif
