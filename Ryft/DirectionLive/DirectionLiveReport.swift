import SwiftUI

/// Profile → Help and feedback's Report a problem and Request a feature on Direction's form: the shared report model
/// (`ReportProblemModel`: the same draft, payload, queue and daily limit as before) and the words it was written with.
struct DirectionLiveReport: View {
    let model: ReportProblemModel
    /// Request a feature starts an empty draft as an idea; a draft in progress keeps its own category.
    let initialCategory: FeedbackCategory
    private let send: () async -> Void
    @Environment(\.locale) private var locale

    init(model: ReportProblemModel, owner: AccountBinding, initialCategory: FeedbackCategory) {
        self.model = model
        self.initialCategory = initialCategory
        send = { await model.send(as: owner) }
    }

    var body: some View {
        DirectionReportForm(input: input)
            // Once per presentation: the form pushes nothing, so it appears again only when presented again.
            .onAppear {
                // From Profile there is no failure to report about: the draft as it was, a sent one starts afresh.
                model.prepare(nil)
                if model.message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { model.category = initialCategory }
            }
            .analyticsScreen(.reportProblem)
    }

    var input: DirectionReportFormInput {
        let report = Bindable(model)
        let category = Binding(get: { model.category.rawValue }, set: { raw in
            if let category = FeedbackCategory(rawValue: raw) { model.category = category }
        })
        let messageNote = model.isTooLong
            ? Text("Too long: a report takes up to 4,000\u{00A0}characters. Please don't type health values you'd rather keep private.",
                   comment: "Report a problem: the message card's footer while the message is over 4,000 characters.")
            : Text("Please don't type health values you'd rather keep private.")
        let sendCaption: Text? = model.result == .rateLimited
            ? Text("You can send again tomorrow.", comment: "Report a problem: the pinned bar's caption while today's 10 reports are used up.")
            : nil
        return DirectionReportFormInput(
            requestsFeature: model.category == .idea, message: report.message, messageLabel: Text("Message"),
            messagePrompt: model.category == .idea ? Text("feature_request_prompt", tableName: "Direction")
                : Text("What happened? What did you expect?"), messageNote: messageNote,
            count: model.showsCount ? Text("\(model.length) / 4000") : nil, countWarning: model.isTooLong,
            categoryTitle: Text("Category"),
            categories: FeedbackCategory.allCases.map { .init(id: $0.rawValue, title: Text(verbatim: ReportProblemView.title($0))) },
            category: category, diagnosticsTitle: Text("Include diagnostics"), includeDiagnostics: report.includeDiagnostics,
            diagnosticsOff: Text("Nothing is attached except your message."), included: ReportProblemView.included(model),
            includedTitle: Text("What's included"),
            neverIncluded: Text("No health values: no scores, no sleep, heart or workout data, and no times of day from Apple Health."),
            notice: notice, noticeDetails: model.resultDetails,
            copyMessage: notice == nil ? nil : DirectionProfileAction(title: Text("Copy message")) { model.copyMessage() },
            outcome: outcome, sendTitle: Text("Send"), sending: model.sending, canSend: model.canSend, send: send,
            sendCaption: sendCaption, footnote: Text("Reports are limited to 10 a day."), doneTitle: Text("Done"))
    }

    /// What stopped the report; the message stays to copy.
    private var notice: String? {
        switch model.result {
        case .rateLimited?:
            String(localized: "You've reached today's limit of 10 reports. Your message is kept; try again tomorrow.", locale: locale)
        case .rejected?: String(localized: "RYFT couldn't take this report. Copy your message and try again later.", locale: locale)
        case .saveFailed?: String(localized: "Couldn’t save your report. Copy it and try again later.", locale: locale)
        case .signedOut?: String(localized: "You're signed out, so this report can't be sent. Your message is kept.", locale: locale)
        case .sent?, .queued?, nil: nil
        }
    }

    private var outcome: DirectionReportFormInput.Outcome? {
        switch model.result {
        case .sent?:
            // Demo data posts to the in-memory platform: it says so.
            .init(headline: model.isDemo ? Text("Sent in demo mode: nothing reached RYFT.") : Text("Thanks, your report reached RYFT."),
                  identifier: "report.sent")
        case .queued?:
            .init(headline: Text("Saved. It will be sent as soon as you're back online. You can close the app."), identifier: "report.queued")
        default: nil
        }
    }
}
